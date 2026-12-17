import { test } from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createServer } from "node:net";
import { setTimeout as delay } from "node:timers/promises";
import { WebSocket } from "ws";
import { createHash } from "node:crypto";

async function freePort() {
  const server = createServer();
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const port = server.address().port;
  await new Promise((resolve) => server.close(resolve));
  return port;
}

async function startServer(port, storage, config) {
  const args = ["dev", "--local", "--ip", "127.0.0.1", "--port", String(port), "--persist-to", storage];
  if (config) args.push("--config", config);
  const process = spawn("./node_modules/.bin/wrangler", args, {
    stdio: "ignore",
    detached: true,
    env: { ...globalThis.process.env, NO_COLOR: "1", WRANGLER_SEND_METRICS: "false" },
  });
  const url = `http://127.0.0.1:${port}`;
  for (let attempt = 0; attempt < 100; attempt++) {
    if (process.exitCode !== null) throw new Error(`Wrangler exited with ${process.exitCode}`);
    try {
      await fetch(url);
      return { process, url };
    } catch {
      await delay(100);
    }
  }
  globalThis.process.kill(-process.pid, "SIGTERM");
  throw new Error("Wrangler did not start");
}

async function stopServer(server) {
  if (server.process.exitCode !== null) return;
  const stopped = new Promise((resolve) => server.process.once("exit", resolve));
  globalThis.process.kill(-server.process.pid, "SIGTERM");
  await stopped;
}

function connect(base, code, name, hostToken, playerToken) {
  const headers = {
    ...(hostToken ? { "X-Cuvo-Host-Token": hostToken } : {}),
    ...(playerToken ? { "X-Cuvo-Player-Token": playerToken } : {}),
  };
  const socket = new WebSocket(`${base.replace("http:", "ws:")}/v1/rooms/${code}/connect?name=${encodeURIComponent(name)}`, { headers });
  const messages = [];
  socket.addEventListener("message", (event) => messages.push(JSON.parse(event.data)));
  return { socket, messages };
}

async function waitFor(check, message) {
  for (let attempt = 0; attempt < 100; attempt++) {
    if (check()) return;
    await delay(50);
  }
  throw new Error(message);
}

function names(client) {
  const states = client.messages.filter((message) => message.type === "room_state");
  return states.at(-1)?.participants.map((participant) => participant.name).sort();
}

async function createRoom(url) {
  const response = await fetch(`${url}/v1/rooms`, { method: "POST" });
  assert.equal(response.status, 201);
  const body = await response.json();
  assert.equal(body.version, 1);
  assert.match(body.code, /^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$/);
  assert.match(body.hostToken, /^[0-9a-f]{64}$/);
  return body;
}

async function rejectedConnection(base, code, name, headers = {}) {
  const socket = new WebSocket(`${base.replace("http:", "ws:")}/v1/rooms/${code}/connect?name=${encodeURIComponent(name)}`, { headers });
  return new Promise((resolve, reject) => {
    socket.once("unexpected-response", (_request, response) => resolve(response.statusCode));
    socket.once("open", () => reject(new Error("Invalid connection was accepted")));
    socket.once("error", reject);
  });
}

test("rooms synchronize connections, isolate participants, and survive restart", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-rooms-"));
  const port = await freePort();
  let server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });

  const { code, hostToken } = await createRoom(server.url);
  const { code: otherCode } = await createRoom(server.url);
  const lookup = await fetch(`${server.url}/v1/rooms/${code.toLowerCase()}`);
  assert.equal(lookup.status, 200);
  assert.deepEqual(await lookup.json(), { version: 1, code });
  const missing = await fetch(`${server.url}/v1/rooms/${crypto.randomUUID()}/connect?name=Test`);
  assert.equal(missing.status, 404);
  assert.deepEqual(await missing.json(), { version: 1, error: "room_not_found" });
  const invalid = await fetch(`${server.url}/v1/rooms/invalid/connect`);
  assert.equal(invalid.status, 400);
  const absent = await fetch(`${server.url}/v1/rooms/${crypto.randomUUID()}`);
  assert.equal(absent.status, 404);

  assert.equal(await rejectedConnection(server.url, code, "Invalid", { "X-Cuvo-Host-Token": "0".repeat(64) }), 403);
  assert.equal(await rejectedConnection(server.url, code, "a\u0000b"), 400);
  assert.equal(await rejectedConnection(server.url, code, "🧩".repeat(31)), 400);

  const ana = connect(server.url, code.toLowerCase(), "Ana", hostToken);
  const luis = connect(server.url, code, "Luis");
  const other = connect(server.url, otherCode, "Otra sala");
  clients.push(ana, luis, other);
  await waitFor(() => JSON.stringify(names(ana)) === '["Ana","Luis"]' && JSON.stringify(names(luis)) === '["Ana","Luis"]' && JSON.stringify(names(other)) === '["Otra sala"]', "participants did not synchronize");
  assert.ok(ana.messages.every((message) => message.version === 1));
  const state = ana.messages.filter(message => message.type === "room_state").at(-1);
  assert.deepEqual(state.participants.map(({ name, role }) => ({ name, role })).sort((a, b) => a.name.localeCompare(b.name)), [
    { name: "Ana", role: "host" },
    { name: "Luis", role: "guest" },
  ]);
  assert.ok(!JSON.stringify(state).includes(hostToken));
  const unicode = connect(server.url, code, "🧩".repeat(30));
  clients.push(unicode);
  await waitFor(() => names(unicode)?.length === 3, "valid Unicode name was rejected");
  unicode.socket.close();
  luis.socket.close();
  await waitFor(() => JSON.stringify(names(ana)) === '["Ana"]', "disconnect was not broadcast");
  assert.deepEqual(names(other), ["Otra sala"]);

  const abruptURL = `${server.url.replace("http:", "ws:")}/v1/rooms/${code}/connect?name=Abrupt`;
  const abrupt = spawn(process.execPath, ["-e", "new WebSocket(process.argv[1]); setInterval(() => {}, 1000)", abruptURL], { stdio: "ignore" });
  try {
    await waitFor(() => JSON.stringify(names(ana)) === '["Abrupt","Ana"]', "abrupt client did not connect");
  } finally {
    abrupt.kill("SIGKILL");
    await new Promise((resolve) => abrupt.once("exit", resolve));
  }
  await waitFor(() => JSON.stringify(names(ana)) === '["Ana"]', "abrupt disconnect was not broadcast");

  ana.socket.close();
  other.socket.close();
  await stopServer(server);
  server = await startServer(port, storage);
  const reconnected = connect(server.url, code, "Ana", hostToken);
  clients.push(reconnected);
  await waitFor(() => JSON.stringify(names(reconnected)) === '["Ana"]', "room did not survive restart");
  assert.equal(reconnected.messages.at(-1).participants[0].role, "host");
});

