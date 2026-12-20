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

function attemptFor(token) {
  const suffix = createHash("sha256").update(token ?? "").digest("hex").slice(0, 12);
  return `08d50f7b-5dde-4281-b333-${suffix}`;
}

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

function connect(base, code, name, hostToken, playerToken, collection = "rooms", spectator = false) {
  const headers = {
    ...(hostToken ? { "X-Cuvo-Host-Token": hostToken } : {}),
    ...(playerToken ? { "X-Cuvo-Player-Token": playerToken } : {}),
    ...(spectator ? { "X-Cuvo-Spectator": "1" } : {}),
  };
  const socket = new WebSocket(`${base.replace("http:", "ws:")}/v1/${collection}/${code}/connect?name=${encodeURIComponent(name)}`, { headers });
  const messages = [];
  socket.addEventListener("message", (event) => messages.push(JSON.parse(event.data)));
  return { socket, messages };
}

async function waitFor(check, message) {
  for (let attempt = 0; attempt < 100; attempt++) {
    if (await check()) return;
    await delay(50);
  }
  throw new Error(message);
}

function names(client) {
  const states = client.messages.filter((message) => message.type === "room_state");
  return states.at(-1)?.participants.map((participant) => participant.name).sort();
}

test("duplicate aliases keep distinct room numbers across reconnects and host transfer", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-room-aliases-"));
  const server = await startServer(await freePort(), storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const hostPlayer = "1".repeat(64);
  const firstPlayer = "2".repeat(64);
  const secondPlayer = "3".repeat(64);
  const host = connect(server.url, code, "Moderador", hostToken, hostPlayer);
  const state = client => client.messages.at(-1);
  clients.push(host);
  await waitFor(() => names(host)?.length === 1, "host did not connect");
  const alias = "Álias de prueba muy largo";
  const first = connect(server.url, code, alias, undefined, firstPlayer);
  const samePlayer = connect(server.url, code, alias, undefined, firstPlayer);
  clients.push(first, samePlayer);
  await waitFor(() => state(samePlayer)?.participants?.length === 2, "repeat socket added a participant");
  assert.deepEqual(state(samePlayer).aliasTags, {});

  const second = connect(server.url, code, alias.toUpperCase().normalize("NFD"), undefined, secondPlayer);
  clients.push(second);
  await waitFor(() => Object.keys(state(host).aliasTags).length === 2, "duplicate aliases were not numbered");
  const tags = state(host).aliasTags;
  const id = token => createHash("sha256").update(token).digest("hex");
  const firstId = id(firstPlayer);
  const secondId = id(secondPlayer);
  assert.ok(tags[firstId] > 0);
  assert.ok(tags[secondId] > 0);
  assert.notEqual(tags[firstId], tags[secondId]);
  assert.deepEqual(state(second).aliasTags, tags);
  assert.equal(state(host).participants.filter(participant => participant.id === firstId).length, 1);

  const room = `${server.url}/v1/rooms/${code}`;
  const post = (route, token, body) => fetch(`${room}/${route}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify(body),
  });
  const started = await post("round", hostPlayer, { scramble: "R U" });
  assert.equal(started.status, 200);
  const { round } = await started.json();
  assert.equal((await post("round/result", firstPlayer, { roundId: round.id, attemptId: attemptFor(firstPlayer), milliseconds: 12500 })).status, 200);
  assert.equal((await post("host", hostPlayer, { playerId: secondId })).status, 200);

  second.socket.close(1000, "leave");
  await waitFor(() => state(host).participants.every(participant => participant.id !== secondId), "player did not disconnect");
  assert.deepEqual(state(host).aliasTags, tags);
  const reconnected = connect(server.url, code, alias, undefined, secondPlayer);
  clients.push(reconnected);
  await waitFor(() => state(reconnected)?.round?.id === round.id, "player did not recover the round");
  const recovered = state(reconnected);
  assert.deepEqual(recovered.aliasTags, tags);
  assert.equal(recovered.participants.find(participant => participant.id === secondId).role, "host");
  assert.equal(recovered.round.players.find(player => player.id === firstId).milliseconds, 12500);
  assert.equal(recovered.round.players.find(player => player.id === secondId).milliseconds, null);
});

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
      async fetch(request) {
        await this.ctx.storage.put("created", true);
        if (new URL(request.url).searchParams.has("expired")) {
          await this.ctx.storage.put({ hasOpened: true, expiresAt: Date.now() - 1 });
        }
        return new Response("ok");
      }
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
  const expired = crypto.randomUUID();
  assert.equal((await fetch(`${server.url}/${code}`)).status, 200);
  assert.equal((await fetch(`${server.url}/${expired}?expired`)).status, 200);
  await stopServer(server);
  server = await startServer(port, storage);
  const lookup = await fetch(`${server.url}/v1/rooms/${code.toUpperCase()}`);
  assert.equal(lookup.status, 200);
  assert.deepEqual(await lookup.json(), { version: 1, code });
  const expiredLookup = await fetch(`${server.url}/v1/rooms/${expired}`);
  assert.equal(expiredLookup.status, 410);
  assert.deepEqual(await expiredLookup.json(), { version: 1, error: "room_expired" });
  assert.equal(await rejectedConnection(server.url, expired, "Invitado"), 410);
  const expiredRound = await fetch(`${server.url}/v1/rooms/${expired}/round`, { method: "POST" });
  assert.equal(expiredRound.status, 410);
  const guest = connect(server.url, code, "Invitado");
  clients.push(guest);
  await waitFor(() => JSON.stringify(names(guest)) === '["Invitado"]', "legacy room did not connect");
  assert.equal(guest.messages.at(-1).participants[0].role, "guest");
});

test("an empty room pauses for two hours and only a former member can reopen it", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-room-pause-"));
  const server = await startServer(await freePort(), storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await createRoom(server.url);
  const room = `${server.url}/v1/rooms/${code}`;
  const anaToken = "a".repeat(64);
  const luisToken = "b".repeat(64);
  const guestToken = "c".repeat(64);
  const ana = connect(server.url, code, "Ana", hostToken, anaToken);
  await waitFor(() => names(ana)?.length === 1, "host did not enter");
  const luis = connect(server.url, code, "Luis", undefined, luisToken);
  clients.push(ana, luis);
  await waitFor(() => names(luis)?.length === 2, "guest did not enter");
  const post = (route, token, body) => fetch(`${room}/${route}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify(body),
  });
  const created = await post("round", anaToken, { scramble: "R U R'" });
  assert.equal(created.status, 200);
  const { round } = await created.json();
  const luisId = createHash("sha256").update(luisToken).digest("hex");
  assert.equal((await post("host", anaToken, { playerId: luisId })).status, 200);
  assert.equal((await post("round/result", luisToken, { roundId: round.id, attemptId: attemptFor(luisToken), milliseconds: 12500 })).status, 200);
  const beforeLeaving = Date.now();
  ana.socket.close(1000, "leave");
  luis.socket.close(1000, "leave");
  let paused;
  await waitFor(async () => {
    const lookup = await fetch(room);
    if (lookup.status !== 423) return false;
    paused = await lookup.json();
    return true;
  }, "room did not pause");
  assert.equal(paused.error, "room_paused");
  const idleTimeout = 2 * 60 * 60 * 1000;
  assert.ok(paused.expiresAt >= beforeLeaving + idleTimeout && paused.expiresAt <= Date.now() + idleTimeout);
  assert.equal(await rejectedConnection(server.url, code, "Luis", { "X-Cuvo-Player-Token": guestToken }), 423);
  assert.equal(await rejectedConnection(server.url, code, "Ana", {
    "X-Cuvo-Player-Token": guestToken, "X-Cuvo-Host-Token": hostToken,
  }), 423);
  const memberLookup = await fetch(room, { headers: { "X-Cuvo-Player-Token": anaToken } });
  assert.equal(memberLookup.status, 200);
  assert.deepEqual(await memberLookup.json(), { version: 1, code, paused: true, expiresAt: paused.expiresAt });
  const recovered = connect(server.url, code, "Ana", hostToken, anaToken);
  clients.push(recovered);
  await waitFor(() => names(recovered)?.length === 1, "former member could not reopen room");
  const state = recovered.messages.at(-1);
  assert.equal(state.participants[0].role, "guest");
  assert.equal(state.hostReconnecting, true);
  assert.equal(state.round.id, round.id);
  assert.equal(state.round.players.find(p => p.id === luisId).milliseconds, 12500);
  const reconnectedHost = connect(server.url, code, "Luis", undefined, luisToken);
  clients.push(reconnectedHost);
  await waitFor(() => names(reconnectedHost)?.length === 2, "current host could not return");
  assert.equal(reconnectedHost.messages.at(-1).participants.find(p => p.id === luisId).role, "host");
  assert.deepEqual(await (await fetch(room)).json(), { version: 1, code });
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
  assert.equal(host.messages.at(-1).category, undefined);
  assert.equal(guest.messages.at(-1).category, undefined);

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
  assert.equal(host.messages.at(-1).category, "3x3");
  assert.equal(guest.messages.at(-1).category, "3x3");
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
    body: JSON.stringify({ roundId: round.id, attemptId: attemptFor(token), ...body }),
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
      body: JSON.stringify({ roundId, attemptId: attemptFor(token), ...(milliseconds === null ? { dnf: true } : { milliseconds }) }),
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
    body: JSON.stringify({ roundId, attemptId: attemptFor(token), milliseconds }),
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
  assert.deepEqual(history[`result:1:${hostId}`], { roundId: first.id, playerId: hostId, milliseconds: 10000, attemptId: attemptFor(hostPlayer) });
  assert.deepEqual(history[`result:2:${hostId}`], { roundId: second.id, playerId: hostId, milliseconds: 20000, attemptId: attemptFor(hostPlayer) });
  assert.equal(Object.keys(history).length, 5);
});

