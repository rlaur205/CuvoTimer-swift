import { DurableObject } from "cloudflare:workers";
import { handleAuth, type AuthEnv } from "./auth";

interface Env extends AuthEnv {
  ROOMS: DurableObjectNamespace<Room>;
}

interface Participant {
  id: string;
  name: string;
  role: "host" | "guest";
  authenticated?: boolean;
}

interface RoundPlayer {
  id: string;
  name: string;
  role: "host" | "guest";
  status: "ready" | "inspecting" | "solving" | "finished";
  milliseconds: number | null;
}

interface PlayerStats {
  solveCount: number;
  validCount: number;
  totalMilliseconds: string;
  lastMilliseconds: number | null;
  lastIsDnf: boolean;
  recentResults?: { roundNumber: number; milliseconds: number | null; category?: string }[];
  points?: number;
  lastWinRound?: number;
  categories?: Record<string, PlayerStats>;
}

type RoomStats = Record<string, PlayerStats>;

function emptyStats(): PlayerStats {
  return { solveCount: 0, validCount: 0, totalMilliseconds: "0", lastMilliseconds: null, lastIsDnf: false, recentResults: [] };
}

function recordResult(stats: PlayerStats, milliseconds: number | null, roundNumber: number, category = "3x3"): PlayerStats {
  return {
    solveCount: stats.solveCount + 1,
    validCount: stats.validCount + (milliseconds === null ? 0 : 1),
    totalMilliseconds: (BigInt(stats.totalMilliseconds) + BigInt(milliseconds ?? 0)).toString(),
    lastMilliseconds: milliseconds,
    lastIsDnf: milliseconds === null,
    recentResults: [{ roundNumber, milliseconds, ...(category === "3x3" ? {} : { category }) }, ...(stats.recentResults ?? [])].slice(0, 5),
    points: stats.points ?? 0,
    lastWinRound: stats.lastWinRound,
    categories: stats.categories,
  };
}

function awardRound(round: Round, stats: RoomStats): boolean {
  const players = round.players ?? [];
  if (round.pointsAwarded || players.length === 0 || players.some(player => player.status !== "finished")) return false;
  const valid = players.filter(player => player.milliseconds !== null);
  const best = valid.reduce((minimum, player) => Math.min(minimum, Math.floor(player.milliseconds! / 10)), Infinity);
  for (const player of valid) {
    if (Math.floor(player.milliseconds! / 10) !== best) continue;
    const summary = playerStats(player, stats, round.number ?? 1, round.category ?? "3x3");
    savePlayerStats(stats, player.id, round.category ?? "3x3", { ...summary, points: (summary.points ?? 0) + 1, lastWinRound: round.number ?? 1 });
  }
  round.pointsAwarded = true;
  round.lastScoredRound = round.number ?? 1;
  return true;
}

function playerStats(player: RoundPlayer, stats: RoomStats, roundNumber: number, category = "3x3"): PlayerStats {
  const saved = stats[player.id];
  if (category !== "3x3") {
    const categoryStats = saved?.categories?.[category] ?? emptyStats();
    return { ...categoryStats, points: saved?.points ?? 0, lastWinRound: saved?.lastWinRound };
  }
  if (saved) return saved;
  // Finished rounds saved before statistics were introduced already contain one result.
  if (player.status === "finished" && player.milliseconds !== null) {
    return recordResult(emptyStats(), player.milliseconds, roundNumber);
  }
  return emptyStats();
}

function savePlayerStats(stats: RoomStats, id: string, category: string, value: PlayerStats): void {
  if (category === "3x3") {
    stats[id] = value;
    return;
  }
  const saved = stats[id] ?? emptyStats();
  const { categories: _categories, points: _points, lastWinRound: _lastWinRound, ...categoryStats } = value;
  stats[id] = { ...saved, points: value.points, lastWinRound: value.lastWinRound,
    categories: { ...saved.categories, [category]: categoryStats } };
}