test("legacy UUID rooms remain accessible after upgrade", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-legacy-"));
  const fixture = join(storage, "legacy-worker.mjs");
  const config = join(storage, "wrangler.json");
  await writeFile(fixture, `
    import { DurableObject } from "cloudflare:workers";
    export class Room extends DurableObject {
      async fetch() { await this.ctx.storage.put("created", true); return new Response("ok"); }
    }
    export default { async fetch(request, env) {
      const id = env.ROOMS.idFromName(new URL(request.url).pathname.slice(1));
      return env.ROOMS.get(id).fetch(request);
    } };
  `);
  await writeFile(config, JSON.stringify({
    name: "cuvotimer-rooms", main: fixture, compatibility_date: "2026-12-04",
    durable_objects: { bindings: [{ name: "ROOMS", class_name: "Room" }] },
    migrations: [{ tag: "v1", new_sqlite_classes: ["Room"] }],
  }));
  const port = await freePort();
  let server = await startServer(port, storage, config);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const code = crypto.randomUUID();
  assert.equal((await fetch(`${server.url}/${code}`)).status, 200);
  await stopServer(server);
  server = await startServer(port, storage);
  const lookup = await fetch(`${server.url}/v1/rooms/${code.toUpperCase()}`);
  assert.equal(lookup.status, 200);
  assert.deepEqual(await lookup.json(), { version: 1, code });
  const guest = connect(server.url, code, "Invitado");
  clients.push(guest);
  await waitFor(() => JSON.stringify(names(guest)) === '["Invitado"]', "legacy room did not connect");
  assert.equal(guest.messages.at(-1).participants[0].role, "guest");
});

test("only the host starts a round and all clients recover the same scramble", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-round-"));
  const port = await freePort();
  let server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const host = connect(server.url, code, "Ana", hostToken);
  const guest = connect(server.url, code, "Luis");
  clients.push(host, guest);
  await waitFor(() => names(host)?.length === 2 && names(guest)?.length === 2, "clients did not connect");
  assert.equal(host.messages.at(-1).round, null);

  const start = (scramble, token) => fetch(`${server.url}/v1/rooms/${code.toLowerCase()}/round`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { "X-Cuvo-Host-Token": token } : {}) },
    body: JSON.stringify({ scramble }),
  });
  assert.equal((await start("R U R'", undefined)).status, 403);
  assert.equal((await start("R U R'", "0".repeat(64))).status, 403);
  assert.equal((await start("R X", hostToken)).status, 400);
  assert.equal((await start("R U Fw'", hostToken)).status, 400);
  assert.equal((await start("R ".repeat(3000), hostToken)).status, 400);
  assert.equal(host.messages.at(-1).round, null);

  const responses = await Promise.all(Array.from({ length: 8 }, (_, index) => start(index % 2 ? "R U R'" : "F2 D L'", hostToken)));
  assert.ok(responses.every(response => response.status === 200));
  const rounds = await Promise.all(responses.map(response => response.json()));
  assert.ok(rounds.every(response => JSON.stringify(response) === JSON.stringify(rounds[0])));
  const round = rounds[0].round;
  assert.match(round.id, /^[0-9a-f-]{36}$/);
  assert.deepEqual(round.players, []);
  const legacyResult = await fetch(`${server.url}/v1/rooms/${code}/round/result`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": "a".repeat(64) },
    body: JSON.stringify({ roundId: round.id, milliseconds: 12480 }),
  });
  assert.equal(legacyResult.status, 403);
  assert.equal((await legacyResult.json()).error, "not_round_player");
  await waitFor(() => host.messages.at(-1)?.round?.id === round.id && guest.messages.at(-1)?.round?.id === round.id, "round was not synchronized");
  assert.deepEqual(host.messages.at(-1).round, guest.messages.at(-1).round);
  const retry = await start("B U2", hostToken);
  assert.deepEqual((await retry.json()).round, round);

  guest.socket.close();
  const reconnected = connect(server.url, code, "Luis");
  clients.push(reconnected);
  await waitFor(() => reconnected.messages.at(-1)?.round?.id === round.id, "reconnection lost round");
  assert.deepEqual(reconnected.messages.at(-1).round, round);
  host.socket.close();
  reconnected.socket.close();
  await stopServer(server);
  server = await startServer(port, storage);
  const afterRestart = connect(server.url, code, "Ana", hostToken);
  clients.push(afterRestart);
  await waitFor(() => afterRestart.messages.at(-1)?.round?.id === round.id, "restart lost round");
  assert.deepEqual(afterRestart.messages.at(-1).round, round);
});

test("3x3 BLD rooms accept wide moves and cube rotations", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-bld-"));
  const server = await startServer(await freePort(), storage);
  t.after(async () => {
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const created = await fetch(`${server.url}/v1/rooms`, {
    method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ category: "3x3 BLD" }),
  });
  assert.equal(created.status, 201);
  const { code, hostToken } = await created.json();
  const start = (scramble) => fetch(`${server.url}/v1/rooms/${code}/round`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": hostToken },
    body: JSON.stringify({ scramble }),
  });
  assert.equal((await start("R U 3Fw'")).status, 400);
  const scramble = "R2 U2 F' Fw' Dw x2";
  const result = await start(scramble);
  assert.equal(result.status, 200);
  const { round } = await result.json();
  assert.equal(round.category, "3x3 BLD");
  assert.equal(round.scramble, scramble);
});

