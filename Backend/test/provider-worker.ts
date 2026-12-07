import { createLocalJWKSet, type JSONWebKeySet } from "jose";
import { handleProviderAuth, verifyProviderToken, type ProviderEnv } from "../src/provider-auth";
import { handleAuth } from "../src/auth";

interface TestEnv extends ProviderEnv { TEST_JWKS: string }
export default {
  async fetch(request: Request, env: TestEnv): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname.startsWith("/legacy/")) {
      url.pathname = url.pathname.replace("/legacy/", "/v1/auth/");
      return handleAuth(new Request(url, request), { ...env, AUTH_MODE: "local" });
    }
    const key = createLocalJWKSet(JSON.parse(env.TEST_JWKS) as JSONWebKeySet);
    return handleProviderAuth(request, env, (provider, token, settings) => verifyProviderToken(provider, token, settings, key));
  },
} satisfies ExportedHandler<TestEnv>;