function roundWithStats(round: Round, stats: RoomStats) {
  return {
    ...round,
    number: round.number ?? 1,
    category: round.category ?? "3x3",
    inspection: round.inspection ?? false,
    lastScoredRound: round.lastScoredRound ?? null,
    players: (round.players ?? []).map(player => {
      const summary = playerStats(player, stats, round.number ?? 1, round.category ?? "3x3");
      const count = BigInt(summary.validCount);
      const averageMilliseconds = count === 0n ? null
        : Number((BigInt(summary.totalMilliseconds) + count / 2n) / count);
      return { ...player, solveCount: summary.solveCount, averageMilliseconds,
        lastMilliseconds: summary.lastMilliseconds, lastIsDnf: summary.lastIsDnf,
        recentResults: summary.recentResults, points: summary.points ?? 0,
        lastWinRound: summary.lastWinRound ?? null };
    }),
  };
}

interface Round {
  id: string;
  scramble: string;
  category?: string;
  inspection?: boolean;
  number?: number;
  previousRoundId?: string;
  players?: RoundPlayer[];
  pointsAwarded?: boolean;
  lastScoredRound?: number | null;
}

const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const shortCodePattern = /^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$/;
const legacyCodePattern = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const categories = new Set(["2x2", "3x3", "4x4", "5x5", "6x6", "7x7", "3x3 OH", "3x3 BLD", "4x4 BLD", "5x5 BLD", "Pyraminx", "Megaminx", "Skewb", "Square 1", "FTO"]);

function validScramble(scramble: string, category: string): boolean {
  if (!scramble || scramble.length > 4000) return false;
  if (category === "3x3 BLD") {
    return /^(?:[UDRLFB]w?|[xyz])(?:2|')?(?: (?:[UDRLFB]w?|[xyz])(?:2|')?)*$/.test(scramble);
  }
  if (["2x2", "3x3", "3x3 OH"].includes(category)) {
    return /^[UDRLFB](?:2|')?(?: [UDRLFB](?:2|')?)*$/.test(scramble);
  }
  return /^[URFDLBurfdlbxyzMESw0-9'(),+/\- ]+$/.test(scramble);
}

function normalizeCode(value: string): string | null {
  if (legacyCodePattern.test(value)) return value.toLowerCase();
  const code = value.toUpperCase();
  return shortCodePattern.test(code) ? code : null;
}

function randomHex(bytes: number): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(bytes)), byte => byte.toString(16).padStart(2, "0")).join("");
}

function randomRoomCode(): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(6)), byte => alphabet[byte % alphabet.length]).join("");
}

async function hashToken(token: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  return Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join("");
}

function tokenMatches(expected: string, actual: string): boolean {
  if (expected.length !== actual.length) return false;
  let difference = 0;
  for (let i = 0; i < expected.length; i++) difference |= expected.charCodeAt(i) ^ actual.charCodeAt(i);
  return difference === 0;
}

function json(data: unknown, status = 200): Response {
  return Response.json(data, { status });
}

