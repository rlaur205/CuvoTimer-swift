import rooms from "./index";

export { Room } from "./index";

export default {
  async fetch(request: Request, env: Parameters<typeof rooms.fetch>[1]): Promise<Response> {
    const path = new URL(request.url).pathname;
    if (path !== "/v1/rooms" && !path.startsWith("/v1/rooms/")) {
      return Response.json({ version: 1, error: "not_found" }, { status: 404 });
    }
    return rooms.fetch(request, env);
  },
} satisfies ExportedHandler<Parameters<typeof rooms.fetch>[1]>;