test("players synchronize results across retries and reconnects", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-results-"));
  const port = await freePort();
  let server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const hostPlayer = "a".repeat(64);
  const guestToken = "b".repeat(64);
  const outsiderToken = "c".repeat(64);
  assert.equal(await rejectedConnection(server.url, code, "Invalid", { "X-Cuvo-Player-Token": "invalid" }), 403);
  const host = connect(server.url, code, "Ana", hostToken, hostPlayer);
  const guest = connect(server.url, code, "Luis", undefined, guestToken);
  const duplicate = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(host, guest, duplicate);
  await waitFor(() => names(duplicate)?.length === 2 && names(host)?.length === 2, "players did not connect");
  const start = await fetch(`${server.url}/v1/rooms/${code}/round`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": hostToken },
    body: JSON.stringify({ scramble: "R U R'" }),
  });
  assert.equal(start.status, 200);
  const { round } = await start.json();
  assert.equal(round.players.length, 2);
  assert.deepEqual(round.players.map(({ name, status, milliseconds }) => ({ name, status, milliseconds })).sort((a, b) => a.name.localeCompare(b.name)), [
    { name: "Ana", status: "ready", milliseconds: null },
    { name: "Luis", status: "ready", milliseconds: null },
  ]);
  assert.ok(!JSON.stringify(host.messages.at(-1)).includes(guestToken));
  const outsider = connect(server.url, code, "Visitante", undefined, outsiderToken);
  clients.push(outsider);
  await waitFor(() => names(outsider)?.length === 3, "outsider did not join");
  const update = (kind, token, body) => fetch(`${server.url}/v1/rooms/${code}/round/${kind}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { "X-Cuvo-Player-Token": token } : {}) },
    body: JSON.stringify({ roundId: round.id, ...body }),
  });
  const forbidden = await update("status", outsiderToken, {});
  assert.equal(forbidden.status, 403);
  assert.equal((await forbidden.json()).error, "not_round_player");
  assert.equal((await update("status", undefined, {})).status, 403);
  assert.equal((await update("result", hostPlayer, { milliseconds: 9 })).status, 400);
  assert.equal((await update("result", hostPlayer, { milliseconds: 10.5 })).status, 400);
  assert.equal((await update("status", guestToken, {})).status, 200);
  await waitFor(() => host.messages.at(-1)?.round?.players?.find(player => player.name === "Luis")?.status === "solving", "status was not broadcast");
  const attempts = await Promise.all([
    update("result", guestToken, { milliseconds: 14020 }),
    update("result", guestToken, { milliseconds: 15000 }),
  ]);
  assert.ok(attempts.every(response => response.status === 200));
  const accepted = (await attempts[0].json()).round.players.find(player => player.name === "Luis").milliseconds;
  assert.ok([14020, 15000].includes(accepted));
  assert.equal((await attempts[1].json()).round.players.find(player => player.name === "Luis").milliseconds, accepted);
  const lateStatus = await update("status", guestToken, {});
  assert.equal((await lateStatus.json()).round.players.find(player => player.name === "Luis").status, "finished");
  assert.equal((await update("result", hostPlayer, { milliseconds: 12480 })).status, 200);
  await waitFor(() => host.messages.at(-1)?.round?.players?.every(player => player.status === "finished"), "results were not broadcast");
  guest.socket.close();
  duplicate.socket.close();
  const reconnected = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(reconnected);
  await waitFor(() => reconnected.messages.at(-1)?.round?.players?.every(player => player.status === "finished"), "reconnect lost results");
  assert.equal(reconnected.messages.at(-1).round.players.find(player => player.name === "Luis").milliseconds, accepted);
  const recoveredGuest = reconnected.messages.at(-1).round.players.find(player => player.name === "Luis");
  assert.deepEqual({ solveCount: recoveredGuest.solveCount, averageMilliseconds: recoveredGuest.averageMilliseconds,
    lastMilliseconds: recoveredGuest.lastMilliseconds, lastIsDnf: recoveredGuest.lastIsDnf },
  { solveCount: 1, averageMilliseconds: accepted, lastMilliseconds: accepted, lastIsDnf: false });
  host.socket.close();
  outsider.socket.close();
  reconnected.socket.close();
  await stopServer(server);
  server = await startServer(port, storage);
  const afterRestart = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(afterRestart);
  await waitFor(() => afterRestart.messages.at(-1)?.round?.players?.every(player => player.status === "finished"), "restart lost results");
  assert.equal(afterRestart.messages.at(-1).round.players.find(player => player.name === "Luis").milliseconds, accepted);
});

test("statistics preserve prior solves, exclude DNF and recover legacy results", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-statistics-"));
  const fixture = join(storage, "statistics-worker.mjs");
  const config = join(storage, "wrangler.json");
  const legacyToken = "d".repeat(64);
  const guestToken = "e".repeat(64);
  const thirdToken = "f".repeat(64);
  const legacyId = createHash("sha256").update(legacyToken).digest("hex");
  const guestId = createHash("sha256").update(guestToken).digest("hex");
  const thirdId = createHash("sha256").update(thirdToken).digest("hex");
  const round = { id: crypto.randomUUID(), scramble: "R U", players: [
    { id: legacyId, name: "Ana", role: "host", status: "finished", milliseconds: 12480 },
    { id: guestId, name: "Luis", role: "guest", status: "ready", milliseconds: null },
    { id: thirdId, name: "Alex", role: "guest", status: "ready", milliseconds: null },
  ] };
  const stats = {
    [guestId]: { solveCount: 4, validCount: 3, totalMilliseconds: "30001", lastMilliseconds: 9000, lastIsDnf: false },
    [thirdId]: { solveCount: 3, validCount: 2, totalMilliseconds: "20000", lastMilliseconds: 9000, lastIsDnf: false },
  };
  await writeFile(fixture, `
    import { DurableObject } from "cloudflare:workers";
    export class Room extends DurableObject {
      async fetch() {
        await this.ctx.storage.put(${JSON.stringify({ created: true, hostHash: legacyId, round, playerStats: stats })});
        return new Response("ok");
      }
    }
    export default { async fetch(request, env) {
      return env.ROOMS.get(env.ROOMS.idFromName(new URL(request.url).pathname.slice(1))).fetch(request);
    } };
  `);
  await writeFile(config, JSON.stringify({
    name: "cuvotimer-rooms", main: fixture, compatibility_date: "2026-12-04",
    durable_objects: { bindings: [{ name: "ROOMS", class_name: "Room" }] },
    migrations: [{ tag: "v1", new_sqlite_classes: ["Room"] }],
  }));
  const port = await freePort();
  let server = await startServer(port, storage, config);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const code = "ABCDE2";
  assert.equal((await fetch(`${server.url}/${code}`)).status, 200);
  await stopServer(server);
  server = await startServer(port, storage);
  const guest = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(guest);
  await waitFor(() => guest.messages.at(-1)?.round?.id === round.id, "stored round did not load");
  const players = () => guest.messages.at(-1).round.players;
  assert.equal(players().find(player => player.name === "Ana").solveCount, 1);
  assert.equal(players().find(player => player.name === "Ana").averageMilliseconds, 12480);
  const legacyHistory = await fetch(`${server.url}/v1/rooms/${code}/history/${legacyId}`, {
    headers: { "X-Cuvo-Player-Token": guestToken },
  });
  assert.equal(legacyHistory.status, 200);
  assert.deepEqual(await legacyHistory.json(), {
    version: 1, results: [{ roundNumber: 1, milliseconds: 12480 }], nextBefore: null,
  });
  assert.equal(players().find(player => player.name === "Luis").averageMilliseconds, 10000);
  const result = (token, body) => fetch(`${server.url}/v1/rooms/${code}/round/result`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify({ roundId: round.id, ...body }),
  });
  assert.equal((await result(guestToken, { dnf: true, milliseconds: 12345 })).status, 400);
  assert.equal((await result(guestToken, { dnf: "true" })).status, 400);
  const validResult = await result(thirdToken, { milliseconds: 16000 });
  const third = (await validResult.json()).round.players.find(player => player.name === "Alex");
  assert.deepEqual({ solveCount: third.solveCount, averageMilliseconds: third.averageMilliseconds,
    lastMilliseconds: third.lastMilliseconds, lastIsDnf: third.lastIsDnf },
  { solveCount: 4, averageMilliseconds: 12000, lastMilliseconds: 16000, lastIsDnf: false });
  const attempts = await Promise.all(Array.from({ length: 5 }, () => result(guestToken, { dnf: true })));
  for (const response of attempts) {
    assert.equal(response.status, 200);
    const player = (await response.json()).round.players.find(entry => entry.name === "Luis");
    assert.deepEqual({ solveCount: player.solveCount, averageMilliseconds: player.averageMilliseconds,
      lastMilliseconds: player.lastMilliseconds, lastIsDnf: player.lastIsDnf },
    { solveCount: 5, averageMilliseconds: 10000, lastMilliseconds: null, lastIsDnf: true });
  }
  const legacyRetry = await result(legacyToken, { milliseconds: 13000 });
  const legacy = (await legacyRetry.json()).round.players.find(player => player.name === "Ana");
  assert.equal(legacy.solveCount, 1);
  assert.equal(legacy.averageMilliseconds, 12480);
  guest.socket.close();
  await stopServer(server);
  server = await startServer(port, storage);
  const reconnected = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(reconnected);
  await waitFor(() => reconnected.messages.at(-1)?.round?.players?.find(player => player.name === "Luis")?.lastIsDnf, "DNF statistics did not survive restart");
  const recovered = reconnected.messages.at(-1).round.players.find(player => player.name === "Luis");
  assert.equal(recovered.solveCount, 5);
  assert.equal(recovered.averageMilliseconds, 10000);
  const legacyHost = connect(server.url, code, "Ana", legacyToken, legacyToken);
  clients.push(legacyHost);
  await waitFor(() => names(legacyHost)?.length === 2, "legacy host did not connect");
  const next = await fetch(`${server.url}/v1/rooms/${code}/round`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": legacyToken },
    body: JSON.stringify({ scramble: "F U", previousRoundId: round.id }),
  });
  assert.equal(next.status, 200);
  const nextRound = (await next.json()).round;
  assert.equal(nextRound.number, 2);
  assert.equal(nextRound.players.find(player => player.name === "Ana").solveCount, 1);
  assert.equal(nextRound.players.find(player => player.name === "Ana").averageMilliseconds, 12480);
});

test("points are awarded once at round completion, including ties and DNF", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-points-"));
  const port = await freePort();
  const server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const tokens = ["1".repeat(64), "2".repeat(64), "3".repeat(64)];
  const host = connect(server.url, code, "Ana", hostToken, tokens[0]);
  clients.push(host, connect(server.url, code, "Luis", undefined, tokens[1]), connect(server.url, code, "Mia", undefined, tokens[2]));
  await waitFor(() => names(host)?.length === 3, "players did not connect");
  const start = async (previousRoundId, force = false) => {
    const response = await fetch(`${server.url}/v1/rooms/${code}/round`, {
      method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": hostToken },
      body: JSON.stringify({ scramble: "R U", previousRoundId, force }),
    });
    assert.equal(response.status, 200);
    return (await response.json()).round;
  };
  const submit = async (roundId, token, milliseconds) => {
    const response = await fetch(`${server.url}/v1/rooms/${code}/round/result`, {
      method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
      body: JSON.stringify({ roundId, ...(milliseconds === null ? { dnf: true } : { milliseconds }) }),
    });
    assert.equal(response.status, 200);
    return (await response.json()).round;
  };
  const player = (round, name) => round.players.find(entry => entry.name === name);
  const first = await start();
  assert.equal(first.lastScoredRound, null);
  await submit(first.id, tokens[0], 12001);
  let state = await submit(first.id, tokens[1], 12009);
  assert.equal(player(state, "Ana").points, 0);
  state = await submit(first.id, tokens[2], 13000);
  assert.equal(state.lastScoredRound, 1);
  assert.deepEqual([player(state, "Ana").points, player(state, "Ana").lastWinRound], [1, 1]);
  assert.deepEqual([player(state, "Luis").points, player(state, "Luis").lastWinRound], [1, 1]);
  assert.deepEqual([player(state, "Mia").points, player(state, "Mia").lastWinRound], [0, null]);
  state = await submit(first.id, tokens[2], 13000);
  assert.equal(player(state, "Ana").points, 1);
  const second = await start(first.id);
  assert.equal(second.lastScoredRound, 1);
  await submit(second.id, tokens[2], 11000);
  const third = await start(second.id, true);
  assert.equal(third.lastScoredRound, 2);
  assert.deepEqual([player(third, "Mia").points, player(third, "Mia").lastWinRound], [1, 2]);
  assert.equal(player(third, "Ana").points, 1);
  assert.equal((await start(second.id, true)).id, third.id);
  for (const token of tokens) state = await submit(third.id, token, null);
  assert.equal(state.lastScoredRound, 3);
  assert.deepEqual(state.players.map(entry => entry.points), [1, 1, 1]);
  assert.ok(state.players.every(entry => entry.lastWinRound !== state.lastScoredRound));
});

test("host advances completed rounds once and includes late arrivals", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-next-round-"));
  const port = await freePort();
  let server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const hostPlayer = "1".repeat(64);
  const guestToken = "2".repeat(64);
  const lateToken = "3".repeat(64);
  const host = connect(server.url, code, "Ana", hostToken, hostPlayer);
  const guest = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(host, guest);
  await waitFor(() => names(host)?.length === 2, "initial players did not connect");
  const start = (payload, token = hostToken) => fetch(`${server.url}/v1/rooms/${code}/round`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": token },
    body: JSON.stringify(payload),
  });
  const result = (roundId, token, milliseconds) => fetch(`${server.url}/v1/rooms/${code}/round/result`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify({ roundId, milliseconds }),
  });
  const first = (await (await start({ scramble: "R U" })).json()).round;
  assert.equal(first.number, 1);
  assert.equal((await start({ scramble: "F U", previousRoundId: first.id }, "0".repeat(64))).status, 403);
  assert.equal((await start({ scramble: "F U", previousRoundId: first.id })).status, 409);
  assert.equal((await result(first.id, hostPlayer, 10000)).status, 200);
  guest.socket.close();
  await waitFor(() => names(host)?.length === 1, "guest did not disconnect");
  const incomplete = await start({ scramble: "F U", previousRoundId: first.id });
  assert.equal(incomplete.status, 409);
  assert.equal((await incomplete.json()).error, "round_incomplete");
  const reconnected = connect(server.url, code, "Luis", undefined, guestToken);
  const late = connect(server.url, code, "Alex", undefined, lateToken);
  clients.push(reconnected, late);
  await waitFor(() => names(host)?.length === 3, "players did not reconnect");
  assert.equal((await result(first.id, lateToken, 15000)).status, 403);
  assert.equal((await result(first.id, guestToken, 14000)).status, 200);
  const attempts = await Promise.all(Array.from({ length: 5 }, () => start({ scramble: "F U", previousRoundId: first.id })));
  assert.ok(attempts.every(response => response.status === 200));
  const secondRounds = await Promise.all(attempts.map(async response => (await response.json()).round));
  const second = secondRounds[0];
  assert.ok(secondRounds.every(round => round.id === second.id));
  assert.notEqual(second.id, first.id);
  assert.equal(second.number, 2);
  assert.equal(second.scramble, "F U");
  assert.deepEqual(second.players.map(player => player.name).sort(), ["Alex", "Ana", "Luis"]);
  assert.deepEqual(second.players.map(player => player.status), ["ready", "ready", "ready"]);
  assert.equal(second.players.find(player => player.name === "Ana").averageMilliseconds, 10000);
  assert.equal(second.players.find(player => player.name === "Alex").solveCount, 0);
  await waitFor(() => late.messages.at(-1)?.round?.id === second.id && host.messages.at(-1)?.round?.id === second.id, "second round was not synchronized");
  assert.equal((await result(second.id, hostPlayer, 20000)).status, 200);
  assert.equal((await result(second.id, guestToken, 16000)).status, 200);
  assert.equal((await result(second.id, lateToken, 12000)).status, 200);
  host.socket.close();
  await waitFor(() => names(late)?.length === 2, "host did not disconnect");
  const noHost = await start({ scramble: "L D", previousRoundId: second.id });
  assert.equal(noHost.status, 409);
  assert.equal((await noHost.json()).error, "host_disconnected");
  const returnedHost = connect(server.url, code, "Ana", hostToken, hostPlayer);
  clients.push(returnedHost);
  await waitFor(() => names(returnedHost)?.length === 3, "host did not reconnect");
  const third = (await (await start({ scramble: "L D", previousRoundId: second.id })).json()).round;
  assert.equal(third.number, 3);
  assert.equal(third.players.find(player => player.name === "Ana").solveCount, 2);
  assert.equal(third.players.find(player => player.name === "Ana").averageMilliseconds, 15000);
  assert.equal(third.players.find(player => player.name === "Alex").solveCount, 1);
  const stale = await start({ scramble: "R D", previousRoundId: first.id });
  assert.equal(stale.status, 409);
  assert.equal((await stale.json()).error, "round_conflict");
  for (const client of clients) client.socket.close();
  await stopServer(server);
  const fixture = join(storage, "history-worker.mjs");
  const config = join(storage, "history-wrangler.json");
  await writeFile(fixture, `
    import { DurableObject } from "cloudflare:workers";
    export class Room extends DurableObject {
      async fetch() { return Response.json(Object.fromEntries(await this.ctx.storage.list({prefix: "result:"}))); }
    }
    export default { async fetch(request, env) {
      return env.ROOMS.get(env.ROOMS.idFromName(new URL(request.url).pathname.slice(1))).fetch(request);
    } };
  `);
  await writeFile(config, JSON.stringify({
    name: "cuvotimer-rooms", main: fixture, compatibility_date: "2026-12-04",
    durable_objects: { bindings: [{ name: "ROOMS", class_name: "Room" }] },
    migrations: [{ tag: "v1", new_sqlite_classes: ["Room"] }],
  }));
  server = await startServer(port, storage, config);
  const history = await (await fetch(`${server.url}/${code}`)).json();
  const hostId = createHash("sha256").update(hostPlayer).digest("hex");
  assert.deepEqual(history[`result:1:${hostId}`], { roundId: first.id, playerId: hostId, milliseconds: 10000 });
  assert.deepEqual(history[`result:2:${hostId}`], { roundId: second.id, playerId: hostId, milliseconds: 20000 });
  assert.equal(Object.keys(history).length, 5);
});

test("forcing a round records pending players as DNF exactly once", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-forced-round-"));
  const port = await freePort();
  const server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const hostPlayer = "1".repeat(64), guestToken = "2".repeat(64), stalledToken = "3".repeat(64), lateToken = "4".repeat(64);
  const host = connect(server.url, code, "Ana", hostToken, hostPlayer);
  clients.push(host, connect(server.url, code, "Luis", undefined, guestToken), connect(server.url, code, "Mia", undefined, stalledToken));
  await waitFor(() => names(host)?.length === 3, "players did not connect");
  const start = (payload, token = hostToken) => fetch(`${server.url}/v1/rooms/${code}/round`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": token }, body: JSON.stringify(payload),
  });
  const action = (roundId, token, path, extra = {}) => fetch(`${server.url}/v1/rooms/${code}/round/${path}`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token }, body: JSON.stringify({ roundId, ...extra }),
  });
  assert.equal((await start({ scramble: "R U", force: true })).status, 400);
  assert.equal((await start({ scramble: "R U", force: "true" })).status, 400);
  const first = (await (await start({ scramble: "R U" })).json()).round;
  for (const token of [hostPlayer, guestToken, stalledToken]) {
    assert.equal((await action(first.id, token, "result", { milliseconds: 10000 })).status, 200);
  }
  const second = (await (await start({ scramble: "F U", previousRoundId: first.id })).json()).round;
  assert.equal((await action(second.id, hostPlayer, "result", { milliseconds: 12000 })).status, 200);
  assert.equal((await action(second.id, guestToken, "status")).status, 200);
  const late = connect(server.url, code, "Alex", undefined, lateToken);
  clients.push(late);
  await waitFor(() => names(host)?.length === 4, "late player did not connect");
  const incomplete = await start({ scramble: "L D", previousRoundId: second.id });
  assert.equal(incomplete.status, 409);
  assert.equal((await incomplete.json()).error, "round_incomplete");
  assert.equal((await start({ scramble: "L D", previousRoundId: second.id, force: "true" })).status, 400);
  assert.equal((await start({ scramble: "L D", previousRoundId: second.id, force: true }, "0".repeat(64))).status, 403);
  const [forced, racingResult] = await Promise.all([
    start({ scramble: "L D", previousRoundId: second.id, force: true }),
    action(second.id, guestToken, "result", { milliseconds: 14000 }),
  ]);
  assert.equal(forced.status, 200);
  assert.ok([200, 409].includes(racingResult.status));
  const third = (await forced.json()).round;
  assert.equal(third.number, 3);
  const ana = third.players.find(player => player.name === "Ana");
  const luis = third.players.find(player => player.name === "Luis");
  const mia = third.players.find(player => player.name === "Mia");
  const alex = third.players.find(player => player.name === "Alex");
  assert.deepEqual([ana.solveCount, ana.lastMilliseconds, ana.averageMilliseconds], [2, 12000, 11000]);
  assert.deepEqual([mia.solveCount, mia.lastMilliseconds, mia.lastIsDnf, mia.averageMilliseconds], [2, null, true, 10000]);
  assert.deepEqual(mia.recentResults, [
    { roundNumber: 2, milliseconds: null }, { roundNumber: 1, milliseconds: 10000 },
  ]);
  assert.equal(luis.solveCount, 2);
  if (racingResult.status === 200) {
    assert.deepEqual([luis.lastMilliseconds, luis.lastIsDnf, luis.averageMilliseconds], [14000, false, 12000]);
  } else {
    assert.deepEqual([luis.lastMilliseconds, luis.lastIsDnf, luis.averageMilliseconds], [null, true, 10000]);
  }
  assert.deepEqual([alex.solveCount, alex.lastIsDnf, alex.averageMilliseconds], [0, false, null]);
  const acknowledged = await action(second.id, hostPlayer, "result", { milliseconds: 12000 });
  assert.equal(acknowledged.status, 200);
  assert.equal((await acknowledged.json()).round.id, third.id);
  const forcedDnf = await action(second.id, stalledToken, "result", { dnf: true });
  assert.equal(forcedDnf.status, 409);
  assert.equal((await forcedDnf.json()).error, "round_closed");
  assert.equal((await action(second.id, hostPlayer, "result", { milliseconds: 14000 })).status, 409);
  const retry = await start({ scramble: "L D", previousRoundId: second.id, force: true });
  assert.equal(retry.status, 200);
  const repeated = (await retry.json()).round;
  assert.equal(repeated.id, third.id);
  assert.equal(repeated.players.find(player => player.name === "Mia").solveCount, 2);
  assert.equal((await action(second.id, stalledToken, "result", { milliseconds: 20000 })).status, 409);
  await waitFor(() => late.messages.at(-1)?.round?.id === third.id, "forced round was not broadcast");
  const miaId = createHash("sha256").update(stalledToken).digest("hex");
  const history = (token, query = "", playerId = miaId) => fetch(`${server.url}/v1/rooms/${code}/history/${playerId}${query}`, {
    headers: { "X-Cuvo-Player-Token": token },
  });
  assert.equal((await history("5".repeat(64))).status, 403);
  assert.equal((await history(lateToken, "", "invalid")).status, 400);
  assert.equal((await history(lateToken, "?before=0")).status, 400);
  assert.equal((await history(lateToken, "", "f".repeat(64))).status, 404);
  const records = await history(lateToken);
  assert.equal(records.status, 200);
  assert.deepEqual(await records.json(), { version: 1, results: [
    { roundNumber: 2, milliseconds: null }, { roundNumber: 1, milliseconds: 10000 },
  ], nextBefore: null });
  assert.deepEqual(await (await history(hostPlayer, "?before=2")).json(), {
    version: 1, results: [{ roundNumber: 1, milliseconds: 10000 }], nextBefore: null,
  });
  assert.deepEqual(await (await history(hostPlayer, "?before=1")).json(), {
    version: 1, results: [], nextBefore: null,
  });
  let current = third;
  for (let number = 3; number <= 7; number++) {
    const response = await start({ scramble: "R U", previousRoundId: current.id, force: true });
    assert.equal(response.status, 200);
    current = (await response.json()).round;
  }
  const hostAfterSkipping = current.players.find(player => player.name === "Ana");
  assert.deepEqual([hostAfterSkipping.solveCount, hostAfterSkipping.lastIsDnf, hostAfterSkipping.averageMilliseconds], [7, true, 11000]);
  assert.deepEqual(hostAfterSkipping.recentResults, [7, 6, 5, 4, 3].map(roundNumber => ({ roundNumber, milliseconds: null })));
  const recent = current.players.find(player => player.name === "Mia");
  assert.equal(recent.solveCount, 7);
  assert.equal(recent.averageMilliseconds, 10000);
  assert.deepEqual(recent.recentResults, [7, 6, 5, 4, 3].map(roundNumber => ({ roundNumber, milliseconds: null })));
});

test("history pagination advances across empty rounds", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-history-pages-"));
  const fixture = join(storage, "history-seed.mjs");
  const config = join(storage, "wrangler.json");
  const token = "a".repeat(64);
  const playerId = createHash("sha256").update(token).digest("hex");
  const round = { id: crypto.randomUUID(), number: 250, scramble: "R U", players: [
    { id: playerId, name: "Ana", role: "host", status: "ready", milliseconds: null },
  ] };
  const saved = { created: true, round,
    [`result:1:${playerId}`]: { roundId: crypto.randomUUID(), playerId, milliseconds: 15000 },
    [`result:100:${playerId}`]: { roundId: crypto.randomUUID(), playerId, milliseconds: null },
  };
  await writeFile(fixture, `
    import { DurableObject } from "cloudflare:workers";
    export class Room extends DurableObject {
      async fetch() { await this.ctx.storage.put(${JSON.stringify(saved)}); return new Response("ok"); }
    }
    export default { async fetch(request, env) {
      return env.ROOMS.get(env.ROOMS.idFromName(new URL(request.url).pathname.slice(1))).fetch(request);
    } };
  `);
  await writeFile(config, JSON.stringify({ name: "cuvotimer-rooms", main: fixture,
    compatibility_date: "2026-12-04", durable_objects: { bindings: [{ name: "ROOMS", class_name: "Room" }] },
    migrations: [{ tag: "v1", new_sqlite_classes: ["Room"] }] }));
  const port = await freePort();
  let server = await startServer(port, storage, config);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const code = "ABCDE2";
  assert.equal((await fetch(`${server.url}/${code}`)).status, 200);
  await stopServer(server);
  server = await startServer(port, storage);
  const player = connect(server.url, code, "Ana", undefined, token);
  clients.push(player);
  await waitFor(() => player.messages.at(-1)?.round?.number === 250, "player did not connect");
  const getPage = async (query = "") => (await fetch(`${server.url}/v1/rooms/${code}/history/${playerId}${query}`, {
    headers: { "X-Cuvo-Player-Token": token },
  })).json();
  assert.deepEqual(await getPage(), { version: 1, results: [], nextBefore: 155 });
  assert.deepEqual(await getPage("?before=155"), { version: 1,
    results: [{ roundNumber: 100, milliseconds: null }], nextBefore: 59 });
  assert.deepEqual(await getPage("?before=59"), { version: 1,
    results: [{ roundNumber: 1, milliseconds: 15000 }], nextBefore: null });
});

test("room category remains fixed and inspection changes between rounds", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-room-rules-"));
  const port = await freePort();
  const server = await startServer(port, storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const invalid = await fetch(`${server.url}/v1/rooms`, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ category: "unknown" }) });
  assert.equal(invalid.status, 400);
  const created = await fetch(`${server.url}/v1/rooms`, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ category: "4x4" }) });
  assert.equal(created.status, 201);
  const { code, hostToken } = await created.json();
  const hostPlayer = "1".repeat(64), guestToken = "2".repeat(64);
  const host = connect(server.url, code, "Ana", hostToken, hostPlayer);
  const guest = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(host, guest);
  await waitFor(() => names(host)?.length === 2, "players did not connect");
  await waitFor(() => guest.messages.at(-1)?.category === "4x4", "category was not broadcast");
  const start = (body, token = hostToken) => fetch(`${server.url}/v1/rooms/${code}/round`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Host-Token": token }, body: JSON.stringify(body),
  });
  const action = (id, token, endpoint, data = {}) => fetch(`${server.url}/v1/rooms/${code}/round/${endpoint}`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify({ roundId: id, ...data }),
  });
  assert.equal((await start({ scramble: "R U", category: "unknown" })).status, 400);
  assert.equal((await start({ scramble: "R U", inspection: "true" })).status, 400);
  assert.equal((await start({ scramble: "R U", category: "3x3" })).status, 409);
  const first = (await (await start({ scramble: "Rw U" })).json()).round;
  assert.equal(first.category, "4x4");
  assert.equal(first.inspection, false);
  assert.equal((await action(first.id, hostPlayer, "status", { status: "inspecting" })).status, 409);
  assert.equal((await action(first.id, hostPlayer, "result", { milliseconds: 10000 })).status, 200);
  assert.equal((await action(first.id, guestToken, "result", { milliseconds: 12000 })).status, 200);
  assert.equal((await start({ scramble: "Rw U 3Rw'", previousRoundId: first.id, category: "4x4", inspection: true }, "0".repeat(64))).status, 403);
  assert.equal((await start({ scramble: "R U", previousRoundId: first.id, category: "3x3" })).status, 409);
  const second = (await (await start({ scramble: "Rw U 3Rw'", previousRoundId: first.id, category: "4x4", inspection: true })).json()).round;
  assert.equal(second.category, "4x4");
  assert.equal(second.inspection, true);
  assert.equal(second.players.find(player => player.name === "Ana").solveCount, 1);
  assert.equal(second.players.find(player => player.name === "Ana").points, 1);
  const inspection = await action(second.id, hostPlayer, "status", { status: "inspecting" });
  assert.equal((await inspection.json()).round.players.find(player => player.name === "Ana").status, "inspecting");
  assert.equal((await action(second.id, hostPlayer, "status")).status, 200);
  const delayed = await action(second.id, hostPlayer, "status", { status: "inspecting" });
  assert.equal((await delayed.json()).round.players.find(player => player.name === "Ana").status, "solving");
  assert.equal((await action(second.id, hostPlayer, "result", { milliseconds: 30000 })).status, 200);
  assert.equal((await action(second.id, guestToken, "result", { milliseconds: 25000 })).status, 200);
  const third = (await (await start({ scramble: "Rw R'", previousRoundId: second.id, category: "4x4", inspection: false })).json()).round;
  const ana = third.players.find(player => player.name === "Ana");
  assert.deepEqual([ana.solveCount, ana.averageMilliseconds, ana.points], [2, 20000, 1]);
  assert.equal(third.players.find(player => player.name === "Luis").points, 1);
  const hostId = createHash("sha256").update(hostPlayer).digest("hex");
  const history = await fetch(`${server.url}/v1/rooms/${code}/history/${hostId}`, { headers: { "X-Cuvo-Player-Token": hostPlayer } });
  assert.deepEqual((await history.json()).results, [
    { roundNumber: 2, milliseconds: 30000, category: "4x4" },
    { roundNumber: 1, milliseconds: 10000, category: "4x4" },
  ]);
  await waitFor(() => guest.messages.at(-1)?.round?.id === third.id, "rules were not broadcast");
  assert.equal((await start({ scramble: "(1,-2) /", previousRoundId: third.id, category: "Square 1", force: true })).status, 409);
  const fourth = (await (await start({ scramble: "Rw U", previousRoundId: third.id, force: true })).json()).round;
  assert.equal(fourth.category, "4x4");
  assert.equal(fourth.inspection, false);
});

test("the oldest connected player takes over after the host grace period and can transfer the role", { timeout: 90_000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-host-"));
  const server = await startServer(await freePort(), storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });

  const { code, hostToken } = await createRoom(server.url);
  const [hostPlayer, firstPlayer, secondPlayer] = ["a", "b", "c"].map(value => value.repeat(64));
  const open = async (name, player, creator) => {
    const client = connect(server.url, code, name, creator, player);
    clients.push(client);
    await waitFor(() => client.messages.at(-1)?.type === "room_state", "missing room state");
    return client;
  };
  const disconnect = client => client.socket.terminate();
  const snapshot = client => client.messages.at(-1);
  const hostName = client => snapshot(client)?.participants.find(player => player.role === "host")?.name;
  const post = (route, token, body, legacy = false) => fetch(`${server.url}/v1/rooms/${code}/${route}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", [legacy ? "X-Cuvo-Host-Token" : "X-Cuvo-Player-Token"]: token },
    body: JSON.stringify(body),
  });
  let host = await open("Ana", hostPlayer, hostToken);
  const first = await open("Luis", firstPlayer);
  const second = await open("Alex", secondPlayer);
  assert.equal(hostName(second), "Ana");
  const firstRound = await post("round", hostPlayer, { scramble: "R U" });
  assert.equal(firstRound.status, 200);
  const { round } = await firstRound.json();
  assert.equal((await post("round/result", hostPlayer, { roundId: round.id, milliseconds: 1000 })).status, 200);
  disconnect(host);
  await waitFor(() => hostName(first) === undefined, "host still shown as connected");
  const hostId = snapshot(first).round.players.find(player => player.name === "Ana").id;
  assert.equal(snapshot(first).presence[hostId], "reconnecting");
  assert.equal(snapshot(first).hostReconnecting, true);
  assert.equal((await post("round", firstPlayer, { scramble: "F2" })).status, 403);

  host = await open("Ana", hostPlayer, hostToken);
  assert.equal(hostName(host), "Ana");
  assert.equal(snapshot(host).round.players.find(player => player.name === "Ana").milliseconds, 1000);
  disconnect(host);
  await waitFor(() => hostName(first) === undefined, "second host disconnect was not observed");
  const deadline = Date.now() + 50_000;
  while (hostName(first) !== "Luis" && Date.now() < deadline) await delay(200);
  assert.equal(hostName(first), "Luis");
  assert.equal(snapshot(first).presence[hostId], "disconnected");
  assert.equal(snapshot(first).hostReconnecting, false);
  assert.equal(snapshot(first).round.players.find(player => player.id === hostId).status, "finished");

  const advance = { previousRoundId: round.id, force: true, scramble: "F2" };
  assert.equal((await post("round", hostToken, advance, true)).status, 403);
  assert.equal((await post("round", firstPlayer, advance)).status, 200);
  host = await open("Ana", hostPlayer, hostToken);
  assert.equal(hostName(host), "Luis");
  const ana = snapshot(host).participants.find(player => player.name === "Ana");
  assert.equal(ana.role, "guest");
  const history = await fetch(`${server.url}/v1/rooms/${code}/history/${ana.id}`, {
    headers: { "X-Cuvo-Player-Token": hostPlayer },
  });
  assert.equal(history.status, 200);
  assert.equal((await history.json()).results[0].milliseconds, 1000);
  const alex = snapshot(host).participants.find(player => player.name === "Alex");
  assert.equal((await post("host", hostPlayer, { playerId: alex.id })).status, 403);
  assert.equal((await post("host", firstPlayer, { playerId: alex.id })).status, 200);
  await waitFor(() => hostName(second) === "Alex", "transfer did not propagate");
  assert.equal((await post("host", secondPlayer, { playerId: ana.id })).status, 200);
  await waitFor(() => hostName(host) === "Ana", "transfer back did not propagate");
});

