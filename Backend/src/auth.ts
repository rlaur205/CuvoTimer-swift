export interface AuthEnv {
  DB: D1Database;
  AUTH_MODE?: string;
  AUTH_PEPPER?: string;
  RESEND_API_KEY?: string;
  AUTH_FROM?: string;
}
interface User { id: string; email: string; username: string | null }
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
function failure(error: string, status: number): Response {
  return Response.json({ error }, { status, headers: { "Cache-Control": "no-store" } });
}
function success(value: unknown): Response {
  return Response.json(value, { headers: { "Cache-Control": "no-store" } });
}
async function hmac(key: string, value: string): Promise<string> {
  const encoder = new TextEncoder();
  const cryptoKey = await crypto.subtle.importKey("raw", encoder.encode(key), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const signature = await crypto.subtle.sign("HMAC", cryptoKey, encoder.encode(value));
  return Array.from(new Uint8Array(signature), byte => byte.toString(16).padStart(2, "0")).join("");
}
function randomToken(): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(32)), byte => byte.toString(16).padStart(2, "0")).join("");
}
function randomCode(): string {
  const value = new Uint32Array(1);
  do { crypto.getRandomValues(value); } while (value[0] >= 4_294_000_000);
  return String(value[0] % 1_000_000).padStart(6, "0");
}
async function body(request: Request): Promise<Record<string, unknown> | null> {
  if (Number(request.headers.get("content-length")) > 4096) return null;
  if (!request.body) return null;
  try {
    const reader = request.body.getReader();
    const decoder = new TextDecoder();
    let text = "";
    let size = 0;
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > 4096) {
        await reader.cancel();
        return null;
      }
      text += decoder.decode(value, { stream: true });
    }
    text += decoder.decode();
    const value: unknown = JSON.parse(text);
    return value && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : null;
  } catch { return null; }
}
async function session(request: Request, env: AuthEnv, pepper: string): Promise<{ user: User; tokenHash: string } | null> {
  const token = request.headers.get("Authorization")?.match(/^Bearer ([0-9a-f]{64})$/)?.[1];
  if (!token) return null;
  const tokenHash = await hmac(pepper, `session:${token}`);
  const user = await env.DB.prepare(`SELECT u.id, u.email, u.username FROM auth_sessions s
    JOIN users u ON u.id = s.user_id WHERE s.token_hash = ? AND s.expires_at > ?`)
    .bind(tokenHash, Math.floor(Date.now() / 1000)).first<User>();
  return user ? { user, tokenHash } : null;
}

