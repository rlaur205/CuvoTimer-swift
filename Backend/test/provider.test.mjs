import { test } from "node:test";
import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createServer } from "node:net";
import { setTimeout as delay } from "node:timers/promises";
import { generateKeyPair, exportJWK, SignJWT } from "jose";

async function freePort() {
  const listener = createServer();
  await new Promise(resolve => listener.listen(0, "127.0.0.1", resolve));
  const port = listener.address().port;
  await new Promise(resolve => listener.close(resolve));
  return port;
}

test("provider identities require valid signed token, single-use nonce and explicit account linking", { timeout: 30000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-provider-"));
  const port = await freePort();
  const env = { ...process.env, WRANGLER_SEND_METRICS: "false", CLOUDFLARE_LOAD_DEV_VARS_FROM_DOT_ENV: "false" };
  const config = "test/wrangler.provider.jsonc";
  const migrate = spawnSync("./node_modules/.bin/wrangler", ["d1", "migrations", "apply", "cuvotimer-test", "--config", config, "--local", "--persist-to", storage], { env, encoding: "utf8" });
  assert.equal(migrate.status, 0, migrate.stderr);
  const { publicKey, privateKey } = await generateKeyPair("RS256", { extractable: true });
  const jwk = { ...(await exportJWK(publicKey)), kid: "test-key", alg: "RS256" };
  const args = ["dev", "--config", config, "--env-file", "/dev/null", "--local", "--ip", "127.0.0.1", "--port", String(port), "--persist-to", storage,
    "--var", "AUTH_PEPPER:01234567890123456789012345678901", "--var", "APPLE_CLIENT_IDS:apple-client", "--var", "GOOGLE_CLIENT_IDS:google-client", "--var", `TEST_JWKS:${JSON.stringify({ keys: [jwk] })}`];
  const server = spawn("./node_modules/.bin/wrangler", args, { env, stdio: "ignore", detached: true });
  t.after(async () => {
    if (server.exitCode === null) { const stopped = new Promise(resolve => server.once("exit", resolve)); process.kill(-server.pid, "SIGTERM"); await stopped; }
    await rm(storage, { recursive: true, force: true });
  });
  const root = `http://127.0.0.1:${port}/v1/auth`;
  for (let n = 0; n < 100; n++) { try { await fetch(root); break; } catch { await delay(100); } }
  const post = (path, data, token) => fetch(root + path, { method: "POST", headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(data) });
  const makeToken = (provider, nonce, sub, options = {}) => new SignJWT({ nonce, email: "shared@example.com", email_verified: true, ...options.claims })
    .setProtectedHeader({ alg: "RS256", kid: "test-key" }).setSubject(sub)
    .setIssuer(options.issuer ?? (provider === "apple" ? "https://appleid.apple.com" : "https://accounts.google.com"))
    .setAudience(options.audience ?? (provider === "apple" ? "apple-client" : "google-client"))
    .setIssuedAt().setExpirationTime(options.exp ?? "5m").sign(privateKey);
  const challenge = async (provider, purpose = "signin", token) => {
    const res = await post("/challenge", { provider, purpose }, token);
    assert.equal(res.status, 200);
    return res.json();
  };
  const first = await challenge("google");
  const send = (path, provider, c, idToken, token) => post(path, { provider, challengeId: c.challengeId, idToken }, token);
  assert.equal((await send("/provider", "google", first, await makeToken("google", "wrong", "google-1"))).status, 401);
  assert.equal((await send("/provider", "google", first, await makeToken("google", first.nonce, "google-1", { audience: "other" }))).status, 401);
  assert.equal((await send("/provider", "google", first, await makeToken("google", first.nonce, "google-1", { issuer: "https://attacker.example" }))).status, 401);
  assert.equal((await send("/provider", "google", first, await makeToken("google", first.nonce, "google-1", { exp: "60s ago" }))).status, 401);
  const googleToken = await makeToken("google", first.nonce, "google-1");
  const logged = await send("/provider", "google", first, googleToken);
  assert.equal(logged.status, 200);
  const google = await logged.json();
  assert.equal(google.user.email, "shared@example.com");
  assert.equal((await send("/provider", "google", first, googleToken)).status, 401);
  const concurrent = await challenge("google");
  const concurrentToken = await makeToken("google", concurrent.nonce, "google-1");
  const attempts = await Promise.all([send("/provider", "google", concurrent, concurrentToken), send("/provider", "google", concurrent, concurrentToken)]);
  assert.deepEqual(attempts.map(response => response.status).sort(), [200, 401]);
  const appleFirst = await challenge("apple");
  const appleResult = await send("/provider", "apple", appleFirst, await makeToken("apple", appleFirst.nonce, "apple-1"));
  const apple = await appleResult.json();
  assert.notEqual(google.user.id, apple.user.id, "equal emails must not merge identities");
  const duplicate = await challenge("apple", "link", google.token);
  assert.equal((await send("/link", "apple", duplicate, await makeToken("apple", duplicate.nonce, "apple-1"), google.token)).status, 409);
  const linked = await challenge("apple", "link", google.token);
  assert.equal((await send("/link", "apple", linked, await makeToken("apple", linked.nonce, "apple-2"), apple.token)).status, 401);
  const linkedResult = await send("/link", "apple", linked, await makeToken("apple", linked.nonce, "apple-2", { claims: { email: undefined } }), google.token);
  assert.equal(linkedResult.status, 200);
  const appleAgain = await challenge("apple");
  const relogin = await (await send("/provider", "apple", appleAgain, await makeToken("apple", appleAgain.nonce, "apple-2", { claims: { email: undefined } }))).json();
  assert.equal(relogin.user.id, google.user.id);
  const noEmail = await challenge("apple");
  const noEmailResult = await (await send("/provider", "apple", noEmail, await makeToken("apple", noEmail.nonce, "apple-no-email", { claims: { email: undefined } }))).json();
  assert.equal(noEmailResult.user.email, null);
  const profile = await fetch(root + "/profile", { method: "PATCH", headers: { Authorization: `Bearer ${google.token}`, "Content-Type": "application/json" }, body: JSON.stringify({ username: "Rico" }) });
  assert.equal((await profile.json()).user.username, "Rico");
  assert.equal((await post("/logout", {}, google.token)).status, 204);
  assert.equal((await fetch(root + "/me", { headers: { Authorization: `Bearer ${google.token}` } })).status, 401);
  assert.equal((await post("/code", { email: "shared@example.com" })).status, 404);
  const legacyRoot = root.replace("/v1/auth", "/legacy");
  const legacyCode = await (await fetch(legacyRoot + "/code", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ email: "legacy@example.com" }) })).json();
  const legacySession = await (await fetch(legacyRoot + "/verify", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ challengeId: legacyCode.challengeId, code: legacyCode.debugCode }) })).json();
  const legacyLink = await challenge("google", "link", legacySession.token);
  assert.equal((await send("/link", "google", legacyLink, await makeToken("google", legacyLink.nonce, "legacy-google"), legacySession.token)).status, 200);
  const legacyAgain = await challenge("google");
  const restored = await (await send("/provider", "google", legacyAgain, await makeToken("google", legacyAgain.nonce, "legacy-google"))).json();
  assert.equal(restored.user.id, legacySession.user.id);
});
