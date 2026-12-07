import { test } from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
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

async function withServer(vars, run) {
  const storage = await mkdtemp(join(tmpdir(), "cuvo-staging-"));
  const port = await freePort();
  const args = [
    "dev", "--config", "wrangler.staging.jsonc", "--env-file", "/dev/null", "--local", "--ip", "127.0.0.1",
    "--port", String(port), "--persist-to", storage,
    "--var", "AUTH_PEPPER:01234567890123456789012345678901",
    "--var", "RESEND_API_KEY:fake-test-key",
    ...vars.flatMap(value => ["--var", value]),
  ];
  const server = spawn("./node_modules/.bin/wrangler", args, {
    env: { ...process.env, WRANGLER_SEND_METRICS: "false", CLOUDFLARE_LOAD_DEV_VARS_FROM_DOT_ENV: "false" },
    stdio: "ignore",
    detached: true,
  });
  const root = `http://127.0.0.1:${port}`;
  try {
    let ready = false;
    for (let attempt = 0; attempt < 100; attempt++) {
      if (server.exitCode !== null) throw new Error("Wrangler exited before starting");
      try {
        await fetch(root);
        ready = true;
        break;
      } catch {
        await delay(100);
      }
    }
    assert.ok(ready, "Wrangler did not start");
    await run(root);
  } finally {
    if (server.exitCode === null) {
      const stopped = new Promise(resolve => server.once("exit", resolve));
      process.kill(-server.pid, "SIGTERM");
      await stopped;
    }
    await rm(storage, { recursive: true, force: true });
  }
}

const requestCode = (root, email) => fetch(root + "/v1/auth/code", {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: JSON.stringify({ email }),
});

test("staging rejects missing configuration and exposes no room endpoints", { timeout: 30000 }, async () => {
  await withServer([], async root => {
    assert.equal((await requestCode(root, "allowed@example.com")).status, 503);
    assert.equal((await fetch(root + "/v1/rooms", { method: "POST" })).status, 404);
    assert.equal((await fetch(root + "/v1/auth/recovery/generate", { method: "POST" })).status, 403);
    assert.equal((await fetch(root + "/v1/auth/recovery/code", { method: "POST" })).status, 403);
    assert.equal((await fetch(root + "/v1/auth/recovery/verify", { method: "POST" })).status, 403);
  });
});

test("staging rejects requests for other email addresses", { timeout: 30000 }, async () => {
  await withServer(["AUTH_TEST_EMAIL:allowed@example.com"], async root => {
    const denied = await requestCode(root, "other@example.com");
    assert.equal(denied.status, 403);
    assert.equal((await denied.json()).error, "forbidden");
    assert.equal((await requestCode(root, "bad")).status, 400);
    assert.equal((await fetch(root + "/v1/auth/email/code", { method: "POST" })).status, 403);
    assert.equal((await fetch(root + "/v1/auth/email/verify", { method: "POST" })).status, 403);
    assert.equal((await fetch(root + "/v1/rooms", { method: "POST" })).status, 404);
    assert.equal((await fetch(root + "/v1/auth/recovery/generate", { method: "POST" })).status, 403);
    assert.equal((await fetch(root + "/v1/auth/recovery/code", { method: "POST" })).status, 403);
    assert.equal((await fetch(root + "/v1/auth/recovery/verify", { method: "POST" })).status, 403);
  });
});
