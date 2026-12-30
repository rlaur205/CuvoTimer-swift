import { createRemoteJWKSet, jwtVerify, type JWTVerifyGetKey } from "jose";

export interface ProviderEnv {
  DB: D1Database;
  AUTH_PEPPER?: string;
  GOOGLE_CLIENT_IDS?: string;
  APPLE_CLIENT_IDS?: string;
}
type Provider = "google" | "apple";
interface User { id: string; email: string | null; username: string | null; linkedProviders: Provider[] }
interface UserRow { id: string; email: string | null; username: string | null; providers_csv: string | null }
interface VerifiedIdentity { sub: string; email: string | null; nonce: string }
const parseLinkedProviders = (csv: string | null | undefined): Provider[] =>
  (csv ? csv.split(",") : []).filter((p): p is Provider => p === "apple" || p === "google").sort();
const toUser = (row: UserRow): User => ({
  id: row.id,
  email: row.email,
  username: row.username,
  linkedProviders: parseLinkedProviders(row.providers_csv),
});
type VerifyIdentity = (provider: Provider, token: string, env: ProviderEnv) => Promise<VerifiedIdentity>;
const keys: Record<Provider, JWTVerifyGetKey> = {
  google: createRemoteJWKSet(new URL("https://www.googleapis.com/oauth2/v3/certs")),
  apple: createRemoteJWKSet(new URL("https://appleid.apple.com/auth/keys")),
};
const encoder = new TextEncoder();
const nowSeconds = () => Math.floor(Date.now() / 1000);
const reply = (data: unknown, status = 200) => Response.json(data, { status, headers: { "Cache-Control": "no-store" } });
const fail = (error: string, status: number) => reply({ error }, status);
const random = () => Array.from(crypto.getRandomValues(new Uint8Array(32)), b => b.toString(16).padStart(2, "0")).join("");
async function hash(pepper: string, text: string): Promise<string> {
  const key = await crypto.subtle.importKey("raw", encoder.encode(pepper), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const result = await crypto.subtle.sign("HMAC", key, encoder.encode(text));
  return Array.from(new Uint8Array(result), b => b.toString(16).padStart(2, "0")).join("");
}
async function parse(request: Request): Promise<Record<string, unknown> | null> {
  if (!request.body || Number(request.headers.get("content-length")) > 16384) return null;
  const reader = request.body.getReader();
  const decoder = new TextDecoder();
  let size = 0;
  let text = "";
  try {
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > 16384) { await reader.cancel(); return null; }
      text += decoder.decode(value, { stream: true });
    }
    const object: unknown = JSON.parse(text + decoder.decode());
    return object && typeof object === "object" && !Array.isArray(object) ? object as Record<string, unknown> : null;
  } catch { return null; }
}
export async function verifyProviderToken(provider: Provider, token: string, env: ProviderEnv, key: JWTVerifyGetKey = keys[provider]): Promise<VerifiedIdentity> {
  const raw = provider === "apple" ? env.APPLE_CLIENT_IDS : env.GOOGLE_CLIENT_IDS;
  const audiences = raw?.split(",").map(value => value.trim()).filter(Boolean) ?? [];
  if (!audiences.length) throw new Error("provider unavailable");
  const { payload } = await jwtVerify(token, key, {
    algorithms: ["RS256"], audience: audiences,
    issuer: provider === "apple" ? "https://appleid.apple.com" : ["https://accounts.google.com", "accounts.google.com"],
    requiredClaims: ["exp", "iat", "sub", "nonce"], clockTolerance: 30,
  });
  if (typeof payload.sub !== "string" || !payload.sub || payload.sub.length > 255 || typeof payload.nonce !== "string") throw new Error("invalid identity");
  const email = typeof payload.email === "string" && payload.email.length <= 254 && (payload.email_verified === true || payload.email_verified === "true") ? payload.email : null;
  return { sub: payload.sub, nonce: payload.nonce, email };
}
async function activeSession(request: Request, env: ProviderEnv, pepper: string): Promise<{ user: User; tokenHash: string } | null> {
  const token = request.headers.get("Authorization")?.match(/^Bearer ([0-9a-f]{64})$/)?.[1];
  if (!token) return null;
  const tokenHash = await hash(pepper, `session:${token}`);
  const row = await env.DB.prepare(`SELECT u.id, u.username,
      CASE WHEN u.email LIKE '%@identity.invalid' THEN
        (SELECT p.email FROM provider_identities p WHERE p.user_id = u.id AND p.email IS NOT NULL ORDER BY p.created_at LIMIT 1)
        ELSE u.email END AS email,
      (SELECT group_concat(DISTINCT p.provider) FROM provider_identities p WHERE p.user_id = u.id) AS providers_csv
    FROM auth_sessions s JOIN users u ON u.id = s.user_id WHERE s.token_hash = ? AND s.expires_at > ?`)
    .bind(tokenHash, nowSeconds()).first<UserRow>();
  return row ? { user: toUser(row), tokenHash } : null;
}