test("room standings and history include players outside the current round", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-room-standings-"));
  const server = await startServer(await freePort(), storage);
  const created = await fetch(`${server.url}/v1/rooms`, { method: "POST",
    headers: { "Content-Type": "application/json" }, body: JSON.stringify({ category: "4x4" }) });
  assert.equal(created.status, 201);
  const { code, hostToken } = await created.json();
  const hostPlayer = "a".repeat(64), guestPlayer = "b".repeat(64), newcomer = "c".repeat(64);
  const playerId = token => createHash("sha256").update(token).digest("hex");
  const guestId = playerId(guestPlayer);
  const host = connect(server.url, code, "Ana", hostToken, hostPlayer);
  const guest = connect(server.url, code, "Luis", undefined, guestPlayer);
  const sockets = [host, guest];
  t.after(async () => {
    sockets.forEach(client => client.socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const url = `${server.url}/v1/rooms/${code}`;
  const post = (path, token, body) => fetch(url + path, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify(body),
  });
  const start = async body => {
    const response = await post("/round", hostPlayer, { scramble: "Rw U", category: "4x4", ...body });
    assert.equal(response.status, 200);
    return (await response.json()).round;
  };
  const result = (id, token, milliseconds) =>
    post("/round/result", token, { roundId: id, attemptId: crypto.randomUUID(), milliseconds });
  const history = (token, id) => fetch(`${url}/history/${id}`, { headers: { "X-Cuvo-Player-Token": token } });
  const state = client => client.messages.at(-1);

  await waitFor(() => names(host)?.length === 2, "players did not enter");
  const first = await start({});
  assert.equal((await result(first.id, hostPlayer, 24000)).status, 200);
  assert.equal((await result(first.id, guestPlayer, 15000)).status, 200);
  guest.socket.close(1000, "leave");
  await waitFor(() => names(host)?.length === 1, "guest did not leave");

  const second = await start({ previousRoundId: first.id });
  assert.deepEqual(second.players.map(p => p.id), [playerId(hostPlayer)]);
  const [archived] = second.nonRoundPlayers;
  assert.deepEqual(
    [archived.id, archived.name, archived.solveCount, archived.averageMilliseconds, archived.points],
    [guestId, "Luis", 1, 15000, 1],
  );
  await waitFor(() => state(host)?.round?.id === second.id && !!state(host)?.presence[guestId], "missing disconnected classification");
  const back = connect(server.url, code, "Luis", undefined, guestPlayer);
  const spectator = connect(server.url, code, "Visitante", undefined, newcomer);
  sockets.push(back, spectator);
  await waitFor(() => names(back)?.length === 3, "guest did not return as spectator");
  assert.equal(state(back).round.id, second.id);
  assert.ok(!state(back).round.players.some(p => p.id === guestId));
  assert.ok(!state(back).presence[guestId]);
  assert.deepEqual(state(back).round.nonRoundPlayers, [archived]);
  assert.equal((await result(second.id, guestPlayer, 11000)).status, 403);
  const expected = { version: 1, results: [{ roundNumber: 1, milliseconds: 15000, category: "4x4" }], nextBefore: null };
  assert.deepEqual(await (await history(guestPlayer, guestId)).json(), expected);
  assert.deepEqual(await (await history(hostPlayer, guestId)).json(), expected);
  assert.equal((await history(hostPlayer, "f".repeat(64))).status, 404);
  assert.equal((await history("d".repeat(64), guestId)).status, 403);

  assert.equal((await result(second.id, hostPlayer, 22000)).status, 200);
  const third = await start({ previousRoundId: second.id });
  assert.equal(third.players.filter(p => p.id === guestId).length, 1);
  assert.deepEqual(third.nonRoundPlayers, []);
  assert.equal(third.players.find(p => p.id === guestId).solveCount, 1);
  assert.deepEqual(await (await history(guestPlayer, guestId)).json(), expected);
});

test("the host can remove, erase and readmit players without changing other standings", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-room-moderation-"));
  const server = await startServer(await freePort(), storage);
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const { code, hostToken } = await (await fetch(`${server.url}/v1/rooms`, { method: "POST" })).json();
  const tokens = { host: "a".repeat(64), first: "b".repeat(64), second: "c".repeat(64), pending: "d".repeat(64) };
  const id = key => createHash("sha256").update(tokens[key]).digest("hex");
  const enter = (key, name) => {
    const client = connect(server.url, code, name, key === "host" ? hostToken : undefined, tokens[key]);
    clients.push(client);
    return client;
  };
  const host = enter("host", "Ana");
  const first = enter("first", "Caleta");
  const second = enter("second", "Caleta");
  const pending = enter("pending", "Luis");
  const state = client => client.messages.filter(message => message.type === "room_state").at(-1);
  const root = `${server.url}/v1/rooms/${code}`;
  const post = (path, key, body) => fetch(root + path, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": tokens[key] },
    body: JSON.stringify(body),
  });
  const history = (key, owner = "host") =>
    fetch(`${root}/history/${id(key)}`, { headers: { "X-Cuvo-Player-Token": tokens[owner] } });
  const moderate = (action, target, key = "host", eraseStats) =>
    post("/moderation", key, { action, playerId: id(target), eraseStats });
  const start = async previousRoundId => {
    const response = await post("/round", "host", { scramble: "R U", category: "3x3", previousRoundId });
    assert.equal(response.status, 200);
    return (await response.json()).round;
  };
  const finish = (round, key, milliseconds) =>
    post("/round/result", key, { roundId: round.id, attemptId: attemptFor(tokens[key]), milliseconds });
  await waitFor(() => state(host)?.moderationPlayers?.length === 3, "host did not receive moderation options");
  await waitFor(() => names(first)?.length === 4, "guest did not receive room state");
  assert.equal(state(first).moderationPlayers, undefined);
  assert.equal((await moderate("remove", "pending", "first")).status, 403);
  assert.equal((await moderate("erase", "host")).status, 400);

  const round = await start();
  assert.equal((await finish(round, "host", 1500)).status, 200);
  assert.equal((await finish(round, "first", 370)).status, 200);
  assert.equal((await finish(round, "second", 470)).status, 200);
  const closed = new Promise(resolve => pending.socket.once("close", resolve));
  assert.equal((await moderate("remove", "pending", "host", false)).status, 200);
  assert.equal(await closed, 4003);
  await waitFor(() => state(host)?.moderationPlayers?.some(player => player.id === id("pending") &&
    player.removed && !player.connected && player.hasStats), "removed player did not leave the room");
  assert.ok(!state(host).round.players.some(player => player.id === id("pending")));
  assert.equal((await (await history("pending")).json()).results[0].dnfReason, "player_removed");
  assert.equal((await finish(round, "pending", 100)).status, 403);
  const denied = await fetch(root, { headers: { "X-Cuvo-Player-Token": tokens.pending } });
  assert.equal(denied.status, 403);
  assert.equal((await denied.json()).error, "player_removed");
  const upgrade = new Promise(resolve => {
    const socket = new WebSocket(`${root.replace("http:", "ws:")}/connect?name=Luis`, {
      headers: { "X-Cuvo-Player-Token": tokens.pending },
    });
    socket.on("unexpected-response", (_, response) => { response.resume(); resolve(response.statusCode); });
    socket.on("error", () => {});
  });
  assert.equal(await upgrade, 403);
  assert.equal(state(host).round.players.find(player => player.id === id("first")).points, 1);

  second.socket.close(1000, "leave");
  await waitFor(() => state(host)?.moderationPlayers?.some(player => player.id === id("second") &&
    !player.connected && player.hasStats), "disconnected player's history was missing");
  assert.equal((await moderate("erase", "second")).status, 200);
  await waitFor(() => !state(host)?.round?.nonRoundPlayers.some(player => player.id === id("second")) &&
    !state(host)?.round?.players.some(player => player.id === id("second")), "erased player stayed in the standings");
  assert.equal((await history("second")).status, 404);
  assert.equal((await (await history("first")).json()).results[0].milliseconds, 370);
  assert.equal((await moderate("readmit", "pending")).status, 200);
  enter("pending", "Luis");
  await waitFor(() => names(host)?.includes("Luis"), "readmitted player could not return");

  const next = await start(round.id);
  assert.ok(next.players.some(player => player.id === id("pending")));
  assert.equal((await finish(round, "second", 470)).status, 409);
  assert.equal((await finish(next, "pending", 900)).status, 200);
  assert.equal((await moderate("erase", "pending")).status, 200);
  await waitFor(() => state(host)?.round?.players.some(player => player.id === id("pending") &&
    player.resultRemoved && player.status === "finished" && player.solveCount === 0), "finished player kept erased results");
  assert.equal((await finish(next, "pending", 900)).status, 409);
  assert.deepEqual((await (await history("pending", "pending")).json()).results, []);
  assert.equal((await moderate("remove", "first", "host", true)).status, 200);
  assert.equal((await history("first")).status, 404);
  assert.equal((await finish(next, "host", 1200)).status, 200);
  const after = await start(next.id);
  assert.equal((await finish(after, "pending", 1250)).status, 200);
  assert.deepEqual((await (await history("pending")).json()).results, [{ roundNumber: 3, milliseconds: 1250 }]);
});

