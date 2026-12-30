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
  assert.deepEqual(google.user.linkedProviders, ["google"]);
  assert.equal((await send("/provider", "google", first, googleToken)).status, 401);
  const concurrent = await challenge("google");
  const concurrentToken = await makeToken("google", concurrent.nonce, "google-1");
  const attempts = await Promise.all([send("/provider", "google", concurrent, concurrentToken), send("/provider", "google", concurrent, concurrentToken)]);
  assert.deepEqual(attempts.map(response => response.status).sort(), [200, 401]);
  const appleFirst = await challenge("apple");
  const appleResult = await send("/provider", "apple", appleFirst, await makeToken("apple", appleFirst.nonce, "apple-1"));
  const apple = await appleResult.json();
  assert.notEqual(google.user.id, apple.user.id, "equal emails must not merge identities");
  assert.deepEqual(apple.user.linkedProviders, ["apple"]);
  const duplicate = await challenge("apple", "link", google.token);
  const dupRes = await send("/link", "apple", duplicate, await makeToken("apple", duplicate.nonce, "apple-1"), google.token);
  assert.equal(dupRes.status, 409);
  assert.equal((await dupRes.json()).error, "identity_in_use");

  // Re-linking the exact same Google subject is idempotent (200)
  const sameGoogle = await challenge("google", "link", google.token);
  const sameGoogleRes = await send("/link", "google", sameGoogle, await makeToken("google", sameGoogle.nonce, "google-1"), google.token);
  assert.equal(sameGoogleRes.status, 200);
  assert.deepEqual((await sameGoogleRes.json()).user.linkedProviders, ["google"]);

  // Linking a DIFFERENT Google account to a user who already has Google must fail with provider_already_linked
  const secondGoogle = await challenge("google", "link", google.token);
  const secondGoogleRes = await send("/link", "google", secondGoogle, await makeToken("google", secondGoogle.nonce, "google-second"), google.token);
  assert.equal(secondGoogleRes.status, 409);
  assert.equal((await secondGoogleRes.json()).error, "provider_already_linked");

  // Linking Apple (1st Apple for this user) succeeds and returns both providers
  const linked = await challenge("apple", "link", google.token);
  assert.equal((await send("/link", "apple", linked, await makeToken("apple", linked.nonce, "apple-2"), apple.token)).status, 401);
  const linkedResult = await send("/link", "apple", linked, await makeToken("apple", linked.nonce, "apple-2", { claims: { email: undefined } }), google.token);
  assert.equal(linkedResult.status, 200);
  const linkedBody = await linkedResult.json();
  assert.deepEqual(linkedBody.user.linkedProviders, ["apple", "google"]);

  // Linking a second Apple fails with provider_already_linked
  const secondApple = await challenge("apple", "link", google.token);
  const secondAppleRes = await send("/link", "apple", secondApple, await makeToken("apple", secondApple.nonce, "apple-3"), google.token);
  assert.equal(secondAppleRes.status, 409);
  assert.equal((await secondAppleRes.json()).error, "provider_already_linked");

  // Simultaneous concurrent linking of two different Google accounts to the Apple-only user: strictly one wins (200) and one fails (409 provider_already_linked)
  const [raceC1, raceC2] = await Promise.all([
    challenge("google", "link", apple.token),
    challenge("google", "link", apple.token),
  ]);
  const [raceT1, raceT2] = await Promise.all([
    makeToken("google", raceC1.nonce, "google-race-1", { claims: { email: "race1@example.com" } }),
    makeToken("google", raceC2.nonce, "google-race-2", { claims: { email: "race2@example.com" } }),
  ]);
  const raceResponses = await Promise.all([
    send("/link", "google", raceC1, raceT1, apple.token),
    send("/link", "google", raceC2, raceT2, apple.token),
  ]);
  const raceStatuses = raceResponses.map(r => r.status).sort();
  assert.deepEqual(raceStatuses, [200, 409]);
  const raceBodies = await Promise.all(raceResponses.map(r => r.json()));
  const raceFail = raceBodies.find(b => b.error);
  assert.equal(raceFail.error, "provider_already_linked");
  const meAfterRace = await (await fetch(root + "/me", { headers: { Authorization: `Bearer ${apple.token}` } })).json();
  assert.deepEqual(meAfterRace.user.linkedProviders, ["apple", "google"]);

  const appleAgain = await challenge("apple");
  const relogin = await (await send("/provider", "apple", appleAgain, await makeToken("apple", appleAgain.nonce, "apple-2", { claims: { email: undefined } }))).json();
  assert.equal(relogin.user.id, google.user.id);
  assert.deepEqual(relogin.user.linkedProviders, ["apple", "google"]);
  const noEmail = await challenge("apple");
  const noEmailResult = await (await send("/provider", "apple", noEmail, await makeToken("apple", noEmail.nonce, "apple-no-email", { claims: { email: undefined } }))).json();
  assert.equal(noEmailResult.user.email, null);
  assert.deepEqual(noEmailResult.user.linkedProviders, ["apple"]);
  const profile = await fetch(root + "/profile", { method: "PATCH", headers: { Authorization: `Bearer ${google.token}`, "Content-Type": "application/json" }, body: JSON.stringify({ username: "Rico" }) });
  const profileBody = await profile.json();
  assert.equal(profileBody.user.username, "Rico");
  assert.deepEqual(profileBody.user.linkedProviders, ["apple", "google"]);
  assert.equal((await post("/logout", {}, google.token)).status, 204);
  assert.equal((await fetch(root + "/me", { headers: { Authorization: `Bearer ${google.token}` } })).status, 401);
  assert.equal((await post("/code", { email: "shared@example.com" })).status, 404);
  const legacyRoot = root.replace("/v1/auth", "/legacy");
  const legacyCode = await (await fetch(legacyRoot + "/code", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ email: "legacy@example.com" }) })).json();
  const legacySession = await (await fetch(legacyRoot + "/verify", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ challengeId: legacyCode.challengeId, code: legacyCode.debugCode }) })).json();
  const legacyMeBefore = await (await fetch(root + "/me", { headers: { Authorization: `Bearer ${legacySession.token}` } })).json();
  assert.deepEqual(legacyMeBefore.user.linkedProviders, []);
  const legacyLink = await challenge("google", "link", legacySession.token);
  const legacyLinkRes = await send("/link", "google", legacyLink, await makeToken("google", legacyLink.nonce, "legacy-google"), legacySession.token);
  assert.equal(legacyLinkRes.status, 200);
  assert.deepEqual((await legacyLinkRes.json()).user.linkedProviders, ["google"]);
  const legacyAgain = await challenge("google");
  const restored = await (await send("/provider", "google", legacyAgain, await makeToken("google", legacyAgain.nonce, "legacy-google"))).json();
  assert.equal(restored.user.id, legacySession.user.id);
  assert.deepEqual(restored.user.linkedProviders, ["google"]);
});

