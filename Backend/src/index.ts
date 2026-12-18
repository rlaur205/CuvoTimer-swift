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
  joinedAt?: number;
  heartbeatSince?: number;
}

const reconnectWindow = 30_000;
const heartbeatTimeout = 45_000;
const roomIdleTimeout = 24 * 60 * 60 * 1000;

interface OfflinePlayer {
  since: number;
  left: boolean;
}

interface RoundPlayer {
  id: string;
  name: string;
  role: "host" | "guest";
  status: "ready" | "inspecting" | "solving" | "finished";
  milliseconds: number | null;
  attemptId?: string;
  inspectionPlusTwo?: true;
}

type DnfReason = "inspection_timeout" | "interrupted" | "host_closed";

interface HistoryResult {
  roundNumber: number;
  milliseconds: number | null;
  category?: string;
  dnfReason?: DnfReason;
  inspectionPlusTwo?: true;
}

type StoredResult = Omit<HistoryResult, "roundNumber"> & { roundId: string; playerId: string; forced?: boolean; attemptId?: string };

interface PlayerStats {
  name?: string;
  solveCount: number;
  validCount: number;
  totalMilliseconds: string;
  lastMilliseconds: number | null;
  lastIsDnf: boolean;
  recentResults?: HistoryResult[];
  points?: number;
  lastWinRound?: number;
  categories?: Record<string, PlayerStats>;
}

type RoomStats = Record<string, PlayerStats>;

function emptyStats(): PlayerStats {
  return { solveCount: 0, validCount: 0, totalMilliseconds: "0", lastMilliseconds: null, lastIsDnf: false, recentResults: [] };
}

function recordResult(stats: PlayerStats, milliseconds: number | null, roundNumber: number, category = "3x3",
  dnfReason?: DnfReason, inspectionPlusTwo?: true): PlayerStats {
  return {
    solveCount: stats.solveCount + 1,
    validCount: stats.validCount + (milliseconds === null ? 0 : 1),
    totalMilliseconds: (BigInt(stats.totalMilliseconds) + BigInt(milliseconds ?? 0)).toString(),
    lastMilliseconds: milliseconds,
    lastIsDnf: milliseconds === null,
    recentResults: [
      { roundNumber, milliseconds, ...(category === "3x3" ? {} : { category }),
        ...(dnfReason ? { dnfReason } : {}), ...(inspectionPlusTwo ? { inspectionPlusTwo } : {}) },
      ...(stats.recentResults ?? []),
    ].slice(0, 5),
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
    savePlayerStats(stats, player, round.category ?? "3x3", { ...summary, points: (summary.points ?? 0) + 1, lastWinRound: round.number ?? 1 });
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
    return recordResult(emptyStats(), player.milliseconds, roundNumber, category, undefined, player.inspectionPlusTwo);
  }
  return emptyStats();
}

function savePlayerStats(stats: RoomStats, player: RoundPlayer, category: string, value: PlayerStats): void {
  const saved = stats[player.id] ?? emptyStats();
  const name = saved.name ?? player.name;
  if (category === "3x3") {
    stats[player.id] = { ...value, name };
    return;
  }
  const { name: _name, categories: _categories, points: _points, lastWinRound: _lastWinRound, ...categoryStats } = value;
  stats[player.id] = { ...saved, name, points: value.points, lastWinRound: value.lastWinRound,
    categories: { ...saved.categories, [category]: categoryStats } };
}

function hasHistory(stats: PlayerStats): boolean {
  return stats.solveCount > 0 || (stats.points ?? 0) > 0 ||
    Object.values(stats.categories ?? {}).some(category => category.solveCount > 0);
}

