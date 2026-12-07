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

test("email code, profile, authentication, replay, attempt limits, and logout", { timeout: 30000 }, async t => {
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
  assert.equal((await post("/code", { email: "bad" })).status, 400);
  assert.equal((await post("/code", { email: "x".repeat(5000) })).status, 400);
  const requested = await post("/code", { email: " Test@example.com " });
  assert.equal(requested.status, 200);
  const { challengeId, debugCode } = await requested.json();
  assert.match(debugCode, /^\d{6}$/);
  assert.equal((await post("/code", { email: "test@example.com" })).status, 429);
  const wrong = debugCode === "000000" ? "000001" : "000000";
  assert.equal((await post("/verify", { challengeId, code: wrong })).status, 400);
  const verified = await post("/verify", { challengeId, code: debugCode });
  assert.equal(verified.status, 200);
  const { token, user } = await verified.json();
  assert.equal(user.email, "test@example.com");
  assert.equal(user.username, null);
  assert.equal((await post("/verify", { challengeId, code: debugCode })).status, 400);
  const headers = { Authorization: `Bearer ${token}`, "Content-Type": "application/json" };
  assert.equal((await fetch(root + "/me", { headers })).status, 200);
  const profile = await fetch(root + "/profile", { method: "PATCH", headers, body: JSON.stringify({ username: " Rico " }) });
  assert.equal((await profile.json()).user.username, "Rico");
  const refreshed = await (await fetch(root + "/me", { headers })).json();
  assert.equal(refreshed.user.username, "Rico");
  const authPost = (path, value, bearer = token) => fetch(root + path, { method: "POST", headers: { Authorization: `Bearer ${bearer}`, "Content-Type": "application/json" }, body: JSON.stringify(value) });
  assert.equal((await post("/email/code", { email: "new@example.com" })).status, 401);
  assert.equal((await authPost("/email/code", { email: "test@example.com" })).status, 400);
  const change = await (await authPost("/email/code", { email: " NEW@example.com " })).json();
  assert.match(change.debugCode, /^\d{6}$/);
  assert.equal((await authPost("/email/code", { email: "another@example.com" })).status, 429);
  assert.equal((await authPost("/email/verify", { challengeId, code: debugCode })).status, 400);
  assert.equal((await post("/verify", { challengeId: change.challengeId, code: change.debugCode })).status, 400);
  const bobChallenge = await (await post("/code", { email: "bob@example.com" })).json();
  const bob = await (await post("/verify", { challengeId: bobChallenge.challengeId, code: bobChallenge.debugCode })).json();
  assert.notEqual(bob.user.id, user.id);
  assert.notEqual(bob.token, token);
  assert.equal((await (await fetch(root + "/me", { headers: { Authorization: `Bearer ${bob.token}` } })).json()).user.email, "bob@example.com");
  assert.equal((await authPost("/email/verify", { challengeId: change.challengeId, code: change.debugCode }, bob.token)).status, 400);
  const wrongChange = change.debugCode === "000000" ? "000001" : "000000";
  assert.equal((await authPost("/email/verify", { challengeId: change.challengeId, code: wrongChange })).status, 400);
  const [first, secondChange] = await Promise.all([
    authPost("/email/verify", { challengeId: change.challengeId, code: change.debugCode }),
    authPost("/email/verify", { challengeId: change.challengeId, code: change.debugCode }),
  ]);
  assert.deepEqual([first.status, secondChange.status].sort(), [200, 400]);
  const changed = await (first.status === 200 ? first : secondChange).json();
  assert.deepEqual(changed.user, { id: user.id, email: "new@example.com", username: "Rico" });
  assert.deepEqual((await (await fetch(root + "/me", { headers })).json()).user, changed.user);
  const newLoginCode = await (await post("/code", { email: "new@example.com" })).json();
  const newLogin = await (await post("/verify", { challengeId: newLoginCode.challengeId, code: newLoginCode.debugCode })).json();
  assert.equal(newLogin.user.id, user.id);
  const collision = await (await authPost("/email/code", { email: "new@example.com" }, bob.token)).json();
  assert.match(collision.debugCode, /^\d{6}$/);
  const taken = await authPost("/email/verify", { challengeId: collision.challengeId, code: collision.debugCode }, bob.token);
  assert.equal(taken.status, 400);
  assert.equal((await taken.json()).error, "email_in_use");
  assert.equal((await (await fetch(root + "/me", { headers: { Authorization: `Bearer ${bob.token}` } })).json()).user.email, "bob@example.com");
  const limitedLogin = await (await post("/code", { email: "limited@example.com" })).json();
  const limitedUser = await (await post("/verify", { challengeId: limitedLogin.challengeId, code: limitedLogin.debugCode })).json();
  const limited = await (await authPost("/email/code", { email: "limited-new@example.com" }, limitedUser.token)).json();
  const wrongLimited = limited.debugCode === "000000" ? "000001" : "000000";
  for (let n = 0; n < 5; n++) assert.equal((await authPost("/email/verify", { challengeId: limited.challengeId, code: wrongLimited }, limitedUser.token)).status, 400);
  assert.equal((await authPost("/email/verify", { challengeId: limited.challengeId, code: limited.debugCode }, limitedUser.token)).status, 400);
  assert.equal((await fetch(root + "/logout", { method: "POST", headers })).status, 204);
  assert.equal((await fetch(root + "/me", { headers })).status, 401);
  const second = await (await post("/code", { email: "other@example.com" })).json();
  const secondWrong = second.debugCode === "000000" ? "000001" : "000000";
  for (let n = 0; n < 5; n++) assert.equal((await post("/verify", { challengeId: second.challengeId, code: secondWrong })).status, 400);
  assert.equal((await post("/verify", { challengeId: second.challengeId, code: second.debugCode })).status, 400);
});