test("migration 0005 archives pre-existing duplicate provider identities and preserves oldest", { timeout: 30000 }, async t => {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-mig0005-"));
  t.after(async () => { await rm(storage, { recursive: true, force: true }); });
  const env = { ...process.env, WRANGLER_SEND_METRICS: "false", CLOUDFLARE_LOAD_DEV_VARS_FROM_DOT_ENV: "false" };
  const config = "test/wrangler.provider.jsonc";
  const execSql = (args) => {
    const res = spawnSync("./node_modules/.bin/wrangler", ["d1", "execute", "cuvotimer-test", "--config", config, "--local", "--persist-to", storage, ...args], { env, encoding: "utf8" });
    return res;
  };
  for (const file of ["migrations/0001_auth.sql", "migrations/0002_email_change.sql", "migrations/0003_recovery.sql", "migrations/0004_provider_login.sql"]) {
    const r = execSql(["--file", file]);
    assert.equal(r.status, 0, r.stderr);
  }
  const seed = `
    INSERT INTO users (id, email, username, created_at) VALUES
      ('u1', 'u1@identity.invalid', 'DupUser', 100),
      ('u2', 'u2@identity.invalid', 'CleanUser', 100);
    INSERT INTO provider_identities (provider, subject, user_id, email, created_at) VALUES
      ('google', 'g-old', 'u1', 'old@example.com', 100),
      ('google', 'g-new', 'u1', 'new@example.com', 200),
      ('google', 'g-newest', 'u1', 'newest@example.com', 300),
      ('apple', 'a-u1', 'u1', NULL, 150),
      ('google', 'g-u2', 'u2', 'u2@example.com', 120);
  `;
  assert.equal(execSql(["--command", seed]).status, 0);
  const mig5 = execSql(["--file", "migrations/0005_unique_user_provider.sql"]);
  assert.equal(mig5.status, 0, mig5.stderr);

  const activeJson = execSql(["--json", "--command", "SELECT user_id, provider, subject FROM provider_identities ORDER BY user_id, provider, subject"]);
  assert.equal(activeJson.status, 0, activeJson.stderr);
  const activeRows = JSON.parse(activeJson.stdout)[0].results;
  assert.deepEqual(activeRows, [
    { user_id: "u1", provider: "apple", subject: "a-u1" },
    { user_id: "u1", provider: "google", subject: "g-old" },
    { user_id: "u2", provider: "google", subject: "g-u2" },
  ]);

  const archivedJson = execSql(["--json", "--command", "SELECT user_id, provider, subject FROM provider_identities_archived ORDER BY subject"]);
  assert.equal(archivedJson.status, 0, archivedJson.stderr);
  const archivedRows = JSON.parse(archivedJson.stdout)[0].results;
  assert.deepEqual(archivedRows, [
    { user_id: "u1", provider: "google", subject: "g-new" },
    { user_id: "u1", provider: "google", subject: "g-newest" },
  ]);

  // Unique constraint blocks inserting a second Google for u1
  const blocked = execSql(["--command", "INSERT INTO provider_identities (provider, subject, user_id, email, created_at) VALUES ('google', 'g-extra', 'u1', NULL, 400)"]);
  assert.notEqual(blocked.status, 0, "unique index must reject duplicate (user_id, provider)");
});