function roundWithStats(round: Round, stats: RoomStats) {
  const category = round.category ?? "3x3";
  const number = round.number ?? 1;
  const roster = round.players ?? [];
  const rosterIds = new Set(roster.map(player => player.id));
  const summarize = ({ attemptId: _attemptId, ...player }: RoundPlayer) => {
    const summary = playerStats(player, stats, number, category);
    const count = BigInt(summary.validCount);
    const averageMilliseconds = count === 0n ? null
      : Number((BigInt(summary.totalMilliseconds) + count / 2n) / count);
    return { ...player, solveCount: summary.solveCount, averageMilliseconds,
      lastMilliseconds: summary.lastMilliseconds, lastIsDnf: summary.lastIsDnf,
      recentResults: summary.recentResults, points: summary.points ?? 0,
      lastWinRound: summary.lastWinRound ?? null };
  };
  const nonRoundPlayers = Object.entries(stats).flatMap(([id, entry]) =>
    !rosterIds.has(id) && entry.name && hasHistory(entry)
      ? [summarize({ id, name: entry.name, role: "guest", status: "ready", milliseconds: null })] : []);
  return {
    ...round,
    number,
    category,
    inspection: round.inspection ?? false,
    lastScoredRound: round.lastScoredRound ?? null,
    players: roster.map(summarize),
    nonRoundPlayers,
  };
}

interface Round {
  id: string;
  scramble: string;
  category?: string;
  inspection?: boolean;
  number?: number;
  previousRoundId?: string;
  attemptProtocol?: 1;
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

function json(data: unknown, status = 200, headers?: HeadersInit): Response {
  return Response.json(data, { status, headers });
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

    const match = url.pathname.match(/^\/v1\/rooms\/([^/]+)(?:\/(connect|host|round(?:\/status|\/result)?|history\/[^/]+))?$/);
    if (match && ((request.method === "GET" && (!match[2] || match[2] === "connect" || match[2].startsWith("history/"))) || (request.method === "POST" && (match[2] === "host" || match[2]?.startsWith("round"))))) {
      const code = normalizeCode(match[1]);
      if (!code) return json({ version: 1, error: "invalid_room_code" }, 400);
      const room = env.ROOMS.get(env.ROOMS.idFromName(code));
      if (match[2]) return room.fetch(request);
      const headers = new Headers(request.headers);
      headers.set("X-Cuvo-Room-Code", code);
      return room.fetch(new Request("https://room/internal/status", { headers }));
    }
    return json({ version: 1, error: "not_found" }, 404);
  },
} satisfies ExportedHandler<Env>;

