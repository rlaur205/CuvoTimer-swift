import { handleProviderAuth, type ProviderEnv } from "./provider-auth";

export default {
  async fetch(request: Request, env: ProviderEnv): Promise<Response> {
    const url = new URL(request.url);
    if (!url.pathname.startsWith("/v1/auth/")) {
      return Response.json({ error: "not_found" }, { status: 404, headers: { "Cache-Control": "no-store" } });
    }

    return handleProviderAuth(request, env);
  },
} satisfies ExportedHandler<ProviderEnv>;