test("one attempt per identity and round survives reconnect and lost acknowledgements", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-attempt-"));
  const server = await startServer(await freePort(), storage);
  const { code, hostToken } = await createRoom(server.url);
  const hostPlayer = "a".repeat(64);
  const playerToken = "b".repeat(64);
  const host = connect(server.url, code, "Ana", hostToken, hostPlayer);
  const guest = connect(server.url, code, "Luis", undefined, playerToken);
  const clients = [host, guest];
  t.after(async () => {
    clients.forEach(client => client.socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  await waitFor(() => names(host)?.length === 2, "guest did not join");
  const post = (path, token, body) => fetch(`${server.url}/v1/rooms/${code}/round${path}`, {
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
    body: JSON.stringify(body),
  });
  const start = body => post("", hostPlayer, { scramble: "R U", ...body });
  const first = (await (await start({ inspection: true })).json()).round;
  const action = (path, body) => post(path, playerToken, { roundId: first.id, ...body });
  assert.equal((await action("/status", { attemptId: "bad-id" })).status, 400);
  assert.equal((await action("/status", {})).status, 409);

  const choices = [crypto.randomUUID(), crypto.randomUUID()];
  const responses = await Promise.all(choices.map(attemptId => action("/status", { attemptId, status: "inspecting" })));
  assert.deepEqual(responses.map(response => response.status).sort(), [200, 409]);
  const winning = responses.findIndex(response => response.ok);
  const active = choices[winning];
  const rejected = choices[1 - winning];
  assert.equal((await responses[1 - winning].json()).error, "attempt_conflict");
  // The app may lose the successful reply and send the same start again.
  assert.equal((await action("/status", { attemptId: active, status: "inspecting" })).status, 200);
  assert.equal((await action("/status", { attemptId: active, status: "solving" })).status, 200);
  guest.socket.terminate();
  const back = connect(server.url, code, "Luis", undefined, playerToken);
  clients.push(back);
  const own = round => round.players.find(player => player.name === "Luis");
  await waitFor(() => back.messages.at(-1)?.round?.id === first.id, "same membership did not reconnect");
  assert.equal(own(back.messages.at(-1).round).status, "solving");
  assert.ok(!JSON.stringify(back.messages).includes(active));
  const lateInspection = await action("/status", { attemptId: active, status: "inspecting" });
  assert.equal(own((await lateInspection.json()).round).status, "solving");
  assert.equal((await action("/status", { attemptId: rejected, status: "solving" })).status, 409);
  assert.equal((await action("/result", { attemptId: rejected, milliseconds: 910 })).status, 409);
  assert.equal((await action("/result", { dnf: true, dnfReason: "interrupted" })).status, 409);

  const recovery = { attemptId: active, dnf: true, dnfReason: "interrupted" };
  for (const response of await Promise.all([action("/result", recovery), action("/result", recovery)])) {
    assert.equal(response.status, 200);
    const saved = own((await response.json()).round);
    assert.equal(saved.solveCount, 1);
    assert.deepEqual(saved.recentResults, [{ roundNumber: 1, milliseconds: null, dnfReason: "interrupted" }]);
  }
  assert.equal((await action("/result", { attemptId: rejected, milliseconds: 900 })).status, 409);
  const done = await post("/result", hostPlayer, { roundId: first.id, attemptId: crypto.randomUUID(), milliseconds: 1200 });
  assert.equal(done.status, 200); // A legitimate result may arrive ahead of its status request.
  const second = (await (await start({ previousRoundId: first.id, inspection: false })).json()).round;
  assert.equal((await action("/result", recovery)).status, 200);
  assert.equal((await action("/result", { ...recovery, attemptId: rejected })).status, 409);
  const secondResult = await post("/result", playerToken, { roundId: second.id, attemptId: crypto.randomUUID(), milliseconds: 1350 });
  assert.equal(secondResult.status, 200);
  assert.equal(own((await secondResult.json()).round).solveCount, 2);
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
    method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token }, body: JSON.stringify({ roundId, attemptId: attemptFor(token), ...extra }),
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
    { roundNumber: 2, milliseconds: null, dnfReason: "host_closed" }, { roundNumber: 1, milliseconds: 10000 },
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
    { roundNumber: 2, milliseconds: null, dnfReason: "host_closed" }, { roundNumber: 1, milliseconds: 10000 },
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
  assert.deepEqual(hostAfterSkipping.recentResults, [7, 6, 5, 4, 3].map(roundNumber => ({ roundNumber, milliseconds: null, dnfReason: "host_closed" })));
  const recent = current.players.find(player => player.name === "Mia");
  assert.equal(recent.solveCount, 7);
  assert.equal(recent.averageMilliseconds, 10000);
  assert.deepEqual(recent.recentResults, [7, 6, 5, 4, 3].map(roundNumber => ({ roundNumber, milliseconds: null, dnfReason: "host_closed" })));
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
    body: JSON.stringify({ roundId: id, attemptId: attemptFor(token), ...data }),
  });
  assert.equal((await start({ scramble: "R U", category: "unknown" })).status, 400);
  assert.equal((await start({ scramble: "R U", inspection: "true" })).status, 400);
  assert.equal((await start({ scramble: "R U", category: "3x3" })).status, 409);
  const first = (await (await start({ scramble: "Rw U" })).json()).round;
  assert.equal(first.category, "4x4");
  assert.equal(first.inspection, false);
  assert.equal((await action(first.id, hostPlayer, "result", { milliseconds: 10000, inspectionPlusTwo: true })).status, 409);
  assert.equal((await action(first.id, hostPlayer, "result", { dnf: true, dnfReason: "inspection_timeout" })).status, 409);
  assert.equal((await action(first.id, hostPlayer, "result", { dnf: true, dnfReason: "host_closed" })).status, 400);
  assert.equal((await action(first.id, hostPlayer, "result", { milliseconds: 10000, dnfReason: "interrupted" })).status, 400);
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
  assert.equal((await action(second.id, hostPlayer, "result", { dnf: true, inspectionPlusTwo: true })).status, 400);
  assert.equal((await action(second.id, hostPlayer, "result", { milliseconds: 2009, inspectionPlusTwo: true })).status, 400);
  assert.equal((await action(second.id, hostPlayer, "result", { milliseconds: 30000, inspectionPlusTwo: "+2" })).status, 400);
  const penalized = { milliseconds: 30000, inspectionPlusTwo: true };
  const confirmed = await action(second.id, hostPlayer, "result", penalized);
  assert.equal(confirmed.status, 200);
  const posted = (await confirmed.json()).round.players.find(player => player.name === "Ana");
  assert.equal(posted.inspectionPlusTwo, true);
  assert.deepEqual(posted.recentResults[0], { roundNumber: 2, category: "4x4", ...penalized });
  await waitFor(() => guest.messages.at(-1)?.round?.players.find(player => player.name === "Ana")?.inspectionPlusTwo,
    "other players did not receive the penalty");
  assert.equal((await action(second.id, hostPlayer, "result", penalized)).status, 200);
  assert.equal((await action(second.id, guestToken, "result", { milliseconds: 25000 })).status, 200);
  const third = (await (await start({ scramble: "Rw R'", previousRoundId: second.id, category: "4x4", inspection: false })).json()).round;
  const ana = third.players.find(player => player.name === "Ana");
  assert.deepEqual([ana.solveCount, ana.averageMilliseconds, ana.points], [2, 20000, 1]);
  assert.equal(ana.inspectionPlusTwo, undefined);
  assert.deepEqual(ana.recentResults[0], { roundNumber: 2, category: "4x4", ...penalized });
  assert.equal((await action(second.id, hostPlayer, "result", penalized)).status, 200);
  assert.equal((await action(second.id, hostPlayer, "result", { milliseconds: 30000 })).status, 409);
  assert.equal(third.players.find(player => player.name === "Luis").points, 1);
  const hostId = createHash("sha256").update(hostPlayer).digest("hex");
  const history = await fetch(`${server.url}/v1/rooms/${code}/history/${hostId}`, { headers: { "X-Cuvo-Player-Token": hostPlayer } });
  assert.deepEqual((await history.json()).results, [
    { roundNumber: 2, category: "4x4", ...penalized },
    { roundNumber: 1, milliseconds: 10000, category: "4x4" },
  ]);
  await waitFor(() => guest.messages.at(-1)?.round?.id === third.id, "rules were not broadcast");
  assert.equal((await start({ scramble: "(1,-2) /", previousRoundId: third.id, category: "Square 1", force: true })).status, 409);
  assert.equal((await action(third.id, hostPlayer, "result", { dnf: true, dnfReason: "interrupted" })).status, 200);
  const fourth = (await (await start({ scramble: "Rw U", previousRoundId: third.id, inspection: true, force: true })).json()).round;
  assert.equal(fourth.category, "4x4");
  assert.equal(fourth.inspection, true);
  const reasons = Object.fromEntries(fourth.players.map(player => [player.name, player.recentResults[0].dnfReason]));
  assert.deepEqual(reasons, { Ana: "interrupted", Luis: "host_closed" });
  assert.equal((await action(fourth.id, hostPlayer, "status", { status: "inspecting" })).status, 200);
  assert.equal((await action(fourth.id, hostPlayer, "result", { dnf: true, dnfReason: "inspection_timeout" })).status, 200);
  assert.equal((await action(fourth.id, hostPlayer, "result", { dnf: true, dnfReason: "interrupted" })).status, 200);
  const dnfHistory = await fetch(`${server.url}/v1/rooms/${code}/history/${hostId}`, { headers: { "X-Cuvo-Player-Token": hostPlayer } });
  assert.deepEqual((await dnfHistory.json()).results.slice(0, 2), [
    { roundNumber: 4, milliseconds: null, category: "4x4", dnfReason: "inspection_timeout" },
    { roundNumber: 3, milliseconds: null, category: "4x4", dnfReason: "interrupted" },
  ]);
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
  assert.equal((await post("round/result", hostPlayer, { roundId: round.id, attemptId: attemptFor(hostPlayer), milliseconds: 1000 })).status, 200);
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
  assert.equal((await post("/status", guestToken, { roundId: round.id, attemptId: attemptFor(guestToken) })).status, 200);
  guest.close(1000, "leave");
  await waitFor(() => host.messages.at(-1)?.presence[id] === "left", "voluntary departure missing");
  assert.equal(host.messages.at(-1).round.players.find(player => player.id === id).status, "solving");
  const back = connect(server.url, code, "Luis", undefined, guestToken);
  clients.push(back.socket);
  await waitFor(() => names(host)?.length === 2 && !host.messages.at(-1)?.presence[id], "rejoin did not clear presence");
  assert.equal((await post("/result", guestToken, { roundId: round.id, attemptId: attemptFor(guestToken), milliseconds: 1750 })).status, 200);
  back.socket.close(1000, "leave");
  await waitFor(() => host.messages.at(-1)?.presence[id] === "left", "departure after result missing");
  const saved = host.messages.at(-1).round.players.find(player => player.id === id);
  assert.deepEqual([saved.status, saved.milliseconds, saved.solveCount], ["finished", 1750, 1]);
});