async function readPayload(request: Request): Promise<Record<string, unknown> | null> {
  if (Number(request.headers.get("content-length")) > 8192 || !request.body) return null;
  try {
    const reader = request.body.getReader();
    const decoder = new TextDecoder();
    let text = "";
    let size = 0;
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > 8192) {
        await reader.cancel();
        return null;
      }
      text += decoder.decode(value, { stream: true });
    }
    text += decoder.decode();
    const data: unknown = JSON.parse(text);
    if (!data || typeof data !== "object" || Array.isArray(data)) return null;
    return data as Record<string, unknown>;
  } catch {
    return null;
  }
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname.startsWith("/v1/auth/")) return handleAuth(request, env);
    if (url.pathname === "/v1/rooms" && request.method === "POST") {
      const payload = await readPayload(request);
      if (payload?.category !== undefined && (typeof payload.category !== "string" || !categories.has(payload.category))) {
        return json({ version: 1, error: "invalid_category" }, 400);
      }
      for (let attempt = 0; attempt < 10; attempt++) {
        const code = randomRoomCode();
        const hostToken = randomHex(32);
        const room = env.ROOMS.get(env.ROOMS.idFromName(code));
        const response = await room.fetch(new Request("https://room/internal/create", {
          method: "POST", headers: { "X-Cuvo-Host-Hash": await hashToken(hostToken), "Content-Type": "application/json" },
          body: JSON.stringify({ category: payload?.category }),
        }));
        if (response.status === 409) continue;
        if (!response.ok) return json({ version: 1, error: "room_creation_failed" }, 500);
        return json({ version: 1, code, hostToken }, 201);
      }
      return json({ version: 1, error: "room_creation_failed" }, 503);
    }

    const match = url.pathname.match(/^\/v1\/rooms\/([^/]+)(?:\/(connect|round(?:\/status|\/result)?|history\/[^/]+))?$/);
    if (match && ((request.method === "GET" && (!match[2] || match[2] === "connect" || match[2].startsWith("history/"))) || (request.method === "POST" && match[2]?.startsWith("round")))) {
      const code = normalizeCode(match[1]);
      if (!code) return json({ version: 1, error: "invalid_room_code" }, 400);
      const room = env.ROOMS.get(env.ROOMS.idFromName(code));
      if (match[2]) return room.fetch(request);
      const response = await room.fetch(new Request("https://room/internal/status"));
      return response.ok ? json({ version: 1, code }) : response;
    }
    return json({ version: 1, error: "not_found" }, 404);
  },
} satisfies ExportedHandler<Env>;