export async function handleProviderAuth(request: Request, env: ProviderEnv, verify: VerifyIdentity = verifyProviderToken): Promise<Response> {
  const path = new URL(request.url).pathname;
  if (typeof env.AUTH_PEPPER !== "string" || env.AUTH_PEPPER.length < 32) return fail("auth_unavailable", 503);
  const pepper = env.AUTH_PEPPER;
  const now = nowSeconds();
  if (path === "/v1/auth/challenge" && request.method === "POST") {
    const data = await parse(request);
    const provider = data?.provider;
    const purpose = data?.purpose;
    if ((provider !== "google" && provider !== "apple") || (purpose !== "signin" && purpose !== "link")) return fail("invalid_request", 400);
    if (!(provider === "apple" ? env.APPLE_CLIENT_IDS : env.GOOGLE_CLIENT_IDS)?.trim()) return fail("provider_unavailable", 503);
    const active = purpose === "link" ? await activeSession(request, env, pepper) : null;
    if (purpose === "link" && !active) return fail("unauthorized", 401);
    const nonce = random();
    const id = crypto.randomUUID();
    const nonceHash = await hash(pepper, `provider-nonce:${nonce}`);
    const ipHash = await hash(pepper, `provider-ip:${request.headers.get("cf-connecting-ip") ?? "unknown"}`);
    if (crypto.getRandomValues(new Uint8Array(1))[0] < 16) {
      await env.DB.prepare("DELETE FROM provider_challenges WHERE id IN (SELECT id FROM provider_challenges WHERE created_at < ? LIMIT 100)")
        .bind(now - 3600).run();
    }
    const inserted = await env.DB.prepare(`INSERT INTO provider_challenges (id,provider,nonce_hash,ip_hash,session_hash,created_at,expires_at)
      SELECT ?,?,?,?,?,?,? WHERE (SELECT COUNT(*) FROM provider_challenges WHERE ip_hash = ? AND created_at > ?) < 60`)
      .bind(id, provider, nonceHash, ipHash, active?.tokenHash ?? null, now, now + 300, ipHash, now - 3600).run();
    if (!inserted.meta.changes) return fail("rate_limited", 429);
    return reply({ challengeId: id, nonce });
  }
  if (["/v1/auth/provider", "/v1/auth/link"].includes(path) && request.method === "POST") {
    const data = await parse(request);
    const provider = data?.provider;
    const challengeId = data?.challengeId;
    const idToken = data?.idToken;
    if ((provider !== "google" && provider !== "apple") || typeof challengeId !== "string" || !/^[0-9a-f-]{36}$/.test(challengeId)
      || typeof idToken !== "string" || idToken.length > 12000) return fail("invalid_request", 400);
    const active = path.endsWith("/link") ? await activeSession(request, env, pepper) : null;
    if (path.endsWith("/link") && !active) return fail("unauthorized", 401);
    let identity: VerifiedIdentity;
    try { identity = await verify(provider, idToken, env); }
    catch { return fail("invalid_identity", 401); }
    const nonceHash = await hash(pepper, `provider-nonce:${identity.nonce}`);
    const challenge = await env.DB.prepare(`UPDATE provider_challenges SET consumed_at = ?
      WHERE id = ? AND provider = ? AND nonce_hash = ? AND consumed_at IS NULL AND expires_at > ?
      AND ((session_hash IS NULL AND ? IS NULL) OR session_hash = ?) RETURNING id`)
      .bind(now, challengeId, provider, nonceHash, now, active?.tokenHash ?? null, active?.tokenHash ?? null).first();
    if (!challenge) return fail("invalid_challenge", 401);
    if (active) {
      const inserted = await env.DB.prepare(`INSERT OR IGNORE INTO provider_identities (provider,subject,user_id,email,created_at)
        SELECT ?,?,?,?,? WHERE EXISTS (SELECT 1 FROM auth_sessions WHERE token_hash = ? AND user_id = ? AND expires_at > ?)
        AND NOT EXISTS (SELECT 1 FROM provider_identities WHERE user_id = ? AND provider = ?)`)
        .bind(provider, identity.sub, active.user.id, identity.email, now, active.tokenHash, active.user.id, now, active.user.id, provider).run();
      if (!inserted.meta.changes) {
        const existingForUser = await env.DB.prepare("SELECT subject FROM provider_identities WHERE user_id = ? AND provider = ? LIMIT 1")
          .bind(active.user.id, provider).first<{ subject: string }>();
        if (existingForUser) {
          if (existingForUser.subject !== identity.sub) return fail("provider_already_linked", 409);
          const refreshed = await activeSession(request, env, pepper);
          return reply({ user: refreshed?.user ?? active.user });
        }
        const owner = await env.DB.prepare("SELECT user_id FROM provider_identities WHERE provider = ? AND subject = ?")
          .bind(provider, identity.sub).first<{ user_id: string }>();
        if (owner && owner.user_id !== active.user.id) return fail("identity_in_use", 409);
        return fail("unauthorized", 401);
      }
      const refreshed = await activeSession(request, env, pepper);
      return reply({
        user: refreshed?.user ?? {
          ...active.user,
          linkedProviders: Array.from(new Set([...active.user.linkedProviders, provider])).sort(),
        },
      });
    }
    const newUser = crypto.randomUUID();
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO users (id,email,created_at) SELECT ?,?,? WHERE NOT EXISTS
        (SELECT 1 FROM provider_identities WHERE provider = ? AND subject = ?)`)
        .bind(newUser, `${newUser}@identity.invalid`, now, provider, identity.sub),
      env.DB.prepare(`INSERT OR IGNORE INTO provider_identities (provider,subject,user_id,email,created_at)
        SELECT ?,?,?,?,? WHERE EXISTS (SELECT 1 FROM users WHERE id = ?)`)
        .bind(provider, identity.sub, newUser, identity.email, now, newUser),
    ]);
    const owner = await env.DB.prepare("SELECT user_id FROM provider_identities WHERE provider = ? AND subject = ?")
      .bind(provider, identity.sub).first<{ user_id: string }>();
    if (!owner) return fail("auth_unavailable", 503);
    const token = random();
    const tokenHash = await hash(pepper, `session:${token}`);
    await env.DB.prepare("INSERT INTO auth_sessions (token_hash,user_id,created_at,expires_at) VALUES (?,?,?,?)")
      .bind(tokenHash, owner.user_id, now, now + 30 * 86400).run();
    const sessionRequest = new Request(request.url, { headers: { Authorization: `Bearer ${token}` } });
    const session = await activeSession(sessionRequest, env, pepper);
    if (!session) return fail("auth_unavailable", 503);
    return reply({ token, user: session.user });
  }
  if (["/v1/auth/me", "/v1/auth/profile", "/v1/auth/logout"].includes(path)) {
    const active = await activeSession(request, env, pepper);
    if (!active) return fail("unauthorized", 401);
    if (path.endsWith("/me") && request.method === "GET") return reply({ user: active.user });
    if (path.endsWith("/profile") && request.method === "PATCH") {
      const data = await parse(request);
      const username = typeof data?.username === "string" ? data.username.trim() : "";
      if (!username || Array.from(username).length > 30 || /[\u0000-\u001f\u007f]/.test(username)) return fail("invalid_username", 400);
      await env.DB.prepare("UPDATE users SET username = ? WHERE id = ?").bind(username, active.user.id).run();
      return reply({ user: { ...active.user, username } });
    }
    if (path.endsWith("/logout") && request.method === "POST") {
      await env.DB.prepare("DELETE FROM auth_sessions WHERE token_hash = ?").bind(active.tokenHash).run();
      return new Response(null, { status: 204, headers: { "Cache-Control": "no-store" } });
    }
  }
  return fail("not_found", 404);
}
