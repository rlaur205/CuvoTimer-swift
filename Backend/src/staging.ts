import { handleAuth, type AuthEnv } from "./auth";

interface StagingEnv extends AuthEnv {
  AUTH_TEST_EMAIL?: string;
}

function error(code: string, status: number): Response {
  return Response.json({ error: code }, { status, headers: { "Cache-Control": "no-store" } });
}

export default {
  async fetch(request: Request, env: StagingEnv): Promise<Response> {
    const url = new URL(request.url);
    if (!url.pathname.startsWith("/v1/auth/")) return error("not_found", 404);
    if (url.pathname.startsWith("/v1/auth/email/") || url.pathname.startsWith("/v1/auth/recovery/")) return error("forbidden", 403);

    const allowedEmail = env.AUTH_TEST_EMAIL?.trim().toLowerCase();
    if (!allowedEmail || env.AUTH_MODE === "local") return error("auth_unavailable", 503);
    return handleAuth(request, env, allowedEmail);
  },
} satisfies ExportedHandler<StagingEnv>;