export class Room extends DurableObject<Env> {
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("cuvo-ping", "cuvo-pong"));
  }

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
        const expiresAt = Date.now() + roomIdleTimeout;
        await transaction.put({ created: true, hostHash, expiresAt, ...(category ? { category } : {}) });
        await transaction.setAlarm(expiresAt);
        return true;
      });
      if (!created) return json({ version: 1, error: "room_exists" }, 409);
      return json({ version: 1 });
    }
    if (!(await this.ctx.storage.get<boolean>("created"))) {
      return json({ version: 1, error: "room_not_found" }, 404);
    }
    if (url.pathname === "/internal/status" && request.method === "GET") {
      return this.ctx.blockConcurrencyWhile(async () => {
        const availability = await this.roomAvailability();
        const error = await this.accessError(availability, request);
        if (error) return error;
        return json({ version: 1, code: request.headers.get("X-Cuvo-Room-Code"),
          ...(availability.paused ? { paused: true, expiresAt: availability.expiresAt } : {}) },
          200, { "Cache-Control": "no-store" });
      });
    }
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      const expiresAt = await this.ctx.storage.get<number>("expiresAt");
      if (expiresAt !== undefined && expiresAt <= Date.now()) return this.expiredRoom();
    }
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
        if (!player) {
          const stats = (await transaction.get<RoomStats>("playerStats"))?.[playerId];
          const ownHistory = requesterId === playerId && (await transaction.get<number>(`joined:${playerId}`));
          if (!(stats && hasHistory(stats)) && !ownHistory) {
            return { error: "player_not_in_round", status: 404 } as const;
          }
        }
        const current = round.number ?? 1;
        const before = beforeText === null ? current + 1 : Math.min(Number(beforeText), current + 1);
        const end = Math.min(current, before - 1);
        const start = Math.max(1, end - 95);
        const keys = Array.from({ length: Math.max(0, end - start + 1) }, (_, index) => `result:${end - index}:${playerId}`);
        const stored = keys.length ? await transaction.get<StoredResult>(keys) : new Map();
        const results: HistoryResult[] = [];
        for (let number = end; number >= start; number--) {
          const result = stored.get(`result:${number}:${playerId}`);
          if (result) {
            const dnfReason = result.dnfReason ?? (result.forced ? "host_closed" : undefined);
            results.push({ roundNumber: number, milliseconds: result.milliseconds,
              ...(result.category && result.category !== "3x3" ? { category: result.category } : {}),
              ...(dnfReason ? { dnfReason } : {}),
              ...(result.inspectionPlusTwo ? { inspectionPlusTwo: true } : {}) });
          } else if (number === current && player?.status === "finished") {
            results.push({ roundNumber: number, milliseconds: player.milliseconds,
              ...(round.category && round.category !== "3x3" ? { category: round.category } : {}),
              ...(player.inspectionPlusTwo ? { inspectionPlusTwo: true } : {}) });
          }
        }
        return { results, nextBefore: start > 1 ? start : null } as const;
      });
      if ("error" in page) return json({ version: 1, error: page.error }, page.status);
      return json({ version: 1, ...page });
    }
    if (url.pathname.endsWith("/round") && request.method === "POST") {
      const hostToken = request.headers.get("X-Cuvo-Host-Token");
      const playerToken = request.headers.get("X-Cuvo-Player-Token");
      const credential = hostToken && /^[0-9a-f]{64}$/.test(hostToken) ? await hashToken(hostToken) : null;
      const playerId = playerToken && /^[0-9a-f]{64}$/.test(playerToken) ? await hashToken(playerToken) : null;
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
      const outcome = await this.ctx.storage.transaction(async transaction => {
        const host = await transaction.get<string>("hostId");
        const legacyHost = await transaction.get<string>("legacyHostId");
        const hostHash = await transaction.get<string>("hostHash");
        const legacyAuthorized = credential && hostHash && tokenMatches(hostHash, credential) && (!host || host === legacyHost);
        if (!(host && host === playerId) && !legacyAuthorized) {
          return { error: "invalid_host_token", status: 403 } as const;
        }
        const players = new Map<string, RoundPlayer>();
        const connected = this.connected();
        const hostConnected = connected.some(participant => participant.authenticated &&
          (host ? participant.id === host : participant.role === "host"));
        if (host && !hostConnected) return { error: "host_disconnected", status: 409 } as const;
        for (const participant of connected) {
          if (!participant.authenticated || players.has(participant.id)) continue;
          const role = host ? (participant.id === host ? "host" : "guest") : participant.role;
          players.set(participant.id, { id: participant.id, name: participant.name, role, status: "ready", milliseconds: null });
        }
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
              const key = `result:1:${player.id}`;
              if (player.status === "finished" && (player.milliseconds !== null || stats[player.id].lastIsDnf) &&
                  !(await transaction.get<StoredResult>(key))) {
                await transaction.put(key, { roundId: existing.id, playerId: player.id, milliseconds: player.milliseconds });
              }
            }
            await transaction.put("playerStats", stats);
          }
          await transaction.put(`roundNumber:${existing.id}`, existing.number ?? 1);
          if (force === true) {
            for (const player of existing.players ?? []) {
              if (player.status === "finished") continue;
              const previousCategory = existing.category ?? "3x3";
              savePlayerStats(stats, player, previousCategory,
                recordResult(playerStats(player, stats, existing.number ?? 1, previousCategory), null, existing.number ?? 1, previousCategory, "host_closed"));
              player.status = "finished";
              player.milliseconds = null;
              await transaction.put(`result:${existing.number ?? 1}:${player.id}`,
                { roundId: existing.id, playerId: player.id, milliseconds: null, forced: true, dnfReason: "host_closed", ...(previousCategory === "3x3" ? {} : { category: previousCategory }) });
            }
            await transaction.put("playerStats", stats);
          }
          let statsChanged = awardRound(existing, stats);
          for (const player of existing.players ?? []) {
            const summary = stats[player.id];
            if (summary && !summary.name && hasHistory(summary)) {
              summary.name = player.name;
              statsChanged = true;
            }
          }
          if (statsChanged) await transaction.put("playerStats", stats);
        } else if (previousRoundId !== undefined) {
          return { error: "round_conflict", status: 409 } as const;
        }
        const created: Round = { id: crypto.randomUUID(), scramble, category, inspection, number: existing ? (existing.number ?? 1) + 1 : 1,
          ...(existing ? { previousRoundId: existing.id, lastScoredRound: existing.lastScoredRound ?? null } : {}),
          attemptProtocol: 1, players: [...players.values()] };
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
      const suppliedAttemptId = payload?.attemptId;
      if (suppliedAttemptId !== undefined &&
          (typeof suppliedAttemptId !== "string" || !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(suppliedAttemptId))) {
        return json({ version: 1, error: "invalid_attempt" }, 400);
      }
      const attemptId = typeof suppliedAttemptId === "string" ? suppliedAttemptId.toLowerCase() : undefined;
      const isResult = url.pathname.endsWith("/result");
      const requestedStatus = payload?.status ?? "solving";
      if (!isResult && requestedStatus !== "inspecting" && requestedStatus !== "solving") {
        return json({ version: 1, error: "invalid_status" }, 400);
      }
      const milliseconds = payload?.milliseconds;
      const isDnf = payload?.dnf === true;
      const dnfReason = payload?.dnfReason;
      const inspectionPlusTwo = payload?.inspectionPlusTwo === true ? true : undefined;
      if (isResult && ((payload?.dnf !== undefined && typeof payload.dnf !== "boolean") ||
          (dnfReason !== undefined && (!isDnf || (dnfReason !== "inspection_timeout" && dnfReason !== "interrupted"))) ||
          (payload?.inspectionPlusTwo !== undefined &&
            (inspectionPlusTwo !== true || isDnf || typeof milliseconds !== "number" || milliseconds < 2010)) ||
          (isDnf ? milliseconds !== undefined && milliseconds !== null
            : typeof milliseconds !== "number" || !Number.isSafeInteger(milliseconds) || milliseconds < 10))) {
        return json({ version: 1, error: "invalid_result" }, 400);
      }
      const playerId = await hashToken(playerToken);
      const outcome = await this.ctx.storage.transaction(async transaction => {
        const saved = await transaction.get<Round>("round");
        if (!saved || saved.id !== roundId) {
          if (!isResult || !saved) return { error: "round_not_found", status: 404 } as const;
          const number = await transaction.get<number>(`roundNumber:${roundId}`);
          const receipt = number === undefined ? undefined :
            await transaction.get<StoredResult>(`result:${number}:${playerId}`);
          if (receipt?.roundId !== roundId || receipt.forced ||
              (receipt.attemptId !== undefined && receipt.attemptId !== attemptId) ||
              receipt.milliseconds !== (isDnf ? null : milliseconds) || receipt.inspectionPlusTwo !== inspectionPlusTwo) {
            return { error: "round_closed", status: 409 } as const;
          }
          const stats = await transaction.get<RoomStats>("playerStats") ?? {};
          return { round: roundWithStats(saved, stats) } as const;
        }
        const round = { ...saved, players: saved.players ?? [] };
        const player = round.players.find(entry => entry.id === playerId);
        if (!player) return { error: "not_round_player", status: 403 } as const;
        if (!isResult && requestedStatus === "inspecting" && !round.inspection) return { error: "inspection_disabled", status: 409 } as const;
        if (player.attemptId !== undefined && player.attemptId !== attemptId) {
          return { error: "attempt_conflict", status: 409 } as const;
        }
        if (round.attemptProtocol === 1 && attemptId === undefined) {
          return { error: "attempt_required", status: 409 } as const;
        }
        const stats = await transaction.get<RoomStats>("playerStats") ?? {};
        if (player.status !== "finished") {
          // The first status or result claims the attempt in the same transaction as the update.
          if (attemptId !== undefined) player.attemptId = attemptId;
          if (isResult) {
            if ((dnfReason === "inspection_timeout" || inspectionPlusTwo) && !round.inspection) {
              return { error: "inspection_disabled", status: 409 } as const;
            }
            const result = isDnf ? null : milliseconds as number;
            const reason = dnfReason === "inspection_timeout" || dnfReason === "interrupted" ? dnfReason : undefined;
            const category = round.category ?? "3x3";
            savePlayerStats(stats, player, category,
              recordResult(playerStats(player, stats, round.number ?? 1, category), result, round.number ?? 1, category, reason, inspectionPlusTwo));
            player.status = "finished";
            player.milliseconds = result;
            if (inspectionPlusTwo) player.inspectionPlusTwo = inspectionPlusTwo;
            awardRound(round, stats);
            await transaction.put("playerStats", stats);
            await transaction.put(`result:${round.number ?? 1}:${playerId}`,
              { roundId: round.id, playerId, milliseconds: result, ...(attemptId ? { attemptId } : {}),
                ...(category === "3x3" ? {} : { category }), ...(reason ? { dnfReason: reason } : {}),
                ...(inspectionPlusTwo ? { inspectionPlusTwo } : {}) });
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
    if (url.pathname.endsWith("/host") && request.method === "POST") {
      const token = request.headers.get("X-Cuvo-Player-Token");
      if (!token || !/^[0-9a-f]{64}$/.test(token)) return json({ version: 1, error: "invalid_player_token" }, 403);
      const requester = await hashToken(token);
      const target = (await readPayload(request))?.playerId;
      if (typeof target !== "string" || !/^[0-9a-f]{64}$/.test(target) || requester === target) {
        return json({ version: 1, error: "invalid_successor" }, 400);
      }
      return this.ctx.blockConcurrencyWhile(async () => {
        const connected = this.connected().filter(p => p.authenticated);
        if (await this.ctx.storage.get("hostId") !== requester || !connected.some(p => p.id === requester)) {
          return json({ version: 1, error: "not_host" }, 403);
        }
        if (!connected.some(p => p.id === target)) {
          return json({ version: 1, error: "successor_disconnected" }, 409);
        }
        await this.assignHost(target);
        await this.broadcast();
        return json({ version: 1 });
      });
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
    const id = playerToken ? await hashToken(playerToken) : crypto.randomUUID();
    return this.ctx.blockConcurrencyWhile(async () => {
      const availability = await this.roomAvailability();
      const error = await this.accessError(availability, request, id, role === "host");
      if (error) return error;
      if (availability.paused && await this.ctx.storage.get("hostId")) {
        await this.ctx.storage.put("hostDeadline", Date.now() + reconnectWindow);
      }
      await this.updateHost();
      const pair = new WebSocketPair();
      const [client, server] = Object.values(pair);
      const joinedKey = `joined:${id}`;
      const joinedAt = playerToken ? await this.ctx.storage.get<number>(joinedKey) ?? Date.now() : Date.now();
      if (playerToken) {
        await this.ctx.storage.put(joinedKey, joinedAt);
        const stats = await this.ctx.storage.get<RoomStats>("playerStats");
        const saved = stats?.[id];
        if (saved && hasHistory(saved) && saved.name !== name) {
          saved.name = name;
          await this.ctx.storage.put("playerStats", stats);
        }
      }
      if (playerToken && role === "host" && !(await this.ctx.storage.get("hostId"))) {
        await this.ctx.storage.put("legacyHostId", id);
        await this.assignHost(id);
      }
      const heartbeatSince = url.searchParams.get("presence") === "1" ? Date.now() : undefined;
      server.serializeAttachment({ id, name, role, authenticated: playerToken !== null, joinedAt, heartbeatSince } satisfies Participant);
      this.ctx.acceptWebSocket(server);
      await this.ctx.storage.put("hasOpened", true);
      await this.ctx.storage.delete("expiresAt");
      if (playerToken) await this.ctx.storage.delete(`offline:${id}`);
      await this.updateHost();
      await this.broadcast();
      return new Response(null, { status: 101, webSocket: client });
    });
  }

  private expiredRoom(): Response {
    return json({ version: 1, error: "room_expired" }, 410, { "Cache-Control": "no-store" });
  }

  private async roomAvailability(excluded?: WebSocket): Promise<{ expiresAt?: number; paused: boolean }> {
    let expiresAt = await this.ctx.storage.get<number>("expiresAt");
    if (expiresAt !== undefined && expiresAt <= Date.now()) return { expiresAt, paused: true };
    if (this.activeSockets(excluded).length) {
      if (expiresAt !== undefined) await this.ctx.storage.delete("expiresAt");
      return { paused: false };
    }
    let hasOpened = await this.ctx.storage.get<boolean>("hasOpened");
    if (hasOpened === undefined) {
      hasOpened = Boolean(await this.ctx.storage.get("hostId") || await this.ctx.storage.get("round"));
      await this.ctx.storage.put("hasOpened", hasOpened);
    }
    if (expiresAt === undefined) {
      const deadline = Date.now() + roomIdleTimeout;
      await this.ctx.storage.transaction(async transaction => {
        await transaction.put("expiresAt", deadline);
        await transaction.setAlarm(deadline);
      });
      expiresAt = deadline;
    }
    return { expiresAt, paused: hasOpened };
  }

  private async accessError(
    availability: { expiresAt?: number; paused: boolean },
    request: Request,
    playerId?: string,
    validHostToken?: boolean,
  ): Promise<Response | undefined> {
    const { expiresAt, paused } = availability;
    if (expiresAt === undefined) return;
    if (expiresAt <= Date.now()) return this.expiredRoom();
    if (!paused) return;
    const playerToken = request.headers.get("X-Cuvo-Player-Token");
    playerId ??= playerToken && /^[0-9a-f]{64}$/.test(playerToken) ? await hashToken(playerToken) : undefined;
    if (playerId) {
      if ((await this.ctx.storage.get<number>(`joined:${playerId}`)) !== undefined) return;
      const round = await this.ctx.storage.get<Round>("round");
      if (round?.players?.some(player => player.id === playerId)) return;
    }
    if (!(await this.ctx.storage.get("hostId"))) {
      // Legacy hosts used the room's host token as their only credential.
      const hostToken = request.headers.get("X-Cuvo-Host-Token");
      const hostHash = hostToken && await this.ctx.storage.get<string>("hostHash");
      if (validHostToken || (hostToken && hostHash && /^[0-9a-f]{64}$/.test(hostToken) &&
          tokenMatches(hostHash, await hashToken(hostToken)))) return;
    }
    return json({ version: 1, error: "room_paused", expiresAt }, 423, { "Cache-Control": "no-store" });
  }

  private heartbeatExpiry(socket: WebSocket): number {
    const { heartbeatSince } = socket.deserializeAttachment() as Participant;
    if (heartbeatSince === undefined) return Infinity;
    return (this.ctx.getWebSocketAutoResponseTimestamp(socket)?.getTime() ?? heartbeatSince) + heartbeatTimeout;
  }

  private activeSockets(excluded?: WebSocket): WebSocket[] {
    const now = Date.now();
    return this.ctx.getWebSockets().filter(socket =>
      socket !== excluded && socket.readyState === WebSocket.OPEN && this.heartbeatExpiry(socket) > now);
  }

  private connected(excluded?: WebSocket): Participant[] {
    return this.activeSockets(excluded).map(socket => socket.deserializeAttachment() as Participant);
  }

  private async noteOffline(socket: WebSocket, left: boolean): Promise<void> {
    const participant = socket.deserializeAttachment() as Participant;
    if (!participant.authenticated || this.connected(socket).some(p => p.id === participant.id)) return;
    const key = `offline:${participant.id}`;
    const previous = await this.ctx.storage.get<OfflinePlayer>(key);
    if (!previous || (left && !previous.left)) {
      await this.ctx.storage.put(key, { since: previous?.since ?? Date.now(), left } satisfies OfflinePlayer);
    }
  }

  private async assignHost(id: string): Promise<void> {
    await this.ctx.storage.transaction(async transaction => {
      await transaction.put("hostId", id);
      await transaction.delete("hostDeadline");
    });
  }

  private async updateHost(excluded?: WebSocket): Promise<void> {
    const host = await this.ctx.storage.get<string>("hostId");
    if (!host) return;
    const connected = this.connected(excluded).filter(p => p.authenticated);
    const deadline = await this.ctx.storage.get<number>("hostDeadline");
    if (connected.some(p => p.id === host)) {
      if (deadline !== undefined) await this.assignHost(host);
    } else if (deadline === undefined) {
      const expires = Date.now() + reconnectWindow;
      await this.ctx.storage.transaction(async transaction => {
        await transaction.put("hostDeadline", expires);
      });
    } else if (Date.now() >= deadline && connected.length) {
      connected.sort((a, b) => (a.joinedAt ?? 0) - (b.joinedAt ?? 0));
      await this.assignHost(connected[0].id);
    }
  }

  async alarm(): Promise<void> {
    await this.ctx.blockConcurrencyWhile(async () => {
      for (const socket of this.ctx.getWebSockets()) {
        if (socket.readyState === WebSocket.OPEN && this.heartbeatExpiry(socket) <= Date.now()) {
          await this.noteOffline(socket, false);
          socket.close(4000, "heartbeat_timeout");
        }
      }
      const { expiresAt } = await this.roomAvailability();
      if (expiresAt !== undefined && expiresAt <= Date.now()) return;
      await this.updateHost();
      await this.broadcast();
    });
  }

  webSocketMessage(socket: WebSocket): void {
    socket.send(JSON.stringify({ version: 1, type: "error", error: "unsupported_message" }));
  }

  async webSocketClose(socket: WebSocket, _code: number, reason: string): Promise<void> {
    await this.ctx.blockConcurrencyWhile(async () => {
      await this.noteOffline(socket, reason === "leave");
      await this.roomAvailability(socket);
      await this.updateHost(socket);
      await this.broadcast(socket);
    });
  }

  async webSocketError(socket: WebSocket): Promise<void> {
    await this.ctx.blockConcurrencyWhile(async () => {
      await this.noteOffline(socket, false);
      await this.roomAvailability(socket);
      await this.updateHost(socket);
      await this.broadcast(socket);
    });
  }

  private async aliasTags(players: { id: string; name: string }[], hasTags: boolean): Promise<Record<string, number>> {
    const groups = new Map<string, Set<string>>();
    const ids = new Set<string>();
    for (const { id, name } of players) {
      const alias = name.normalize("NFC").toLowerCase();
      const group = groups.get(alias) ?? new Set<string>();
      group.add(id);
      groups.set(alias, group);
      ids.add(id);
    }
    const duplicates = [...new Set([...groups.values()].filter(group => group.size > 1).flatMap(group => [...group]))];
    if (!hasTags && !duplicates.length) return {};

    const tags = new Map<string, number>();
    const keys = [...ids].map(id => `aliasTag:${id}`);
    for (let start = 0; start < keys.length; start += 100) {
      for (const [key, tag] of await this.ctx.storage.get<number>(keys.slice(start, start + 100))) {
        tags.set(key.slice("aliasTag:".length), tag);
      }
    }
    const missing = duplicates.filter(id => !tags.has(id));
    if (missing.length) {
      const assigned = await this.ctx.storage.transaction(async transaction => {
        let next = await transaction.get<number>("nextAliasTag") ?? 1;
        const assigned = new Map<string, number>();
        for (const id of missing) {
          const key = `aliasTag:${id}`;
          const previous = await transaction.get<number>(key);
          const tag = previous ?? next++;
          if (previous === undefined) await transaction.put(key, tag);
          assigned.set(id, tag);
        }
        await transaction.put("nextAliasTag", next);
        return assigned;
      });
      for (const [id, tag] of assigned) tags.set(id, tag);
    }
    return Object.fromEntries(tags);
  }

  private async broadcast(excluded?: WebSocket): Promise<void> {
    const stored = await this.ctx.storage.get<Round | RoomStats | string | number>(["round", "playerStats", "category", "nextAliasTag"]);
    const saved = stored.get("round") as Round | undefined;
    const stats = stored.get("playerStats") as RoomStats | undefined ?? {};
    const round = saved ? roundWithStats(saved, stats) : null;
    const sockets = this.activeSockets(excluded);
    const host = await this.ctx.storage.get<string>("hostId");
    const participants = [...new Map(this.connected(excluded).map(participant => [participant.id, {
      id: participant.id, name: participant.name,
      role: host ? (participant.id === host ? "host" : "guest") : participant.role,
    }])).values()];
    const category = stored.get("category") as string | undefined ?? round?.category;
    const standings = [...(round?.players ?? []), ...(round?.nonRoundPlayers ?? [])];
    const aliasTags = await this.aliasTags([...participants, ...standings], stored.has("nextAliasTag"));
    const connectedIds = new Set(participants.map(p => p.id));
    const now = Date.now();
    const deadline = await this.ctx.storage.get<number>("hostDeadline");
    const deadlines = sockets.map(socket => this.heartbeatExpiry(socket));
    const expiresAt = await this.ctx.storage.get<number>("expiresAt");
    if (expiresAt !== undefined && expiresAt > now) deadlines.push(expiresAt);
    if (deadline !== undefined && deadline > now) deadlines.push(deadline);
    const presence: Record<string, string> = {};
    const absent = standings.filter(p => !connectedIds.has(p.id));
    for (let start = 0; start < absent.length; start += 100) {
      const group = absent.slice(start, start + 100);
      const records = await this.ctx.storage.get<OfflinePlayer>(group.map(p => `offline:${p.id}`));
      for (const player of group) {
        const offline = records.get(`offline:${player.id}`);
        if (offline?.left) presence[player.id] = "left";
        else if (offline && offline.since + reconnectWindow > now) {
          presence[player.id] = "reconnecting";
          deadlines.push(offline.since + reconnectWindow);
        } else presence[player.id] = "disconnected";
      }
    }
    const next = deadlines.reduce((earliest, candidate) => Math.min(earliest, candidate), Infinity);
    if (Number.isFinite(next)) {
      await this.ctx.storage.transaction(async transaction => {
        const current = await transaction.getAlarm();
        if (current === null || current <= Date.now() || current > next) await transaction.setAlarm(next);
      });
    }
    const message = JSON.stringify({ version: 1, type: "room_state", managedHost: true, participants, category, round,
      presence, aliasTags, hostReconnecting: deadline !== undefined && deadline > now });
    for (const socket of sockets) {
      try {
        socket.send(message);
      } catch {
        // A close event will update the remaining participants.
      }
    }
  }
}