async function sendCode(env: AuthEnv, email: string, code: string, subject: string): Promise<boolean> {
  try {
    const sent = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from: env.AUTH_FROM, to: [email], subject, text: `Your CuvoTimer code is ${code}. It expires in 10 minutes.` }),
    });
    return sent.ok;
  } catch { return false; }
}
export async function handleAuth(request: Request, env: AuthEnv, allowedEmail?: string): Promise<Response> {
  const url = new URL(request.url);
  const local = env.AUTH_MODE === "local" && ["localhost", "127.0.0.1", "::1"].includes(url.hostname);
  const pepper = env.AUTH_PEPPER;
  if (!pepper || (!local && (pepper.length < 32 || !env.RESEND_API_KEY || !env.AUTH_FROM)) || (env.AUTH_MODE === "local" && !local)) {
    return failure("auth_unavailable", 503);
  }
  const now = Math.floor(Date.now() / 1000);
  if (url.pathname === "/v1/auth/code" && request.method === "POST") {
    const data = await body(request);
    const email = typeof data?.email === "string" ? data.email.trim().toLowerCase() : "";
    if (email.length > 254 || !emailPattern.test(email)) return failure("invalid_email", 400);
    if (allowedEmail !== undefined && email !== allowedEmail) return failure("forbidden", 403);
    if (crypto.getRandomValues(new Uint8Array(1))[0] < 16) {
      await env.DB.batch([
        env.DB.prepare("DELETE FROM auth_challenges WHERE id IN (SELECT id FROM auth_challenges WHERE created_at < ? LIMIT 100)").bind(now - 3600),
        env.DB.prepare("DELETE FROM email_change_challenges WHERE id IN (SELECT id FROM email_change_challenges WHERE created_at < ? LIMIT 100)").bind(now - 3600),
        env.DB.prepare("DELETE FROM auth_sessions WHERE token_hash IN (SELECT token_hash FROM auth_sessions WHERE expires_at < ? LIMIT 100)").bind(now),
      ]);
    }
    const ip = request.headers.get("cf-connecting-ip") ?? (local ? "local" : "unknown");
    const ipHash = await hmac(pepper, `ip:${ip}`);
    const code = randomCode();
    const challengeId = crypto.randomUUID();
    const codeHash = await hmac(pepper, `code:${challengeId}:${code}`);
    const created = await env.DB.prepare(`INSERT INTO auth_challenges (id,email,ip_hash,code_hash,created_at,expires_at)
      SELECT ?,?,?,?,?,? WHERE
      (SELECT COUNT(*) FROM auth_challenges WHERE email = ? AND created_at > ?) < 3 AND
      (SELECT COUNT(*) FROM auth_challenges WHERE ip_hash = ? AND created_at > ?) < 20 AND
      NOT EXISTS (SELECT 1 FROM auth_challenges WHERE email = ? AND created_at > ?)`)
      .bind(challengeId, email, ipHash, codeHash, now, now + 600, email, now - 3600, ipHash, now - 3600, email, now - 60).run();
    if (!created.meta.changes) return failure("rate_limited", 429);
    if (!local && !(await sendCode(env, email, code, "CuvoTimer sign-in code"))) return failure("delivery_failed", 503);
    return success(local ? { challengeId, debugCode: code } : { challengeId });
  }
  if (url.pathname === "/v1/auth/verify" && request.method === "POST") {
    const data = await body(request);
    const challengeId = typeof data?.challengeId === "string" ? data.challengeId : "";
    const code = typeof data?.code === "string" ? data.code : "";
    if (!/^[0-9a-f-]{36}$/.test(challengeId) || !/^\d{6}$/.test(code)) return failure("invalid_code", 400);
    const codeHash = await hmac(pepper, `code:${challengeId}:${code}`);
    const challenge = await env.DB.prepare(`UPDATE auth_challenges SET attempts = attempts + 1,
      consumed_at = CASE WHEN code_hash = ? THEN ? ELSE NULL END
      WHERE id = ? AND consumed_at IS NULL AND expires_at > ? AND attempts < 5
      RETURNING email, consumed_at`)
      .bind(codeHash, now, challengeId, now).first<{ email: string; consumed_at: number | null }>();
    if (!challenge?.consumed_at) return failure("invalid_code", 400);
    await env.DB.prepare("INSERT INTO users (id,email,created_at) VALUES (?,?,?) ON CONFLICT(email) DO NOTHING")
      .bind(crypto.randomUUID(), challenge.email, now).run();
    const user = await env.DB.prepare("SELECT id,email,username FROM users WHERE email = ?").bind(challenge.email).first<User>();
    if (!user) return failure("auth_unavailable", 503);
    const token = randomToken();
    const tokenHash = await hmac(pepper, `session:${token}`);
    await env.DB.prepare("INSERT INTO auth_sessions (token_hash,user_id,created_at,expires_at) VALUES (?,?,?,?)")
      .bind(tokenHash, user.id, now, now + 30 * 86400).run();
    return success({ token, user });
  }
  if (["/v1/auth/email/code", "/v1/auth/email/verify"].includes(url.pathname) && request.method === "POST") {
    const active = await session(request, env, pepper);
    if (!active) return failure("unauthorized", 401);
    const data = await body(request);
    if (url.pathname === "/v1/auth/email/code") {
      const email = typeof data?.email === "string" ? data.email.trim().toLowerCase() : "";
      if (email.length > 254 || !emailPattern.test(email)) return failure("invalid_email", 400);
      if (email === active.user.email) return failure("email_unchanged", 400);
      if (crypto.getRandomValues(new Uint8Array(1))[0] < 16) {
        await env.DB.prepare("DELETE FROM email_change_challenges WHERE id IN (SELECT id FROM email_change_challenges WHERE created_at < ? LIMIT 100)").bind(now - 3600).run();
      }
      const ip = request.headers.get("cf-connecting-ip") ?? (local ? "local" : "unknown");
      const ipHash = await hmac(pepper, `ip:${ip}`);
      const code = randomCode();
      const challengeId = crypto.randomUUID();
      const codeHash = await hmac(pepper, `email-change:${challengeId}:${code}`);
      const created = await env.DB.prepare(`INSERT INTO email_change_challenges
        (id,user_id,original_email,email,ip_hash,code_hash,created_at,expires_at)
        SELECT ?,?,?,?,?,?,?,? WHERE
        (SELECT COUNT(*) FROM email_change_challenges WHERE user_id = ? AND created_at > ?) < 3 AND
        (SELECT COUNT(*) FROM email_change_challenges WHERE email = ? AND created_at > ?) < 3 AND
        (SELECT COUNT(*) FROM email_change_challenges WHERE ip_hash = ? AND created_at > ?) < 20 AND
        NOT EXISTS (SELECT 1 FROM email_change_challenges WHERE user_id = ? AND created_at > ?)`)
        .bind(challengeId, active.user.id, active.user.email, email, ipHash, codeHash, now, now + 600,
          active.user.id, now - 3600, email, now - 3600, ipHash, now - 3600, active.user.id, now - 60).run();
      if (!created.meta.changes) return failure("rate_limited", 429);
      if (!local && !(await sendCode(env, email, code, "Confirm your CuvoTimer email change"))) return failure("delivery_failed", 503);
      return success(local ? { challengeId, debugCode: code } : { challengeId });
    }

    const challengeId = typeof data?.challengeId === "string" ? data.challengeId : "";
    const code = typeof data?.code === "string" ? data.code : "";
    if (!/^[0-9a-f-]{36}$/.test(challengeId) || !/^\d{6}$/.test(code)) return failure("invalid_code", 400);
    const codeHash = await hmac(pepper, `email-change:${challengeId}:${code}`);
    const verificationId = crypto.randomUUID();
    // D1 batch statements execute in one transaction, so a code can change an account only once.
    const results = await env.DB.batch([
      env.DB.prepare(`UPDATE email_change_challenges SET attempts = attempts + 1, verification_id = ?
        WHERE id = ? AND user_id = ? AND consumed_at IS NULL AND expires_at > ? AND attempts < 5
          AND EXISTS (SELECT 1 FROM auth_sessions WHERE token_hash = ? AND user_id = ? AND expires_at > ?)`)
        .bind(verificationId, challengeId, active.user.id, now, active.tokenHash, active.user.id, now),
      env.DB.prepare(`UPDATE users SET email = (SELECT email FROM email_change_challenges WHERE id = ?)
        WHERE id = ? AND EXISTS (SELECT 1 FROM email_change_challenges c
          WHERE c.id = ? AND c.user_id = users.id AND c.original_email = users.email
          AND c.consumed_at IS NULL AND c.expires_at > ? AND c.verification_id = ? AND c.code_hash = ?
          AND NOT EXISTS (SELECT 1 FROM users other WHERE other.email = c.email))`)
        .bind(challengeId, active.user.id, challengeId, now, verificationId, codeHash),
      env.DB.prepare(`UPDATE email_change_challenges SET consumed_at = ?
        WHERE id = ? AND user_id = ? AND consumed_at IS NULL AND expires_at > ? AND verification_id = ?
          AND code_hash = ? AND EXISTS (SELECT 1 FROM auth_sessions WHERE token_hash = ? AND user_id = ? AND expires_at > ?)`)
        .bind(now, challengeId, active.user.id, now, verificationId, codeHash, active.tokenHash, active.user.id, now),
    ]);
    if (!results[0].meta.changes || !results[2].meta.changes) return failure("invalid_code", 400);
    if (!results[1].meta.changes) {
      const challenge = await env.DB.prepare("SELECT email FROM email_change_challenges WHERE id = ? AND user_id = ?")
        .bind(challengeId, active.user.id).first<{ email: string }>();
      const taken = challenge && await env.DB.prepare("SELECT id FROM users WHERE email = ? AND id != ?")
        .bind(challenge.email, active.user.id).first();
      return failure(taken ? "email_in_use" : "invalid_code", 400);
    }
    const user = await env.DB.prepare("SELECT id,email,username FROM users WHERE id = ?").bind(active.user.id).first<User>();
    if (!user) return failure("auth_unavailable", 503);
    return success({ user });
  }
  if (url.pathname === "/v1/auth/recovery/generate" && request.method === "POST") {
    const active = await session(request, env, pepper);
    if (!active) return failure("unauthorized", 401);
    const value = Array.from(crypto.getRandomValues(new Uint8Array(16)), byte => byte.toString(16).padStart(2, "0")).join("");
    const recoveryCode = value.toUpperCase().match(/.{4}/g)!.join("-");
    const codeHash = await hmac(pepper, `recovery:${value}`);
    const saved = await env.DB.prepare(`INSERT INTO recovery_codes (user_id, code_hash, created_at)
      SELECT ?, ?, ? WHERE EXISTS
      (SELECT 1 FROM auth_sessions WHERE token_hash = ? AND user_id = ? AND expires_at > ?)
      ON CONFLICT(user_id) DO UPDATE SET code_hash = excluded.code_hash, created_at = excluded.created_at`)
      .bind(active.user.id, codeHash, now, active.tokenHash, active.user.id, now).run();
    if (!saved.meta.changes) return failure("unauthorized", 401);
    return success({ recoveryCode });
  }

  if (url.pathname === "/v1/auth/recovery/code" && request.method === "POST") {
    const data = await body(request);
    const supplied = typeof data?.recoveryCode === "string" ? data.recoveryCode.replace(/[\s-]/g, "").toLowerCase() : "";
    const email = typeof data?.email === "string" ? data.email.trim().toLowerCase() : "";
    if (email.length > 254 || !emailPattern.test(email)) return failure("invalid_email", 400);
    const ip = request.headers.get("cf-connecting-ip") ?? (local ? "local" : "unknown");
    const ipHash = await hmac(pepper, `ip:${ip}`);
    const recoveryHash = await hmac(pepper, `recovery:${supplied}`);
    if (crypto.getRandomValues(new Uint8Array(1))[0] < 16) {
      await env.DB.batch([
        env.DB.prepare("DELETE FROM recovery_requests WHERE id IN (SELECT id FROM recovery_requests WHERE created_at < ? LIMIT 100)").bind(now - 3600),
        env.DB.prepare("DELETE FROM recovery_challenges WHERE id IN (SELECT id FROM recovery_challenges WHERE created_at < ? LIMIT 100)").bind(now - 3600),
      ]);
    }
    const requestId = crypto.randomUUID();
    const recorded = await env.DB.prepare(`INSERT INTO recovery_requests (id, ip_hash, email, code_hash, created_at)
      SELECT ?, ?, ?, ?, ? WHERE
      (SELECT COUNT(*) FROM recovery_requests WHERE ip_hash = ? AND created_at > ?) < 20 AND
      (SELECT COUNT(*) FROM recovery_requests WHERE email = ? AND created_at > ?) < 3 AND
      (SELECT COUNT(*) FROM recovery_requests WHERE code_hash = ? AND created_at > ?) < 3`)
      .bind(requestId, ipHash, email, recoveryHash, now, ipHash, now - 3600,
        email, now - 3600, recoveryHash, now - 3600).run();
    if (!recorded.meta.changes) return failure("rate_limited", 429);
    if (!/^[0-9a-f]{32}$/.test(supplied)) return failure("invalid_recovery_code", 400);
    const owner = await env.DB.prepare(`SELECT u.id, u.email FROM recovery_codes r
      JOIN users u ON u.id = r.user_id WHERE r.code_hash = ?`)
      .bind(recoveryHash).first<{ id: string; email: string }>();
    if (!owner) return failure("invalid_recovery_code", 400);
    if (email === owner.email) return failure("email_unchanged", 400);
    const code = randomCode();
    const challengeId = crypto.randomUUID();
    const codeHash = await hmac(pepper, `recovery-otp:${challengeId}:${code}`);
    const created = await env.DB.prepare(`INSERT INTO recovery_challenges
      (id, user_id, original_email, email, recovery_hash, code_hash, created_at, expires_at)
      SELECT ?, ?, ?, ?, ?, ?, ?, ?
      WHERE EXISTS (SELECT 1 FROM recovery_codes WHERE user_id = ? AND code_hash = ?)
      AND EXISTS (SELECT 1 FROM users WHERE id = ? AND email = ?)`)
      .bind(challengeId, owner.id, owner.email, email, recoveryHash, codeHash, now, now + 600,
        owner.id, recoveryHash, owner.id, owner.email).run();
    if (!created.meta.changes) return failure("invalid_recovery_code", 400);
    if (!local && !(await sendCode(env, email, code, "Recover your CuvoTimer account"))) return failure("delivery_failed", 503);
    return success(local ? { challengeId, debugCode: code } : { challengeId });
  }

  if (url.pathname === "/v1/auth/recovery/verify" && request.method === "POST") {
    const data = await body(request);
    const challengeId = typeof data?.challengeId === "string" ? data.challengeId : "";
    const code = typeof data?.code === "string" ? data.code : "";
    if (!/^[0-9a-f-]{36}$/.test(challengeId) || !/^\d{6}$/.test(code)) return failure("invalid_code", 400);
    const codeHash = await hmac(pepper, `recovery-otp:${challengeId}:${code}`);
    const verificationId = crypto.randomUUID();
    const token = randomToken();
    const tokenHash = await hmac(pepper, `session:${token}`);
    // D1 executes this batch in one transaction and only marks a successful update.
    const results = await env.DB.batch([
      env.DB.prepare(`UPDATE recovery_challenges SET attempts = attempts + 1, verification_id = ?
        WHERE id = ? AND consumed_at IS NULL AND expires_at > ? AND attempts < 5
        AND EXISTS (SELECT 1 FROM recovery_codes r WHERE r.user_id = recovery_challenges.user_id
          AND r.code_hash = recovery_challenges.recovery_hash)
        AND EXISTS (SELECT 1 FROM users u WHERE u.id = recovery_challenges.user_id
          AND u.email = recovery_challenges.original_email)`).bind(verificationId, challengeId, now),
      env.DB.prepare(`UPDATE users SET email = (SELECT email FROM recovery_challenges WHERE id = ?)
        WHERE EXISTS (SELECT 1 FROM recovery_challenges c WHERE c.id = ? AND c.user_id = users.id
          AND c.verification_id = ? AND c.code_hash = ? AND c.consumed_at IS NULL
          AND c.original_email = users.email AND c.email != users.email
          AND EXISTS (SELECT 1 FROM recovery_codes r WHERE r.user_id = users.id AND r.code_hash = c.recovery_hash)
          AND NOT EXISTS (SELECT 1 FROM users other WHERE other.email = c.email))`)
        .bind(challengeId, challengeId, verificationId, codeHash),
      env.DB.prepare(`UPDATE recovery_challenges SET consumed_at = ?
        WHERE id = ? AND verification_id = ? AND code_hash = ? AND consumed_at IS NULL AND expires_at > ?
          AND email != original_email
          AND EXISTS (SELECT 1 FROM users u WHERE u.id = recovery_challenges.user_id AND u.email = recovery_challenges.email)
          AND EXISTS (SELECT 1 FROM recovery_codes r WHERE r.user_id = recovery_challenges.user_id AND r.code_hash = recovery_challenges.recovery_hash)`)
        .bind(now, challengeId, verificationId, codeHash, now),
      env.DB.prepare(`DELETE FROM recovery_codes WHERE user_id = (SELECT user_id FROM recovery_challenges
        WHERE id = ? AND verification_id = ? AND consumed_at = ?) AND code_hash = (SELECT recovery_hash FROM recovery_challenges WHERE id = ?)`)
        .bind(challengeId, verificationId, now, challengeId),
      env.DB.prepare(`DELETE FROM auth_sessions WHERE user_id = (SELECT user_id FROM recovery_challenges
        WHERE id = ? AND verification_id = ? AND consumed_at = ?)`)
        .bind(challengeId, verificationId, now),
      env.DB.prepare(`INSERT INTO auth_sessions (token_hash, user_id, created_at, expires_at)
        SELECT ?, user_id, ?, ? FROM recovery_challenges WHERE id = ? AND verification_id = ? AND consumed_at = ?`)
        .bind(tokenHash, now, now + 30 * 86400, challengeId, verificationId, now),
    ]);
    if (!results[0].meta.changes) return failure("invalid_code", 400);
    if (!results[2].meta.changes) {
      const challenge = await env.DB.prepare(`SELECT c.email FROM recovery_challenges c
        WHERE c.id = ? AND c.verification_id = ? AND c.code_hash = ?`)
        .bind(challengeId, verificationId, codeHash).first<{ email: string }>();
      if (challenge && await env.DB.prepare("SELECT id FROM users WHERE email = ?").bind(challenge.email).first()) {
        return failure("email_in_use", 400);
      }
      return failure("invalid_code", 400);
    }
    const user = await env.DB.prepare(`SELECT u.id, u.email, u.username FROM users u
      JOIN auth_sessions s ON s.user_id = u.id WHERE s.token_hash = ?`).bind(tokenHash).first<User>();
    if (!user) return failure("auth_unavailable", 503);
    return success({ token, user });
  }

  if (["/v1/auth/me", "/v1/auth/profile", "/v1/auth/logout"].includes(url.pathname)) {
    const active = await session(request, env, pepper);
    if (!active) return failure("unauthorized", 401);
    if (url.pathname === "/v1/auth/me" && request.method === "GET") return success({ user: active.user });
    if (url.pathname === "/v1/auth/profile" && request.method === "PATCH") {
      const data = await body(request);
      const username = typeof data?.username === "string" ? data.username.trim() : "";
      if (!username || Array.from(username).length > 30 || /[\u0000-\u001f\u007f]/.test(username)) return failure("invalid_username", 400);
      await env.DB.prepare("UPDATE users SET username = ? WHERE id = ?").bind(username, active.user.id).run();
      return success({ user: { ...active.user, username } });
    }
    if (url.pathname === "/v1/auth/logout" && request.method === "POST") {
      await env.DB.prepare("DELETE FROM auth_sessions WHERE token_hash = ?").bind(active.tokenHash).run();
      return new Response(null, { status: 204, headers: { "Cache-Control": "no-store" } });
    }
  }
  return failure("not_found", 404);
}