export class Room extends DurableObject<Env> {
  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === "/internal/create" && request.method === "POST") {
      const hostHash = request.headers.get("X-Cuvo-Host-Hash");
      if (!hostHash || !/^[0-9a-f]{64}$/.test(hostHash)) return json({ version: 1, error: "invalid_host" }, 400);
      const payload = await readPayload(request);
      const category = typeof payload?.category === "string" ? payload.category : undefined;
      if (category && !categories.has(category)) return json({ version: 1, error: "invalid_category" }, 400);
      const created = await this.ctx.storage.transaction(async transaction => {
        if (await transaction.get<boolean>("created")) return false;
        await transaction.put({ created: true, hostHash, ...(category ? { category } : {}) });
        return true;
      });
      if (!created) return json({ version: 1, error: "room_exists" }, 409);
      return json({ version: 1 });
    }
    if (!(await this.ctx.storage.get<boolean>("created"))) {
      return json({ version: 1, error: "room_not_found" }, 404);
    }
    if (url.pathname === "/internal/status" && request.method === "GET") return json({ version: 1 });
    const history = url.pathname.match(/\/history\/([^/]+)$/);
    if (history && request.method === "GET") {
      const playerId = history[1];
      if (!/^[0-9a-f]{64}$/.test(playerId)) return json({ version: 1, error: "invalid_player" }, 400);
      const playerToken = request.headers.get("X-Cuvo-Player-Token");
      if (!playerToken || !/^[0-9a-f]{64}$/.test(playerToken)) return json({ version: 1, error: "invalid_player_token" }, 403);
      const requesterId = await hashToken(playerToken);
      const connected = this.ctx.getWebSockets().some(socket => {
        if (socket.readyState !== WebSocket.OPEN) return false;
        const participant = socket.deserializeAttachment() as Participant;
        return participant.authenticated && participant.id === requesterId;
      });
      if (!connected) return json({ version: 1, error: "player_not_connected" }, 403);
      const beforeText = url.searchParams.get("before");
      if (beforeText !== null && (!/^[1-9][0-9]*$/.test(beforeText) || !Number.isSafeInteger(Number(beforeText)))) {
        return json({ version: 1, error: "invalid_cursor" }, 400);
      }
      const page = await this.ctx.storage.transaction(async transaction => {
        const round = await transaction.get<Round>("round");
        if (!round) return { error: "round_not_found", status: 404 } as const;
        const player = round.players?.find(entry => entry.id === playerId);
        if (!player) return { error: "player_not_in_round", status: 404 } as const;
        const current = round.number ?? 1;
        const before = beforeText === null ? current + 1 : Math.min(Number(beforeText), current + 1);
        const end = Math.min(current, before - 1);
        const start = Math.max(1, end - 95);
        const keys = Array.from({ length: Math.max(0, end - start + 1) }, (_, index) => `result:${end - index}:${playerId}`);
        const stored = keys.length ? await transaction.get<{ milliseconds: number | null; category?: string }>(keys) : new Map();
        const results: { roundNumber: number; milliseconds: number | null; category?: string }[] = [];
        for (let number = end; number >= start; number--) {
          const result = stored.get(`result:${number}:${playerId}`);
          if (result) results.push({ roundNumber: number, milliseconds: result.milliseconds, ...(result.category && result.category !== "3x3" ? { category: result.category } : {}) });
          else if (number === current && player.status === "finished") {
            results.push({ roundNumber: number, milliseconds: player.milliseconds, ...(round.category && round.category !== "3x3" ? { category: round.category } : {}) });
          }
        }
        return { results, nextBefore: start > 1 ? start : null } as const;
      });
      if ("error" in page) return json({ version: 1, error: page.error }, page.status);
      return json({ version: 1, ...page });
    }
    if (url.pathname.endsWith("/round") && request.method === "POST") {
      const hostToken = request.headers.get("X-Cuvo-Host-Token");
      const hostHash = await this.ctx.storage.get<string>("hostHash");
      if (!hostToken || !/^[0-9a-f]{64}$/.test(hostToken) || !hostHash || !tokenMatches(hostHash, await hashToken(hostToken))) {
        return json({ version: 1, error: "invalid_host_token" }, 403);
      }
      const payload = await readPayload(request);
      const scramble = typeof payload?.scramble === "string" ? payload.scramble.trim() : "";
      if (payload?.category !== undefined && (typeof payload.category !== "string" || !categories.has(payload.category))) {
        return json({ version: 1, error: "invalid_category" }, 400);
      }
      if (payload?.inspection !== undefined && typeof payload.inspection !== "boolean") {
        return json({ version: 1, error: "invalid_inspection" }, 400);
      }
      const previousRoundId = payload?.previousRoundId;
      if (previousRoundId !== undefined && (typeof previousRoundId !== "string" || !/^[0-9a-f-]{36}$/.test(previousRoundId))) {
        return json({ version: 1, error: "invalid_round" }, 400);
      }
      const force = payload?.force;
      if ((force !== undefined && typeof force !== "boolean") || (force === true && previousRoundId === undefined)) {
        return json({ version: 1, error: "invalid_force" }, 400);
      }
      const players = new Map<string, RoundPlayer>();
      let hostConnected = false;
      for (const socket of this.ctx.getWebSockets()) {
        if (socket.readyState !== WebSocket.OPEN) continue;
        const participant = socket.deserializeAttachment() as Participant;
        if (participant.authenticated && participant.role === "host") hostConnected = true;
        if (!participant.authenticated || players.has(participant.id)) continue;
        players.set(participant.id, { id: participant.id, name: participant.name, role: participant.role,
          status: "ready", milliseconds: null });
      }
      const outcome = await this.ctx.storage.transaction(async transaction => {
        const existing = await transaction.get<Round>("round");
        const stats = await transaction.get<RoomStats>("playerStats") ?? {};
        const fixedCategory = await transaction.get<string>("category") ?? (existing ? existing.category ?? "3x3" : undefined);
        if (fixedCategory && payload?.category !== undefined && payload.category !== fixedCategory) {
          return { error: "category_locked", status: 409 } as const;
        }
        const category = fixedCategory ?? (typeof payload?.category === "string" ? payload.category : "3x3");
        const inspection = typeof payload?.inspection === "boolean" ? payload.inspection : existing?.inspection ?? false;
        if (!validScramble(scramble, category)) return { error: "invalid_scramble", status: 400 } as const;
        if (existing) {
          if (previousRoundId === undefined || existing.previousRoundId === previousRoundId) {
            return { round: roundWithStats(existing, stats) } as const;
          }
          if (existing.id !== previousRoundId) return { error: "round_conflict", status: 409 } as const;
          if (force !== true && (existing.players ?? []).some(player => player.status !== "finished")) {
            return { error: "round_incomplete", status: 409 } as const;
          }
          if (!hostConnected) return { error: "host_disconnected", status: 409 } as const;
          if (existing.number === undefined) {
            for (const player of existing.players ?? []) {
              if (!stats[player.id]) stats[player.id] = playerStats(player, stats, existing.number ?? 1);
              if (player.milliseconds !== null || stats[player.id].lastIsDnf) {
                await transaction.put(`result:1:${player.id}`,
                  { roundId: existing.id, playerId: player.id, milliseconds: player.milliseconds });
              }
            }
            await transaction.put("playerStats", stats);
          }
          if (force === true) {
            for (const player of existing.players ?? []) {
              if (player.status === "finished") continue;
              const previousCategory = existing.category ?? "3x3";
              savePlayerStats(stats, player.id, previousCategory,
                recordResult(playerStats(player, stats, existing.number ?? 1, previousCategory), null, existing.number ?? 1, previousCategory));
              player.status = "finished";
              player.milliseconds = null;
              await transaction.put(`result:${existing.number ?? 1}:${player.id}`,
                { roundId: existing.id, playerId: player.id, milliseconds: null, ...(previousCategory === "3x3" ? {} : { category: previousCategory }) });
            }
            await transaction.put("playerStats", stats);
          }
          if (awardRound(existing, stats)) await transaction.put("playerStats", stats);
        } else if (previousRoundId !== undefined) {
          return { error: "round_conflict", status: 409 } as const;
        }
        const created: Round = { id: crypto.randomUUID(), scramble, category, inspection, number: existing ? (existing.number ?? 1) + 1 : 1,
          ...(existing ? { previousRoundId: existing.id, lastScoredRound: existing.lastScoredRound ?? null } : {}), players: [...players.values()] };
        await transaction.put({ round: created, category });
        return { round: roundWithStats(created, stats) } as const;
      });
      if ("error" in outcome) return json({ version: 1, error: outcome.error }, outcome.status);
      await this.broadcast();
      return json({ version: 1, round: outcome.round });
    }
    if ((url.pathname.endsWith("/round/status") || url.pathname.endsWith("/round/result")) && request.method === "POST") {
      const playerToken = request.headers.get("X-Cuvo-Player-Token");
      if (!playerToken || !/^[0-9a-f]{64}$/.test(playerToken)) return json({ version: 1, error: "invalid_player_token" }, 403);
      const payload = await readPayload(request);
      const roundId = payload?.roundId;
      if (typeof roundId !== "string" || !/^[0-9a-f-]{36}$/.test(roundId)) return json({ version: 1, error: "invalid_round" }, 400);
      const isResult = url.pathname.endsWith("/result");
      const requestedStatus = payload?.status ?? "solving";
      if (!isResult && requestedStatus !== "inspecting" && requestedStatus !== "solving") {
        return json({ version: 1, error: "invalid_status" }, 400);
      }
      const milliseconds = payload?.milliseconds;
      const isDnf = payload?.dnf === true;
      if (isResult && ((payload?.dnf !== undefined && typeof payload.dnf !== "boolean") ||
          (isDnf ? milliseconds !== undefined && milliseconds !== null
            : typeof milliseconds !== "number" || !Number.isSafeInteger(milliseconds) || milliseconds < 10))) {
        return json({ version: 1, error: "invalid_result" }, 400);
      }
      const playerId = await hashToken(playerToken);
      const outcome = await this.ctx.storage.transaction(async transaction => {
        const saved = await transaction.get<Round>("round");
        if (!saved || saved.id !== roundId) return { error: "round_not_found", status: 404 } as const;
        const round = { ...saved, players: saved.players ?? [] };
        const player = round.players.find(entry => entry.id === playerId);
        if (!player) return { error: "not_round_player", status: 403 } as const;
        if (!isResult && requestedStatus === "inspecting" && !round.inspection) return { error: "inspection_disabled", status: 409 } as const;
        const stats = await transaction.get<RoomStats>("playerStats") ?? {};
        if (player.status !== "finished") {
          if (isResult) {
            const result = isDnf ? null : milliseconds as number;
            const category = round.category ?? "3x3";
            savePlayerStats(stats, playerId, category,
              recordResult(playerStats(player, stats, round.number ?? 1, category), result, round.number ?? 1, category));
            player.status = "finished";
            player.milliseconds = result;
            awardRound(round, stats);
            await transaction.put("playerStats", stats);
            await transaction.put(`result:${round.number ?? 1}:${playerId}`,
              { roundId: round.id, playerId, milliseconds: result, ...(category === "3x3" ? {} : { category }) });
          } else {
            if (requestedStatus === "solving") player.status = "solving";
            else if (requestedStatus === "inspecting" && player.status === "ready") player.status = "inspecting";
          }
          await transaction.put("round", round);
        }
        return { round: roundWithStats(round, stats) } as const;
      });
      if ("error" in outcome) return json({ version: 1, error: outcome.error }, outcome.status);
      await this.broadcast();
      return json({ version: 1, round: outcome.round });
    }
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return json({ version: 1, error: "websocket_required" }, 426);
    }
    const name = url.searchParams.get("name")?.trim();
    if (!name || Array.from(name).length > 30 || /[\u0000-\u001f\u007f]/.test(name)) {
      return json({ version: 1, error: "invalid_name" }, 400);
    }

    const hostToken = request.headers.get("X-Cuvo-Host-Token");
    let role: Participant["role"] = "guest";
    if (hostToken !== null) {
      const hostHash = await this.ctx.storage.get<string>("hostHash");
      if (!/^[0-9a-f]{64}$/.test(hostToken) || !hostHash || !tokenMatches(hostHash, await hashToken(hostToken))) {
        return json({ version: 1, error: "invalid_host_token" }, 403);
      }
      role = "host";
    }

    const playerToken = request.headers.get("X-Cuvo-Player-Token");
    if (playerToken !== null && !/^[0-9a-f]{64}$/.test(playerToken)) {
      return json({ version: 1, error: "invalid_player_token" }, 403);
    }
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    const participant: Participant = { id: playerToken ? await hashToken(playerToken) : crypto.randomUUID(), name, role,
      authenticated: playerToken !== null };
    server.serializeAttachment(participant);
    this.ctx.acceptWebSocket(server);
    await this.broadcast();
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(socket: WebSocket): void {
    socket.send(JSON.stringify({ version: 1, type: "error", error: "unsupported_message" }));
  }

  async webSocketClose(socket: WebSocket): Promise<void> {
    await this.broadcast(socket);
  }

  async webSocketError(socket: WebSocket): Promise<void> {
    await this.broadcast(socket);
  }

  private async broadcast(excluded?: WebSocket): Promise<void> {
    const stored = await this.ctx.storage.get<Round | RoomStats | string>(["round", "playerStats", "category"]);
    const saved = stored.get("round") as Round | undefined;
    const stats = stored.get("playerStats") as RoomStats | undefined ?? {};
    const round = saved ? roundWithStats(saved, stats) : null;
    const sockets = this.ctx.getWebSockets().filter((socket) => socket !== excluded && socket.readyState === WebSocket.OPEN);
    const participants = sockets.map((socket) => {
      const participant = socket.deserializeAttachment() as Partial<Participant>;
      return { id: participant.id, name: participant.name, role: participant.role ?? "guest" };
    });
    const category = stored.get("category") as string | undefined ?? saved?.category ?? "3x3";
    const message = JSON.stringify({ version: 1, type: "room_state", participants, category, round });
    for (const socket of sockets) {
      try {
        socket.send(message);
      } catch {
        // A close event will update the remaining participants.
      }
    }
  }
}