test("online tournaments isolate codes, keep the roster, and store the results of each stage", { timeout: 30000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-tournament-"));
  const server = await startServer(await freePort(), storage, "wrangler.rooms-production.jsonc");
  const clients = [];
  t.after(async () => {
    for (const client of clients) client.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const post = (path, payload, token) => fetch(server.url + path, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { "X-Cuvo-Player-Token": token } : {}) },
    body: JSON.stringify(payload),
  });
  const create = await post("/v1/tournaments", { category: "3x3" });
  assert.equal(create.status, 201);
  const { code, hostToken } = await create.json();
  assert.match(code, /^T-[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$/);
  const room = await createRoom(server.url);
  assert.equal((await fetch(`${server.url}/v1/rooms/${code}`)).status, 400);
  assert.equal((await fetch(`${server.url}/v1/tournaments/${room.code}`)).status, 400);

  const base = `/v1/tournaments/${code}`;
  const tokens = ["1", "2", "3"].map(digit => digit.repeat(64));
  function joinPlayer(index) {
    const client = connect(server.url, code, ["Ana", "Luis", "Julia"][index], index === 0 ? hostToken : undefined, tokens[index], "tournaments");
    clients.push(client);
    return client;
  }
  const host = joinPlayer(0);
  const guest = joinPlayer(1);
  await waitFor(() => names(host)?.length === 2, "expected two entrants");
  const initial = { category: "3x3", scramble: "R2 U F2", cuts: [2], entrantCount: 3, inspection: false };
  assert.equal((await post(base + "/round", initial, tokens[0])).status, 409);
  const third = joinPlayer(2);
  await waitFor(() => names(host)?.length === 3, "expected three entrants");
  assert.equal((await post(base + "/round", { ...initial, cuts: [3, 2] }, tokens[0])).status, 409);
  assert.equal((await post(base + "/round", { ...initial, cuts: [1] }, tokens[0])).status, 409);
  assert.equal((await post(base + "/round", { ...initial, category: "2x2" }, tokens[0])).status, 409);
  assert.equal((await post(base + "/round", initial, tokens[1])).status, 403);

  async function roundFrom(response) {
    const responseBody = await response.json();
    assert.equal(response.status, 200, JSON.stringify(responseBody));
    return responseBody.round;
  }
  let round = await roundFrom(await post(base + "/round", initial, tokens[0]));
  assert.equal(round.inspection, true);
  assert.equal(round.tournament.attemptCount, 5);
  assert.equal(round.tournament.stage, 1);
  await waitFor(() => third.messages.at(-1)?.round?.id === round.id, "expected the shared scramble");
  assert.equal(third.messages.at(-1).round.scramble, initial.scramble);
  assert.equal(Object.hasOwn(host.messages.at(-1), "moderationPlayers"), false);
  assert.equal((await post(base + "/moderation", {}, tokens[0])).status, 404);
  const late = await fetch(server.url + base, { headers: { "X-Cuvo-Player-Token": "4".repeat(64) } });
  assert.equal(late.status, 409);
  assert.equal((await late.json()).error, "tournament_started");

  async function submit(player, milliseconds) {
    return roundFrom(await post(base + "/round/result", {
      roundId: round.id, attemptId: attemptFor(tokens[player]), dnf: milliseconds === null, milliseconds,
    }, tokens[player]));
  }
  async function revise(player, baseMilliseconds, penalty, revision, originalInspectionPlusTwo = false, roundId = round.id) {
    const extra = originalInspectionPlusTwo || penalty === "plus_two";
    return post(base + "/round/result", {
      roundId, attemptId: attemptFor(tokens[player]), dnf: penalty === "dnf",
      milliseconds: penalty === "dnf" ? null : baseMilliseconds + (extra ? 2000 : 0),
      ...(penalty !== "dnf" && extra ? { inspectionPlusTwo: true } : {}),
      tournamentResult: { baseMilliseconds, originalInspectionPlusTwo, penalty, revision },
    }, tokens[player]);
  }

  async function next(force = false) {
    return roundFrom(await post(base + "/round", {
      category: "3x3", scramble: "U R2 U'", previousRoundId: round.id, force,
    }, tokens[0]));
  }

  // Ana and Luis tie on average and best. Luis's second best qualifies him first.
  const marks = [[8000, 10000, 10000, 10000, 11000], [8000, 9000, 10000, 11000, 12000]];
  for (let index = 0; index < 5; index++) {
    await submit(0, marks[0][index]);
    const current = await submit(1, marks[1][index]);
    if (index < 4) {
      assert.ok(current.tournament.standings.every(player => player.position === 0 && player.averageMilliseconds === null));
    } else {
      const findAna = candidate => candidate.players.find(player => player.name === "Ana");
      const standing = (candidate, name) => candidate.tournament.standings.find(entry => entry.name === name);
      const corrected = await roundFrom(await revise(0, marks[0][index], "plus_two", 1));
      assert.equal(findAna(corrected).milliseconds, 13000);
      assert.equal(findAna(corrected).solveCount, 5);
      assert.equal(findAna(corrected).tournamentResult.revision, 1);
      assert.ok(corrected.tournamentRevision > current.tournamentRevision);
      assert.equal(standing(corrected, "Ana").results.at(-1).inspectionPlusTwo, true);

      const invalid = await roundFrom(await revise(0, marks[0][index], "dnf", 2));
      assert.equal(findAna(invalid).milliseconds, null);
      assert.equal(findAna(invalid).solveCount, 5);
      assert.equal(standing(invalid, "Ana").averageMilliseconds, 10000);
      const delayed = await roundFrom(await revise(0, marks[0][index], "plus_two", 1));
      assert.equal(findAna(delayed).milliseconds, null);
      assert.equal(findAna(delayed).tournamentResult.revision, 2);
      assert.equal((await revise(0, 1234, "ok", 3)).status, 409);
      const restored = await roundFrom(await revise(0, marks[0][index], "ok", 3));
      assert.equal(findAna(restored).milliseconds, 11000);
      assert.equal(findAna(restored).solveCount, 5);
      assert.equal(standing(restored, "Ana").averageMilliseconds, 10000);
    }
    if (index === 0) {
      const unconfirmed = await post(base + "/round", { ...initial, previousRoundId: round.id }, tokens[0]);
      assert.equal(unconfirmed.status, 409);
      assert.equal((await unconfirmed.json()).error, "round_incomplete");
      third.socket.close();
    }
    if (index === 3) {
      const observer = joinPlayer(2);
      await waitFor(() => observer.messages.at(-1)?.round?.id === round.id, "expected Julia back for the fourth attempt");
      const provisional = await submit(2, null);
      assert.deepEqual(provisional.tournament.standings.map(player => [player.name, player.position, player.averageMilliseconds]), [
        ["Luis", 1, 10000], ["Ana", 2, 10000], ["Julia", 3, null],
      ]);
      const corrected = await roundFrom(await revise(1, marks[1][index], "plus_two", 1));
      assert.deepEqual(corrected.tournament.standings.map(player => [player.name, player.averageMilliseconds]), [
        ["Ana", 10000], ["Luis", 10670], ["Julia", null],
      ]);
      await waitFor(() => observer.messages.at(-1)?.round?.resultRevision === corrected.resultRevision, "expected the updated cutoff to broadcast");
      assert.deepEqual(observer.messages.at(-1).round.tournament.standings, corrected.tournament.standings);

      const invalid = await roundFrom(await revise(1, marks[1][index], "dnf", 2));
      assert.deepEqual(invalid.tournament.standings.map(player => [player.name, player.position, player.averageMilliseconds]), [
        ["Ana", 1, 10000], ["Luis", 2, null], ["Julia", 3, null],
      ]);
      assert.equal(invalid.tournament.standings[1].results.length, 4);
      const restored = await roundFrom(await revise(1, marks[1][index], "ok", 3));
      assert.deepEqual(restored.tournament.standings, provisional.tournament.standings);
      observer.socket.close();
    }
    const prior = round.id;
    round = await next(true);
    assert.equal(round.players.length, index < 4 ? 3 : 2);
    if (index === 3) {
      assert.deepEqual(round.tournament.standings.map(player => player.position), [1, 2, 3]);
      assert.deepEqual(round.tournament.standings.map(player => [player.name, player.averageMilliseconds]), [
        ["Luis", 10000], ["Ana", 10000], ["Julia", null],
      ]);
      assert.ok(round.tournament.standings.every(player => player.results.length === 4));
    }
    if (index === 4) {
      assert.equal((await revise(0, marks[0][index], "dnf", 4, false, prior)).status, 409);
      assert.equal((await revise(0, marks[0][index], "ok", 3, false, prior)).status, 200);
    }
  }
  const semi = round.tournament.completed[0].standings;
  assert.deepEqual(semi.map(player => player.name), ["Luis", "Ana", "Julia"]);
  assert.deepEqual(semi.map(player => player.averageMilliseconds), [10000, 10000, null]);
  assert.deepEqual(semi[2].results.map(result => result.milliseconds), Array(5).fill(null));
  assert.equal(round.tournament.stage, 2);
  assert.equal(round.tournament.attempt, 1);
  assert.ok(round.tournament.standings.every(player => player.results.length === 0));
  const spectator = joinPlayer(2);
  await waitFor(() => spectator.messages.at(-1)?.round?.id === round.id, "eliminated entrant should reconnect");
  const rejected = await post(base + "/round/result", {
    roundId: round.id, attemptId: attemptFor(tokens[2]), milliseconds: 7000,
  }, tokens[2]);
  assert.equal(rejected.status, 403);

  // Both finalists DNF all five times. The stored draw must be identical on retries and reconnects.
  for (let index = 0; index < 5; index++) {
    await submit(0, null);
    await submit(1, null);
    round = await next();
  }
  assert.equal(round.tournament.finished, true);
  assert.equal(round.tournament.completed.length, 2);
  const final = round.tournament.completed[1].standings;
  assert.deepEqual(final.map(player => player.position), [1, 2]);
  assert.deepEqual(final.map(player => player.name).sort(), ["Ana", "Luis"]);
  assert.ok(final.every(player => player.averageMilliseconds === null));
  assert.deepEqual((await next()).tournament.completed[1].standings, final);
  guest.socket.close();
  const returned = joinPlayer(1);
  await waitFor(() => returned.messages.at(-1)?.round?.tournament?.finished, "final should survive reconnect");
  assert.deepEqual(returned.messages.at(-1).round.tournament.completed[1].standings, final);

  const bigCube = await post("/v1/tournaments", { category: "6x6" });
  assert.equal(bigCube.status, 201);
  const big = await bigCube.json();
  const bigHost = connect(server.url, big.code, "Ana", big.hostToken, tokens[0], "tournaments");
  clients.push(bigHost, connect(server.url, big.code, "Luis", undefined, tokens[1], "tournaments"),
    connect(server.url, big.code, "Julia", undefined, tokens[2], "tournaments"));
  await waitFor(() => names(bigHost)?.length === 3, "expected entrants for 6x6");
  const bigRound = await roundFrom(await post(`/v1/tournaments/${big.code}/round`, {
    category: "6x6", scramble: "Rw U Rw'", entrantCount: 3, cuts: [2],
  }, tokens[0]));
  assert.equal(bigRound.tournament.attemptCount, 3);
  const bigResult = `/v1/tournaments/${big.code}/round/result`;
  const baseMark = { roundId: bigRound.id, milliseconds: 12000, inspectionPlusTwo: true };
  const initialBig = await roundFrom(await post(bigResult, { ...baseMark, attemptId: attemptFor(tokens[0]) }, tokens[0]));
  assert.equal(initialBig.players.find(player => player.name === "Ana").tournamentResult.originalInspectionPlusTwo, true);
  await roundFrom(await post(bigResult, { roundId: bigRound.id, dnf: true,
    tournamentResult: { baseMilliseconds: 10000, originalInspectionPlusTwo: true, penalty: "dnf", revision: 1 },
  }, tokens[0]));
  const cleanBig = await roundFrom(await post(bigResult, { ...baseMark,
    tournamentResult: { baseMilliseconds: 10000, originalInspectionPlusTwo: true, penalty: "ok", revision: 2 },
  }, tokens[0]));
  const restoredBig = cleanBig.players.find(player => player.name === "Ana");
  assert.equal(restoredBig.milliseconds, 12000);
  assert.equal(restoredBig.inspectionPlusTwo, true);
  assert.equal(restoredBig.solveCount, 1);
  let currentBig = cleanBig;
  for (let index = 0; index < 3; index++) {
    const result = (player, milliseconds) => post(bigResult, {
      roundId: currentBig.id, attemptId: attemptFor(tokens[player]), milliseconds,
    }, tokens[player]).then(roundFrom);
    if (index > 0) await result(0, 10000);
    const beforeLastPlayer = await result(1, 9990);
    assert.ok(beforeLastPlayer.tournament.standings.every(player => player.position === 0 && player.averageMilliseconds === null));
    currentBig = await result(2, 13000);
    if (index < 2) {
      assert.ok(currentBig.tournament.standings.every(player => player.position === 0));
      currentBig = await roundFrom(await post(`/v1/tournaments/${big.code}/round`, {
        category: "6x6", scramble: "Rw U Rw'", previousRoundId: currentBig.id,
      }, tokens[0]));
    }
  }
  assert.deepEqual(currentBig.tournament.standings.map(player => [player.name, player.position, player.averageMilliseconds]), [
    ["Luis", 1, 9990], ["Ana", 2, 10670], ["Julia", 3, 13000],
  ]);
});

