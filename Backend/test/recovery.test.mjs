import { test } from "node:test";
import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createServer } from "node:net";
import { setTimeout as delay } from "node:timers/promises";

async function freePort() {
  const server = createServer();
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  const port = server.address().port;
  await new Promise(resolve => server.close(resolve));
  return port;
}

test("account recovery is atomic and preserves identity", { timeout: 30000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-auth-"));
  const port = await freePort();
  const env = { ...process.env, WRANGLER_SEND_METRICS: "false" };
  const migration = spawnSync("./node_modules/.bin/wrangler", ["d1", "migrations", "apply", "cuvotimer-auth", "--local", "--persist-to", storage], { env, encoding: "utf8" });
  assert.equal(migration.status, 0, migration.stderr);
  const server = spawn("./node_modules/.bin/wrangler", ["dev", "--local", "--ip", "127.0.0.1", "--port", String(port), "--persist-to", storage, "--var", "AUTH_MODE:local", "--var", "AUTH_PEPPER:local-development-only-key"], { env, stdio: "ignore", detached: true });
  t.after(async () => {
    if (server.exitCode === null) {
      const done = new Promise(resolve => server.once("exit", resolve));
      process.kill(-server.pid, "SIGTERM");
      await done;
    }
    await rm(storage, { recursive: true, force: true });
  });
  const root = `http://127.0.0.1:${port}/v1/auth`;
  for (let attempt = 0; attempt < 100; attempt++) {
    try { await fetch(root); break; } catch { await delay(100); }
  }
  const post = (path, value) => fetch(root + path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(value) });
  const authPost = (path, value, token) => fetch(root + path, { method: "POST", headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" }, body: JSON.stringify(value) });
  async function login(email) {
    const c = await (await post("/code", {email})).json();
    return (await post("/verify", {challengeId: c.challengeId, code: c.debugCode})).json();
  }
  const alice = await login("alice@example.com");
  await fetch(root + "/profile", {method: "PATCH", headers: {Authorization: `Bearer ${alice.token}`, "Content-Type": "application/json"}, body: JSON.stringify({username: "Rico"})});
  const bob = await login("bob@example.com");
  const limitedUser = await login("limited-recovery@example.com");
  const limitedCode = (await (await authPost("/recovery/generate", {}, limitedUser.token)).json()).recoveryCode;
  const limited = await (await post("/recovery/code", {recoveryCode:limitedCode, email:"limited-new@example.com"})).json();
  const wrongLimited = limited.debugCode === "000000" ? "000001" : "000000";
  for (let n = 0; n < 5; n++) assert.equal((await post("/recovery/verify", {challengeId:limited.challengeId, code:wrongLimited})).status, 400);
  assert.equal((await post("/recovery/verify", {challengeId:limited.challengeId, code:limited.debugCode})).status, 400);
  const retry = await (await post("/recovery/code", {recoveryCode:limitedCode, email:"limited-retry@example.com"})).json();
  assert.equal((await post("/recovery/verify", {challengeId:retry.challengeId, code:retry.debugCode})).status, 200);
  const charlie = await login("charlie@example.com");
  const charlieCode = (await (await authPost("/recovery/generate", {}, charlie.token)).json()).recoveryCode;
  const pending = await (await post("/recovery/code", {recoveryCode:charlieCode, email:"recover-charlie@example.com"})).json();
  const changedEmail = await (await authPost("/email/code", {email:"changed-charlie@example.com"}, charlie.token)).json();
  assert.equal((await authPost("/email/verify", {challengeId:changedEmail.challengeId, code:changedEmail.debugCode}, charlie.token)).status, 200);
  assert.equal((await post("/recovery/verify", {challengeId:pending.challengeId, code:pending.debugCode})).status, 400);
  assert.equal((await fetch(root + "/me", {headers:{Authorization:`Bearer ${charlie.token}`}})).status, 200);
  const badLogin = await (await post("/code", {email:"separate@example.com"})).json();
  assert.equal((await post("/recovery/verify", {challengeId:badLogin.challengeId, code:badLogin.debugCode})).status, 400);
  assert.equal((await post("/recovery/generate", {})).status, 401);
  const old = (await (await authPost("/recovery/generate", {}, alice.token)).json()).recoveryCode;
  assert.match(old, /^(?:[A-F0-9]{4}-){7}[A-F0-9]{4}$/);
  const abandoned = await (await post("/recovery/code", {recoveryCode:old, email:"abandoned@example.com"})).json();
  const current = (await (await authPost("/recovery/generate", {}, alice.token)).json()).recoveryCode;
  assert.notEqual(old, current);
  assert.equal((await post("/recovery/verify", {challengeId:abandoned.challengeId, code:abandoned.debugCode})).status, 400);
  assert.equal((await post("/recovery/code", {recoveryCode:old, email:"former@example.com"})).status, 400);
  const collision = await (await post("/recovery/code", {recoveryCode:current.toLowerCase().replaceAll("-", " "), email:"bob@example.com"})).json();
  assert.match(collision.debugCode, /^\d{6}$/);
  const wrong = collision.debugCode === "000000" ? "000001" : "000000";
  assert.equal((await post("/recovery/verify", {challengeId:collision.challengeId, code:wrong})).status, 400);
  const occupied = await post("/recovery/verify", {challengeId:collision.challengeId, code:collision.debugCode});
  assert.equal(occupied.status, 400);
  assert.equal((await occupied.json()).error, "email_in_use");
  const recovery = await (await post("/recovery/code", {recoveryCode:current, email:"new@example.com"})).json();
  const [one,two] = await Promise.all([
    post("/recovery/verify", {challengeId:recovery.challengeId, code:recovery.debugCode}),
    post("/recovery/verify", {challengeId:recovery.challengeId, code:recovery.debugCode}),
  ]);
  assert.deepEqual([one.status,two.status].sort(), [200,400]);
  const restored = await (one.status === 200 ? one : two).json();
  assert.deepEqual(restored.user, {id:alice.user.id, email:"new@example.com", username:"Rico"});
  assert.equal((await fetch(root + "/me", {headers:{Authorization:`Bearer ${alice.token}`}})).status, 401);
  assert.equal((await fetch(root + "/me", {headers:{Authorization:`Bearer ${restored.token}`}})).status, 200);
  assert.equal((await post("/recovery/code", {recoveryCode:current, email:"later@example.com"})).status, 400);
  const loginNew = await login("new@example.com");
  assert.equal(loginNew.user.id, alice.user.id);
  assert.equal((await fetch(root + "/me", {headers:{Authorization:`Bearer ${bob.token}`}})).status, 200);
});