test("heartbeats, voluntary departure and reconnect leave the round result intact", { timeout: 15_000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-presence-"));
  const server = await startServer(await freePort(), storage);
  const { code, hostToken } = await createRoom(server.url);
  const host = connect(server.url, code, "Ana", hostToken, "a".repeat(64));
  const guestToken = "b".repeat(64);
  const guest = new WebSocket(`${server.url.replace("http:", "ws:")}/v1/rooms/${code}/connect?name=Luis&presence=1`, {
    headers: { "X-Cuvo-Player-Token": guestToken },
  });
  const clients = [host.socket, guest];
  t.after(async () => {
    clients.forEach(socket => socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  let pong = false;
  guest.on("message", message => { if (message.toString() === "cuvo-pong") pong = true; });
  guest.on("open", () => guest.send("cuvo-ping"));
  await waitFor(() => pong && names(host)?.length === 2, "heartbeat or presence missing");
  const post = (path, token, body) => fetch(`${server.url}/v1/rooms/${code}/round${path}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify(body),
  });
  const { round } = await (await post("", "a".repeat(64), { scramble: "R U" })).json();
  const id = round.players.find(player => player.name === "Luis").id;
  assert.equal((await post("/status", guestToken, { roundId: round.id })).status, 200);
  guest.close(1000, "leave");
  await waitFor(() => host.messages.at(-1)?.presence[id] === "left", "voluntary departure missing");
  assert.equal(host.messages.at(-1).round.players.find(player => player.id === id).status, "solving");
  const back = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(back.socket);
  await waitFor(() => names(host)?.length === 2 && !host.messages.at(-1)?.presence[id], "rejoin did not clear presence");
  assert.equal((await post("/result", guestToken, { roundId: round.id, milliseconds: 1750 })).status, 200);
  back.socket.close(1000, "leave");
  await waitFor(() => host.messages.at(-1)?.presence[id] === "left", "departure after result missing");
  const saved = host.messages.at(-1).round.players.find(player => player.id === id);
  assert.deepEqual([saved.status, saved.milliseconds, saved.solveCount], ["finished", 1750, 1]);
});