test("friends can correct a solve and reassign the round point without changing earlier points", { timeout: 25_000 }, async (t) => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-correct-room-result-"));
  const server = await startServer(await freePort(), storage, "wrangler.rooms-production.jsonc");
  const { code, hostToken } = await createRoom(server.url);
  const ana = "1".repeat(64);
  const luis = "2".repeat(64);
  const host = connect(server.url, code, "Ana", hostToken, ana);
  const guest = connect(server.url, code, "Luis", undefined, luis);
  t.after(async () => {
    host.socket.close();
    guest.socket.close();
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  await waitFor(() => names(host)?.length === 2, "expected both players");
  async function post(path, token, body) {
    return fetch(`${server.url}/v1/rooms/${code}/round${path}`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token },
      body: JSON.stringify(body),
    });
  }
  async function from(response) {
    const payload = await response.json();
    assert.equal(response.status, 200, JSON.stringify(payload));
    return payload.round;
  }
  const players = round => round.players.toSorted((a, b) => a.name.localeCompare(b.name)).map(player =>
    [player.name, player.points, player.lastWinRound, player.solveCount, player.averageMilliseconds]);
  const first = await from(await post("", ana, { scramble: "R U", inspection: false }));
  await from(await post("/result", ana, { roundId: first.id, attemptId: attemptFor(ana), milliseconds: 12000 }));
  await from(await post("/result", luis, { roundId: first.id, attemptId: attemptFor(luis), milliseconds: 14000 }));
  const second = await from(await post("", ana, { scramble: "U F2", previousRoundId: first.id }));
  await from(await post("/result", ana, { roundId: second.id, attemptId: attemptFor(ana), milliseconds: 10000 }));
  const scored = await from(await post("/result", luis, { roundId: second.id, attemptId: attemptFor(luis), milliseconds: 11000 }));
  assert.deepEqual(players(scored), [["Ana", 2, 2, 2, 11000], ["Luis", 0, null, 2, 12500]]);

  function correct(penalty, revision, roundId = second.id) {
    return post("/result", ana, { roundId, dnf: penalty === "dnf",
      milliseconds: penalty === "dnf" ? null : penalty === "plus_two" ? 12000 : 10000,
      ...(penalty === "plus_two" ? { inspectionPlusTwo: true } : {}),
      editableResult: { baseMilliseconds: 10000, originalInspectionPlusTwo: false, penalty, revision } });
  }
  const plusTwo = await from(await correct("plus_two", 1));
  assert.ok(plusTwo.resultRevision > scored.resultRevision);
  assert.deepEqual(players(plusTwo), [["Ana", 1, 1, 2, 12000], ["Luis", 1, 2, 2, 12500]]);
  await waitFor(() => guest.messages.at(-1)?.round?.resultRevision === plusTwo.resultRevision,
    "the other player did not receive the corrected point");
  const dnf = await from(await correct("dnf", 2));
  assert.deepEqual(players(dnf), [["Ana", 1, 1, 2, 12000], ["Luis", 1, 2, 2, 12500]]);
  assert.equal(dnf.players.find(player => player.name === "Ana").lastIsDnf, true);
  assert.equal((await from(await correct("plus_two", 1))).players.find(player => player.name === "Ana").lastIsDnf, true);
  const restored = await from(await correct("ok", 3));
  assert.deepEqual(players(restored), players(scored));
  assert.deepEqual(players(await from(await correct("ok", 3))), players(scored));
  const advance = await from(await post("", ana, { scramble: "R2 D", previousRoundId: second.id }));
  assert.equal(advance.number, 3);
  assert.equal((await correct("dnf", 4)).status, 409);
});

test("tournaments keep authority, attempts, cutoffs and history through a four-stage rematch", { timeout: 60_000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-tournament-lifecycle-"));
  const server = await startServer(await freePort(), storage, "wrangler.rooms-production.jsonc");
  const sockets = [];
  t.after(async () => {
    sockets.forEach(socket => socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const token = index => String(index + 1).padStart(64, "0");
  async function post(path, player, payload, status = 200) {
    const response = await fetch(server.url + path, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...(player === null ? {} : { "X-Cuvo-Player-Token": token(player) }) },
      body: JSON.stringify(payload),
    });
    const data = await response.json();
    assert.equal(response.status, status, JSON.stringify(data));
    return data;
  }
  const { code, hostToken } = await post("/v1/tournaments", null, { category: "3x3" }, 201);
  const base = "/v1/tournaments/" + code;
  const clients = [];
  async function open(index) {
    const client = connect(server.url, code, "Jugador " + index, index === 0 ? hostToken : undefined, token(index), "tournaments");
    sockets.push(client.socket);
    await waitFor(() => client.messages.some(message => message.type === "room_state"), "expected room state when joining");
    clients[index] = client;
    return client.messages.at(-1);
  }
  const state = index => clients[index].messages.at(-1);
  const name = index => "Jugador " + index;
  const participant = (state, index) => state.participants.find(player => player.name === name(index));
  const host = state => state.participants.find(player => player.role === "host")?.name;
  const ids = [];
  for (let index = 0; index < 6; index++) ids[index] = participant(await open(index), index).id;
  assert.equal((await post("/v1/rooms/" + code + "/rematch", 0, {}, 404)).error, "not_found");
  await post(base + "/host", 0, { playerId: ids[1] });
  await waitFor(() => host(state(2)) === name(1), "manual host transfer must reach the lobby");
  assert.equal((await post(base + "/host", 0, { playerId: ids[2] }, 403)).error, "not_host");
  clients[1].socket.close(1000, "leave");
  await waitFor(() => names(clients[2])?.length === 5 && host(state(2)) && host(state(2)) !== name(1),
    "voluntary host departure must appoint a connected entrant without waiting for reconnect");
  const elected = Number(host(state(2)).split(" ").at(-1));
  if (elected !== 0) await post(base + "/host", elected, { playerId: ids[0] });
  const initial = { category: "3x3", scramble: "R U D2", cuts: [4, 3, 2], entrantCount: 5 };
  let { round } = await post(base + "/round", 0, initial);
  assert.equal(round.players.length, 5);
  const firstRoundId = round.id;
  assert.equal((await post(base + "/rematch", 0, { roundId: round.id }, 409)).error, "tournament_not_finished");
  const late = await fetch(server.url + base, { headers: { "X-Cuvo-Player-Token": token(1) } });
  assert.equal(late.status, 409);
  assert.equal((await late.json()).error, "tournament_started");
  const rejectedSocket = new WebSocket(server.url.replace("http:", "ws:") + base + "/connect?name=Tarde",
    { headers: { "X-Cuvo-Player-Token": token(9) } });
  sockets.push(rejectedSocket);
  const rejectedStatus = await new Promise((resolve, reject) => {
    rejectedSocket.once("open", () => reject(new Error("late entrant was accepted")));
    rejectedSocket.once("error", reject);
    rejectedSocket.once("unexpected-response", (_, response) => {
      response.resume();
      resolve(response.statusCode);
    });
  });
  assert.equal(rejectedStatus, 409);

  const result = (index, milliseconds, roundId = round.id) => ({
    roundId, attemptId: attemptFor(token(index)), milliseconds,
  });
  const advance = () => ({ scramble: "F2 R U", previousRoundId: round.id, force: true });
  async function history(viewer, target) {
    const response = await fetch(server.url + base + "/history/" + ids[target],
      { headers: { "X-Cuvo-Player-Token": token(viewer) } });
    assert.equal(response.status, 200);
    return (await response.json()).results;
  }

  for (const [index, connection, status] of [[2, "leave", "inspecting"], [3, "lost", "solving"]]) {
    await post(base + "/round/status", index, { roundId: round.id, attemptId: attemptFor(token(index)), status });
    if (connection === "leave") clients[index].socket.close(1000, "leave");
    else clients[index].socket.terminate();
    await waitFor(() => state(0).presence[ids[index]] === (connection === "leave" ? "left" : "reconnecting"),
      "the host must see why a participant is absent");
    const rejoined = await open(index);
    assert.equal(rejoined.round.id, firstRoundId);
    assert.equal(rejoined.round.players.find(player => player.id === ids[index]).status, status);
    assert.equal(rejoined.presence[ids[index]], undefined);
    await post(base + "/round/result", index, result(index, 10_000 + index * 100));
    assert.equal((await history(index, index))[0].milliseconds, 10_000 + index * 100);
  }

  const survivors = [[2, 3, 4, 5], [2, 3, 4], [2, 3], [2, 3]];
  for (let stage = 1; stage <= 4; stage++) {
    assert.equal(round.tournament.stage, stage);
    assert.equal(round.tournament.attempt, 1);
    assert.ok(round.tournament.standings.every(player => player.results.length === 0));
    for (let attempt = 1; attempt <= 5; attempt++) {
      const roster = round.players.map(player => ids.indexOf(player.id));
      const serverRoundId = round.id;
      for (const index of roster) {
        if (stage === 1 && attempt === 1 && [2, 3].includes(index)) continue;
        if (stage === 1 && attempt === 2 && index === 5) continue;
        await post(base + "/round/result", index, result(index, index === 0 ? 19_000 : 10_000 + index * 100));
      }
      if (stage === 1 && attempt <= 2) {
        const sent = stage === 1 && attempt === 1
          ? { ...result(3, 12_300), inspectionPlusTwo: true,
              editableResult: { baseMilliseconds: 10_300, originalInspectionPlusTwo: false, penalty: "plus_two", revision: 1 } }
          : result(5, 10_500);
        const racedPlayer = attempt === 1 ? 3 : 5;
        const pending = fetch(server.url + base + "/round/result", {
          method: "POST", headers: { "Content-Type": "application/json", "X-Cuvo-Player-Token": token(racedPlayer) },
          body: JSON.stringify(sent),
        });
        const [response, advanced] = await Promise.all([pending, post(base + "/round", 0, advance())]);
        assert.ok([200, 409].includes(response.status));
        const persisted = (await history(0, racedPlayer)).find(mark => mark.roundNumber === round.number);
        assert.equal(persisted.milliseconds, response.ok ? sent.milliseconds : attempt === 1 ? 10_300 : null);
        if (attempt === 2 && !response.ok) assert.equal(persisted.dnfReason, "host_closed");
        round = advanced.round;
        assert.notEqual(round.id, serverRoundId);
      } else {
        ({ round } = await post(base + "/round", 0, advance()));
      }
    }
    const archived = round.tournament.completed[stage - 1];
    assert.equal(archived.stage, stage);
    assert.ok(archived.standings.every(player => player.results.length === 5));
    if (stage < 4) {
      assert.deepEqual(round.players.map(player => ids.indexOf(player.id)).sort(), survivors[stage - 1]);
      if (stage === 1) {
        assert.equal(host(state(2)), name(0));
        assert.ok(!round.players.some(player => player.id === ids[0]));
        assert.equal((await post(base + "/round/result", 0, result(0, 8000), 403)).error, "not_round_player");
      }
    }
  }
  assert.equal(round.tournament.finished, true);
  assert.equal(round.tournament.standings[0].id, ids[2]);
  assert.equal((await post(base + "/rematch", 2, { roundId: round.id }, 403)).error, "not_host");

  clients[4].socket.close(1000, "leave");
  await waitFor(() => !participant(state(0), 4), "expected a player to leave before replay");
  await post(base + "/rematch", 0, { roundId: round.id });
  await post(base + "/rematch", 0, { roundId: round.id });
  await waitFor(() => state(2).round === null && state(2).tournamentEdition === 1, "everyone should return to setup");
  assert.deepEqual(state(2).previousTournament.completed, round.tournament.completed);
  assert.equal((await post(base + "/round/result", 2, result(2, 10_200), 409)).error, "round_closed");
  const rejoined = await open(4);
  assert.deepEqual(rejoined.previousTournament.completed, round.tournament.completed);
  assert.equal(rejoined.round, null);
  const newcomer = await open(6);
  ids[6] = participant(newcomer, 6).id;
  assert.equal(newcomer.previousTournament, undefined);
  assert.equal(newcomer.round, null);
  clients[4].socket.close(1000, "leave");
  await waitFor(() => names(clients[0])?.length === 5, "expected a changed roster for the new tournament");
  assert.equal((await post(base + "/round", 0, initial, 409)).error, "tournament_restart_conflict");

  const { round: next } = await post(base + "/round", 0, { ...initial, cuts: [2], tournamentEdition: 1 });
  assert.equal(next.tournament.edition, 1);
  assert.deepEqual(next.tournament.completed, []);
  assert.equal(next.number, round.number + 1);
  assert.ok(next.players.every(player => player.solveCount === 0));
  assert.ok(next.players.some(player => player.id === ids[6]));
  assert.ok(!next.players.some(player => player.id === ids[4]));
  assert.deepEqual(await history(0, 2), []);
  assert.equal((await post(base + "/rematch", 0, { roundId: round.id }, 409)).error, "tournament_not_finished");
  assert.equal((await post(base + "/round/result", 2, result(2, 10_200, round.id), 409)).error, "round_closed");

  const large = await post("/v1/tournaments", null, { category: "3x3" }, 201);
  const many = Array.from({ length: 12 }, (_, index) => {
    const player = connect(server.url, large.code, "Cubo " + index, index === 0 ? large.hostToken : undefined, token(index), "tournaments");
    sockets.push(player.socket);
    return player;
  });
  await waitFor(() => names(many[0])?.length === 12, "expected all tournament entrants");
  const largeStart = "/v1/tournaments/" + large.code + "/round";
  const maximum = Array.from({ length: 9 }, (_, index) => 10 - index);
  assert.equal((await post(largeStart, 0, { ...initial, entrantCount: 12, cuts: [11, ...maximum] }, 409)).error,
    "invalid_tournament_format");
  const maxTournament = await post(largeStart, 0, { ...initial, entrantCount: 12, cuts: maximum });
  assert.equal(maxTournament.round.tournament.cuts.length + 1, 10);
});

test("tournaments give a lost host time to return and replace a stale host during the final", { timeout: 120_000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-tournament-lost-host-"));
  const server = await startServer(await freePort(), storage, "wrangler.rooms-production.jsonc");
  const sockets = [];
  t.after(async () => {
    sockets.forEach(socket => socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const tokens = ["1", "2", "3"].map(digit => digit.repeat(64));
  const players = ["Ana", "Luis", "Julia"];
  async function post(path, player, payload, status = 200) {
    const response = await fetch(server.url + path, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...(player === null ? {} : { "X-Cuvo-Player-Token": tokens[player] }) },
      body: JSON.stringify(payload),
    });
    const data = await response.json();
    assert.equal(response.status, status, JSON.stringify(data));
    return data;
  }
  const { code, hostToken } = await post("/v1/tournaments", null, { category: "6x6" }, 201);
  const base = "/v1/tournaments/" + code;
  const clients = players.map((name, index) => connect(server.url, code, name, index === 0 ? hostToken : undefined, tokens[index], "tournaments"));
  clients.forEach(client => sockets.push(client.socket));
  const state = index => clients[index].messages.at(-1);
  const getHost = () => state(1)?.participants?.find(player => player.role === "host")?.name;
  await waitFor(() => names(clients[1])?.length === 3, "expected three entrants");
  const open = { category: "6x6", scramble: "Rw U Rw'", entrantCount: 3, cuts: [2] };
  let { round } = await post(base + "/round", 0, open);
  const ana = round.players.find(player => player.name === "Ana");
  await post(base + "/round/result", 0, { roundId: round.id, attemptId: attemptFor(tokens[0]), milliseconds: 10_100 });
  clients[0].socket.terminate();
  await waitFor(() => state(1).hostReconnecting && !getHost(), "expected an abrupt host loss in the semifinal");
  assert.equal((await post(base + "/round", 1, { ...open, previousRoundId: round.id, force: true }, 403)).error, "invalid_host_token");
  clients[0] = connect(server.url, code, "Ana", hostToken, tokens[0], "tournaments");
  sockets.push(clients[0].socket);
  await waitFor(() => getHost() === "Ana" && !state(1).hostReconnecting, "host should retain the role within the grace period");
  assert.equal(state(1).round.players.find(player => player.id === ana.id).milliseconds, 10_100);
  for (let attempt = 0; attempt < 3; attempt++) {
    for (const index of [0, 1]) {
      if (attempt === 0 && index === 0) continue;
      await post(base + "/round/result", index, { roundId: round.id, attemptId: attemptFor(tokens[index]), milliseconds: 10_000 + index * 100 });
    }
    ({ round } = await post(base + "/round", 0, { ...open, previousRoundId: round.id, force: true }));
  }
  assert.equal(round.tournament.stage, 2);
  assert.equal(round.players.length, 2);

  // Keep a socket open without heartbeats, as with a stalled app. The duplicate must not lose the role on close.
  const stale = new WebSocket(server.url.replace("http:", "ws:") + base + "/connect?name=Ana&presence=1",
    { headers: { "X-Cuvo-Player-Token": tokens[0], "X-Cuvo-Host-Token": hostToken } });
  sockets.push(stale);
  let staleState;
  stale.on("message", data => { staleState = JSON.parse(data.toString()); });
  await waitFor(() => staleState?.round?.id === round.id, "expected the duplicate socket to see the same final");
  clients[0].socket.close(1000, "leave");
  assert.equal(state(1).participants.length, 3);
  assert.equal(getHost(), "Ana");
  await post(base + "/round/result", 1, { roundId: round.id, attemptId: attemptFor(tokens[1]), milliseconds: 9800 });
  const start = Date.now();
  while (!state(1).hostReconnecting && Date.now() - start < 58_000) await delay(100);
  assert.equal(state(1).hostReconnecting, true, "a silent host should expire and enter the reconnect grace period");
  assert.ok(Date.now() - start > 30_000, "the duplicate disconnect must not demote the still-connected host");
  assert.equal(state(1).participants.some(player => player.id === ana.id), false);
  assert.equal(state(1).presence[ana.id], "reconnecting");
  const expires = Date.now() + 34_000;
  while (!getHost() && Date.now() < expires) await delay(100);
  const elected = players.indexOf(getHost());
  assert.ok(elected === 1 || elected === 2, "only a distinct connected player can be elected");
  assert.equal(state(1).round.players.find(player => player.name === "Luis").milliseconds, 9800);
  assert.equal(state(1).round.id, round.id);

  clients[0] = connect(server.url, code, "Ana", hostToken, tokens[0], "tournaments");
  sockets.push(clients[0].socket);
  await waitFor(() => names(clients[1])?.length === 3, "expected the old host to reconnect");
  assert.equal(getHost(), players[elected]);
  assert.equal((await post(base + "/round", 0, { ...open, previousRoundId: round.id, force: true }, 403)).error, "invalid_host_token");
  ({ round } = await post(base + "/round", elected, { ...open, previousRoundId: round.id, force: true }));
  assert.equal(round.tournament.stage, 2);
  assert.equal(round.tournament.attempt, 2);
  assert.deepEqual(round.tournament.standings.find(player => player.name === "Ana").results, [{ milliseconds: null }]);
});

test("an empty tournament stays paused and a registered player can resume it as host", { timeout: 20_000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-tournament-paused-"));
  const server = await startServer(await freePort(), storage, "wrangler.rooms-production.jsonc");
  const tokens = ["1", "2", "3"].map(digit => digit.repeat(64));
  const playerNames = ["Ana", "Luis", "Julia"];
  const api = server.url + "/v1/tournaments";
  const headers = index => ({ "Content-Type": "application/json", "X-Cuvo-Player-Token": tokens[index] });
  const created = await fetch(api, { method: "POST", body: JSON.stringify({ category: "3x3" }) });
  assert.equal(created.status, 201);
  const { code, hostToken } = await created.json();
  const address = api + "/" + code;
  const clients = [];
  t.after(async () => {
    clients.forEach(client => client.socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  function open(index) {
    const client = connect(server.url, code, playerNames[index], index === 0 ? hostToken : undefined, tokens[index], "tournaments");
    clients.push(client);
    return client;
  }
  const host = open(0);
  const first = open(1);
  const second = open(2);
  await waitFor(() => names(host)?.length === 3, "expected entrants before pausing");
  const response = await fetch(address + "/round", {
    method: "POST", headers: headers(0),
    body: JSON.stringify({ category: "3x3", scramble: "F R2", cuts: [2], entrantCount: 3 }),
  });
  assert.equal(response.status, 200);
  const { round } = await response.json();
  const recorded = await fetch(address + "/round/result", {
    method: "POST", headers: headers(1),
    body: JSON.stringify({ roundId: round.id, attemptId: attemptFor(tokens[1]), milliseconds: 9800 }),
  });
  assert.equal(recorded.status, 200);
  first.socket.close(1000, "leave");
  second.socket.close(1000, "leave");
  await waitFor(() => names(host)?.length === 1, "expected only the host before leaving");
  host.socket.close(1000, "leave");
  await waitFor(async () => (await (await fetch(address, { headers: headers(1) })).json()).paused, "empty room should be paused");
  const paused = await (await fetch(address, { headers: headers(1) })).json();
  assert.ok(paused.expiresAt > Date.now() + 119 * 60 * 1000 && paused.expiresAt <= Date.now() + 2 * 60 * 60 * 1000);
  assert.equal((await fetch(address)).status, 409);

  const revived = open(1);
  await waitFor(() => revived.messages.at(-1)?.participants.some(player => player.name === "Luis" && player.role === "host"),
    "a returning entrant should take over from the voluntarily departed host");
  assert.equal(revived.messages.at(-1).round.id, round.id);
  assert.equal(revived.messages.at(-1).round.players.find(player => player.name === "Luis").milliseconds, 9800);
  const original = open(0);
  await waitFor(() => original.messages.at(-1)?.participants.some(player => player.name === "Ana" && player.role === "guest"),
    "the original host should rejoin as a participant");
});

test("the host can close rooms and tournaments, and only game activity renews their lifetime", { timeout: 35_000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-room-close-"));
  const fixture = join(storage, "worker.ts");
  const config = join(storage, "wrangler.json");
  const implementation = new URL("../src/index.ts", import.meta.url).pathname;
  await writeFile(fixture, `
    import routes, { Room as ProductionRoom } from ${JSON.stringify(implementation)};
    export class Room extends ProductionRoom {
      async fetch(request) {
        const url = new URL(request.url);
        if (url.pathname === "/__fixture") {
          if (request.method === "POST") {
            const { delay, key, extra } = await request.json();
            const time = Date.now() + delay;
            if (extra) {
              await this.ctx.storage.put(Object.fromEntries(Array.from({ length: extra }, (_, i) => ["fixture:" + i, true])));
            }
            await this.ctx.storage.put(key, time);
            await this.ctx.storage.setAlarm(time);
          }
          return Response.json(Object.fromEntries(await this.ctx.storage.list()));
        }
        return super.fetch(request);
      }
    }
    export default { fetch(request, env) {
      const code = new URL(request.url).pathname.match(/^\\/__fixture\\/(.+)$/)?.[1];
      if (code) return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch("https://room/__fixture", request);
      return routes.fetch(request, env);
    } };
  `);
  await writeFile(config, JSON.stringify({
    name: "cuvo-room-close-fixture", main: fixture, compatibility_date: "2026-12-04",
    durable_objects: { bindings: [{ name: "ROOMS", class_name: "Room" }] },
    migrations: [{ tag: "v1", new_sqlite_classes: ["Room"] }],
  }));
  const server = await startServer(await freePort(), storage, config);
  const clients = [];
  t.after(async () => {
    clients.forEach(client => client.socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const host = "1".repeat(64);
  const guest = "2".repeat(64);
  async function post(path, token = null, payload = {}) {
    return fetch(server.url + path, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...(token ? { "X-Cuvo-Player-Token": token } : {}) },
      body: JSON.stringify(payload),
    });
  }
  async function open(collection) {
    const response = await post("/v1/" + collection, null, { category: "3x3" });
    assert.equal(response.status, 201);
    const { code, hostToken } = await response.json();
    const first = connect(server.url, code, "Ana", hostToken, host, collection);
    const second = connect(server.url, code, "Luis", undefined, guest, collection);
    clients.push(first, second);
    await waitFor(() => names(first)?.length === 2, "expected both players");
    return { code, first, second, base: "/v1/" + collection + "/" + code };
  }
  async function stored(code) {
    return fetch(server.url + "/__fixture/" + code).then(response => response.json());
  }
  async function assertPurged(code, reason) {
    await waitFor(async () => JSON.stringify(await stored(code)) === JSON.stringify({ closedReason: reason }),
      "only the closed-code marker should remain");
  }
  const lastEvent = client => client.messages.at(-1);

  for (const collection of ["rooms", "tournaments"]) {
    const { code, first, second, base } = await open(collection);
    assert.equal((await post(base + "/close", guest)).status, 403);
    assert.equal((await fetch(server.url + base)).status, 200);
    await post("/__fixture/" + code, null, { key: "activityDeadline", delay: 30_000, extra: 260 });
    assert.equal((await post(base + "/close", host)).status, 200);
    await waitFor(() => [first, second].every(client => lastEvent(client)?.reason === "host"), "all participants should receive the close event");
    const lookup = await fetch(server.url + base);
    assert.equal(lookup.status, 410);
    assert.equal((await lookup.json()).error, "room_closed");
    assert.equal((await post(base + "/round/result", guest)).status, 410);
    await assertPurged(code, "host");
  }

  const active = await open("rooms");
  const started = Date.now();
  const start = await post(active.base + "/round", host, { scramble: "R U R'" });
  assert.equal(start.status, 200);
  const { round } = await start.json();
  const deadline = (await stored(active.code)).activityDeadline;
  assert.ok(deadline >= started + 5 * 60 * 60 * 1000 && deadline <= Date.now() + 5 * 60 * 60 * 1000);
  await post("/__fixture/" + active.code, null, { key: "activityDeadline", delay: 2_500 });
  const oldDeadline = (await stored(active.code)).activityDeadline;
  const mark = { roundId: round.id, attemptId: attemptFor(guest), milliseconds: 12_000 };
  assert.equal((await post(active.base + "/round/result", guest, { ...mark, milliseconds: -1 })).status, 400);
  assert.equal((await stored(active.code)).activityDeadline, oldDeadline);
  const result = await post(active.base + "/round/result", guest, mark);
  assert.equal(result.status, 200);
  const renewed = (await stored(active.code)).activityDeadline;
  assert.ok(renewed > oldDeadline + 4 * 60 * 60 * 1000);
  await delay(10);
  assert.equal((await post(active.base + "/round/result", guest, mark)).status, 200);
  assert.equal((await stored(active.code)).activityDeadline, renewed);

  const ping = new WebSocket(server.url.replace("http:", "ws:") + active.base + "/connect?name=Ana&presence=1",
    { headers: { "X-Cuvo-Player-Token": host } });
  clients.push({ socket: ping });
  let pong = false;
  ping.on("message", raw => { if (raw.toString() === "cuvo-pong") pong = true; });
  ping.on("open", () => ping.send("cuvo-ping"));
  await waitFor(() => pong, "expected a heartbeat response");
  await post("/__fixture/" + active.code, null, { key: "activityDeadline", delay: 1200 });
  const fixed = (await stored(active.code)).activityDeadline;
  ping.send("cuvo-ping");
  assert.equal((await fetch(server.url + active.base)).status, 200);
  assert.equal((await stored(active.code)).activityDeadline, fixed);
  await waitFor(() => lastEvent(active.second)?.reason === "inactive", "the alarm should close even when players remain connected");
  await assertPurged(active.code, "inactive");

  const empty = await open("tournaments");
  empty.first.socket.close(1000, "leave");
  empty.second.socket.close(1000, "leave");
  await waitFor(async () => (await stored(empty.code)).expiresAt !== undefined, "expected the two-hour empty deadline");
  await post("/__fixture/" + empty.code, null, { key: "expiresAt", delay: 600 });
  await assertPurged(empty.code, "empty");
  const expired = await fetch(server.url + empty.base, { headers: { "X-Cuvo-Player-Token": host } });
  assert.equal(expired.status, 410);
  assert.equal((await expired.json()).error, "room_expired");
});

test("tournament spectators opt in live and everyone returns to their entry role after a rematch", { timeout: 40_000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-tournament-viewers-"));
  const server = await startServer(await freePort(), storage, "wrangler.rooms-production.jsonc");
  const sockets = [];
  t.after(async () => {
    sockets.forEach(socket => socket.close());
    await stopServer(server);
    await rm(storage, { recursive: true, force: true });
  });
  const namesByIndex = ["Ana", "Luis", "Julia", "Eva", "Pablo", "Sara"];
  const token = index => String(index + 1).padStart(64, "0");
  async function post(path, index, payload, status = 200) {
    const response = await fetch(server.url + path, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...(index === null ? {} : { "X-Cuvo-Player-Token": token(index) }) },
      body: JSON.stringify(payload),
    });
    const data = await response.json();
    assert.equal(response.status, status, JSON.stringify(data));
    return data;
  }
  const { code, hostToken } = await post("/v1/tournaments", null, { category: "6x6" }, 201);
  const base = "/v1/tournaments/" + code;
  const clients = [];
  const ids = [];
  const state = index => clients[index].messages.at(-1);
  const host = index => state(index).participants.find(player => player.role === "host")?.name;
  const mode = (viewer, player) => state(viewer).participants.find(participant => participant.id === ids[player])?.tournamentRole;
  async function open(index, spectator = false) {
    const client = connect(server.url, code, namesByIndex[index], index === 0 ? hostToken : undefined, token(index),
      "tournaments", spectator);
    sockets.push(client.socket);
    clients[index] = client;
    await waitFor(() => state(index)?.type === "room_state", "expected the viewer or competitor to enter");
    ids[index] = state(index).participants.find(player => player.name === namesByIndex[index]).id;
  }
  const change = (by, player, role, tournamentEdition = 0, status = 200) =>
    post(base + "/role", by, { playerId: ids[player], role, tournamentEdition }, status);
  const lookup = (index, viewer = false) => fetch(server.url + base, {
    headers: { "X-Cuvo-Player-Token": token(index), ...(viewer ? { "X-Cuvo-Spectator": "1" } : {}) },
  });

  for (const index of [0, 1, 2, 3, 5]) {
    await open(index);
    assert.equal(mode(index, index), "competitor");
  }
  clients[5].socket.close(1000, "leave");
  await waitFor(() => mode(0, 5) === undefined, "Sara left before enrollment was locked");
  assert.equal((await change(1, 3, "spectator", 0, 403)).error, "role_forbidden");
  await change(3, 3, "spectator");
  await waitFor(() => mode(0, 3) === "spectator", "a player can choose to watch");
  await change(0, 2, "spectator");
  await waitFor(() => mode(2, 2) === "spectator", "the host can change a member's role");
  const scramble = "Rw U Rw'";
  const initial = { category: "6x6", scramble, cuts: [2], entrantCount: 3 };
  assert.equal((await post(base + "/round", 0, { ...initial, entrantCount: 2 }, 409)).error, "invalid_tournament_format");
  await change(2, 2, "competitor");
  await waitFor(() => mode(0, 2) === "competitor", "a spectator can choose to compete");
  assert.equal((await post(base + "/round", 0, { ...initial, tournamentRoleRevision: 0 }, 409)).error,
    "invalid_tournament_format");
  let { round } = await post(base + "/round", 0, { ...initial, tournamentRoleRevision: state(0).tournamentRoleRevision });
  assert.deepEqual(round.players.map(player => player.name).sort(), ["Ana", "Julia", "Luis"]);
  assert.equal((await change(3, 3, "competitor", 0, 409)).error, "tournament_roles_locked");
  assert.equal((await post(base + "/host", 0, { playerId: ids[3] }, 409)).error, "invalid_successor");

  const declined = await lookup(4);
  assert.equal(declined.status, 409);
  assert.equal((await declined.json()).error, "tournament_started");
  assert.equal((await lookup(4, true)).status, 200);
  await open(4, true);
  assert.equal(mode(4, 4), "spectator");
  assert.equal(state(4).round.scramble, scramble);
  assert.equal(state(4).round.players.length, 3);
  assert.equal(state(4).round.tournament.standings.length, 3);
  const rejected = await post(base + "/round/result", 4,
    { roundId: round.id, attemptId: attemptFor(token(4)), milliseconds: 8000 }, 403);
  assert.equal(rejected.error, "not_round_player");

  clients[4].socket.terminate();
  await waitFor(() => mode(0, 4) === undefined, "the spectator disconnected");
  assert.equal((await lookup(4)).status, 200);
  await open(4);
  assert.equal(mode(4, 4), "spectator");
  assert.equal((await lookup(5)).status, 409);
  await open(5, true);
  assert.equal(mode(5, 5), "spectator");
  clients[5].socket.terminate();
  await waitFor(() => mode(0, 5) === undefined, "the returning visitor disconnected again");
  assert.equal((await lookup(5)).status, 200);
  await open(5);

  for (const index of [1, 2]) {
    clients[index].socket.close(1000, "leave");
    await waitFor(() => mode(0, index) === undefined, "only spectators and the host should remain");
  }
  clients[0].socket.close(1000, "leave");
  await waitFor(() => mode(4, 0) === undefined && !host(4), "viewers must not inherit host authority");
  await open(1);
  await waitFor(() => host(4) === "Luis", "a returning registered competitor can take over");
  await open(0);
  await open(2);
  assert.equal(host(0), "Luis");

  async function finishTournament() {
    for (let index = 0; index < 6; index++) {
      ({ round } = await post(base + "/round", 1, { scramble, previousRoundId: round.id, force: true }));
    }
    assert.equal(round.tournament.finished, true);
  }
  await finishTournament();
  await post(base + "/rematch", 1, { roundId: round.id });
  await waitFor(() => state(4).tournamentEdition === 1 && state(4).round === null, "the viewers return to the new lobby");
  assert.deepEqual([mode(4, 3), mode(4, 4), mode(4, 5)], ["competitor", "spectator", "competitor"]);
  assert.equal((await change(4, 4, "competitor", 0, 409)).error, "tournament_roles_locked");
  await change(4, 4, "competitor", 1);
  await change(1, 1, "spectator", 1);
  await waitFor(() => mode(4, 4) === "competitor" && mode(4, 1) === "spectator", "the visitor and host can choose roles independently");
  ({ round } = await post(base + "/round", 1, {
    ...initial, entrantCount: 5, tournamentEdition: 1, tournamentRoleRevision: state(1).tournamentRoleRevision,
  }));
  assert.deepEqual(round.players.map(player => player.name).sort(), ["Ana", "Eva", "Julia", "Pablo", "Sara"]);
  await finishTournament();
  await post(base + "/rematch", 1, { roundId: round.id });
  await waitFor(() => state(4).tournamentEdition === 2 && state(4).round === null, "returned to the lobby again");
  assert.deepEqual([mode(4, 1), mode(4, 3), mode(4, 4), mode(4, 5)],
    ["competitor", "competitor", "spectator", "competitor"]);
});
