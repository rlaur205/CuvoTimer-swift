import { DurableObject } from "cloudflare:workers";
import { handleAuth, type AuthEnv } from "./auth";
import { standingsForStage, tournamentCuts, tournamentFinished, type Tournament } from "./tournament";
import { parseEditableResult, roomMark, type EditableRoomResult } from "./room-result";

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

type TournamentRole = "competitor" | "spectator";
interface TournamentMembership {
  defaultRole: TournamentRole;
  selection?: { edition: number; role: TournamentRole };
}

function tournamentRole(membership: TournamentMembership | undefined, edition: number): TournamentRole {
  return membership?.selection?.edition === edition
    ? membership.selection.role : membership?.defaultRole ?? "competitor";
}

async function tournamentCompetitors(
  storage: Pick<DurableObjectTransaction, "get">, ids: string[], edition: number, roster?: string[],
): Promise<Set<string>> {
  if (roster) return new Set(roster);
  const competitors = new Set<string>();
  for (let start = 0; start < ids.length; start += 100) {
    const group = ids.slice(start, start + 100);
    const memberships = await storage.get<TournamentMembership>(group.map(id => `tournamentMember:${id}`));
    for (const id of group) if (tournamentRole(memberships.get(`tournamentMember:${id}`), edition) === "competitor") competitors.add(id);
  }
  return competitors;
}

const reconnectWindow = 30_000;
const heartbeatTimeout = 45_000;
const roomEmptyTimeout = 2 * 60 * 60 * 1000;
const roomActivityTimeout = 5 * 60 * 60 * 1000;
const legacyEmptyTimeout = 24 * 60 * 60 * 1000;
type RoomClosure = "host" | "empty" | "inactive";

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
  editableResult?: EditableRoomResult;
  tournamentResult?: EditableRoomResult;
  excluded?: true;
  resultRemoved?: true;
}

type DnfReason = "inspection_timeout" | "interrupted" | "host_closed" | "player_removed" | "manual";

const playerRemovedCloseCode = 4003;

interface HistoryResult {
  roundNumber: number;
  milliseconds: number | null;
  category?: string;
  dnfReason?: DnfReason;
  inspectionPlusTwo?: true;
}

type StoredResult = Omit<HistoryResult, "roundNumber"> & { roundId: string; playerId: string; forced?: boolean; attemptId?: string; editableResult?: EditableRoomResult; tournamentResult?: EditableRoomResult };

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

function replaceResult(stats: PlayerStats, previous: RoundPlayer, result: HistoryResult): PlayerStats {
  return {
    ...stats,
    validCount: stats.validCount + Number(result.milliseconds !== null) - Number(previous.milliseconds !== null),
    totalMilliseconds: (BigInt(stats.totalMilliseconds) + BigInt(result.milliseconds ?? 0) -
      BigInt(previous.milliseconds ?? 0)).toString(),
    lastMilliseconds: result.milliseconds,
    lastIsDnf: result.milliseconds === null,
    recentResults: stats.recentResults?.map(entry => entry.roundNumber === result.roundNumber ? result : entry),
  };
}

function initialEditableResult(player: RoundPlayer): EditableRoomResult | undefined {
  if (player.milliseconds === null) return;
  return { baseMilliseconds: player.milliseconds - (player.inspectionPlusTwo ? 2000 : 0),
    originalInspectionPlusTwo: player.inspectionPlusTwo === true, penalty: "ok", revision: 0 };
}

function awardRound(round: Round, stats: RoomStats): boolean {
  const players = round.players ?? [];
  if (round.pointsAwarded || players.length === 0 || players.some(player => player.status !== "finished")) return false;
  const valid = players.filter(player => player.milliseconds !== null);
  const best = valid.reduce((minimum, player) => Math.min(minimum, Math.floor(player.milliseconds! / 10)), Infinity);
  const previousWinRounds: Record<string, number | null> = {};
  for (const player of valid) {
    if (Math.floor(player.milliseconds! / 10) !== best) continue;
    const summary = playerStats(player, stats, round.number ?? 1, round.category ?? "3x3");
    previousWinRounds[player.id] = summary.lastWinRound ?? null;
    savePlayerStats(stats, player, round.category ?? "3x3", { ...summary, points: (summary.points ?? 0) + 1, lastWinRound: round.number ?? 1 });
  }
  round.previousWinRounds = previousWinRounds;
  round.pointsAwarded = true;
  round.lastScoredRound = round.number ?? 1;
  return true;
}

function undoRoundAward(round: Round, stats: RoomStats): void {
  if (!round.pointsAwarded) return;
  const number = round.number ?? 1;
  const category = round.category ?? "3x3";
  for (const player of round.players ?? []) {
    const summary = playerStats(player, stats, number, category);
    if (summary.lastWinRound !== number || !summary.points) continue;
    savePlayerStats(stats, player, category, {
      ...summary, points: summary.points - 1, lastWinRound: round.previousWinRounds?.[player.id] ?? undefined,
    });
  }
  round.pointsAwarded = false;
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
  const roster = (round.players ?? []).filter(player => !player.excluded);
  const rosterIds = new Set(roster.map(player => player.id));
  const summarize = ({ attemptId: _attemptId, editableResult, tournamentResult, ...player }: RoundPlayer) => {
    const summary = playerStats(player, stats, number, category);
    const count = BigInt(summary.validCount);
    const averageMilliseconds = count === 0n ? null
      : Number((BigInt(summary.totalMilliseconds) + count / 2n) / count);
    const edit = player.status === "finished" && !player.excluded && !player.resultRemoved
      ? editableResult ?? tournamentResult ?? initialEditableResult(player) : undefined;
    return { ...player, ...(edit ? { editableResult: edit, ...(round.tournament ? { tournamentResult: edit } : {}) } : {}),
      solveCount: summary.solveCount, averageMilliseconds,
      lastMilliseconds: summary.lastMilliseconds, lastIsDnf: summary.lastIsDnf,
      recentResults: summary.recentResults, points: summary.points ?? 0,
      lastWinRound: summary.lastWinRound ?? null };
  };
  const nonRoundPlayers = Object.entries(stats).flatMap(([id, entry]) =>
    !rosterIds.has(id) && entry.name && hasHistory(entry)
      ? [summarize({ id, name: entry.name, role: "guest", status: "ready", milliseconds: null })] : []);
  const { previousWinRounds: _previousWinRounds, ...publicRound } = round;
  return {
    ...publicRound,
    number,
    category,
    inspection: round.inspection ?? false,
    lastScoredRound: round.lastScoredRound ?? null,
    players: roster.map(summarize),
    nonRoundPlayers,
    resultRevision: round.resultRevision ?? round.tournamentRevision ?? 0,
    ...(round.tournament ? { tournamentRevision: round.resultRevision ?? round.tournamentRevision ?? 0, tournament: { ...round.tournament,
      finished: tournamentFinished(round.tournament),
      standings: tournamentFinished(round.tournament) ? round.tournament.completed.at(-1)!.standings
        : tournamentStandings(round, stats, false),
    } } : {}),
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
  previousWinRounds?: Record<string, number | null>;
  lastScoredRound?: number | null;
  moderationRevision?: number;
  tournament?: Tournament;
  tournamentRevision?: number;
  resultRevision?: number;
}

interface TournamentRestart {
  edition: number;
  firstRound: number;
  finishedRoundId: string;
}

function tournamentStandings(round: Round, stats: RoomStats, final: boolean) {
  const tournament = round.tournament!;
  const first = (round.number ?? 1) - tournament.attempt + 1;
  return standingsForStage(
    (round.players ?? []).map(({ id, name }) => ({ id, name })),
    id => (stats[id]?.categories?.[round.category ?? "3x3"] ?? stats[id])?.recentResults
      ?.filter(result => result.roundNumber >= first).reverse()
      .map(({ milliseconds, inspectionPlusTwo }) => ({ milliseconds, inspectionPlusTwo })) ?? [],
    tournament.attemptCount, final,
  );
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
    const tournament = url.pathname === "/v1/tournaments" || url.pathname.startsWith("/v1/tournaments/");
    if ((url.pathname === "/v1/rooms" || url.pathname === "/v1/tournaments") && request.method === "POST") {
      const payload = await readPayload(request);
      if ((tournament || payload?.category !== undefined) && (typeof payload?.category !== "string" || !categories.has(payload.category))) {
        return json({ version: 1, error: "invalid_category" }, 400);
      }
      for (let attempt = 0; attempt < 10; attempt++) {
        const code = (tournament ? "T-" : "") + randomRoomCode();
        const hostToken = randomHex(32);
        const room = env.ROOMS.get(env.ROOMS.idFromName(code));
        const response = await room.fetch(new Request("https://room/internal/create", {
          method: "POST", headers: { "X-Cuvo-Host-Hash": await hashToken(hostToken), "Content-Type": "application/json" },
          body: JSON.stringify({ category: payload?.category, tournament }),
        }));
        if (response.status === 409) continue;
        if (!response.ok) return json({ version: 1, error: "room_creation_failed" }, 500);
        return json({ version: 1, code, hostToken }, 201);
      }
      return json({ version: 1, error: "room_creation_failed" }, 503);
    }

    const match = url.pathname.match(/^\/v1\/(?:rooms|tournaments)\/([^/]+)(?:\/(connect|host|close|moderation|rematch|role|round(?:\/status|\/result)?|history\/[^/]+))?$/);
    const action = match?.[2];
    const read = request.method === "GET" && (!action || action === "connect" || action.startsWith("history/"));
    const write = request.method === "POST" && (["host", "close", "moderation", "rematch", "role"].includes(action ?? "") || action?.startsWith("round"));
    if (match && (read || write)) {
      if (tournament && match[2] === "moderation") return json({ version: 1, error: "not_found" }, 404);
      if (!tournament && (action === "rematch" || action === "role")) return json({ version: 1, error: "not_found" }, 404);
      const entered = match[1].toUpperCase();
      const tournamentCode = entered.startsWith("T-") && shortCodePattern.test(entered.slice(2)) ? entered : null;
      const code = tournament ? tournamentCode : normalizeCode(match[1]);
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
      const tournament = payload?.tournament === true;
      const created = await this.ctx.storage.transaction(async transaction => {
        if (await transaction.get<boolean>("created") || await transaction.get("closedReason")) return false;
        const now = Date.now();
        const expiresAt = now + roomEmptyTimeout;
        await transaction.put({ created: true, hostHash, expiresAt, activityDeadline: now + roomActivityTimeout,
          ...(category ? { category } : {}),
          ...(tournament ? { tournamentRoom: true } : {}) });
        await transaction.setAlarm(expiresAt);
        return true;
      });
      if (!created) return json({ version: 1, error: "room_exists" }, 409);
      return json({ version: 1 });
    }
    const closed = await this.checkClosure();
    if (closed) return this.closedRoom(closed);
    if (!(await this.ctx.storage.get<boolean>("created"))) {
      return json({ version: 1, error: "room_not_found" }, 404);
    }
    if (url.pathname === "/internal/status" && request.method === "GET") {
      return this.ctx.blockConcurrencyWhile(async () => {
        const closed = await this.checkClosure();
        if (closed) return this.closedRoom(closed);
        const availability = await this.roomAvailability();
        const error = await this.accessError(availability, request);
        if (error) return error;
        return json({ version: 1, code: request.headers.get("X-Cuvo-Room-Code"),
          ...(availability.paused ? { paused: true, expiresAt: availability.expiresAt } : {}) },
          200, { "Cache-Control": "no-store" });
      });
    }
    if (url.pathname.endsWith("/close") && request.method === "POST") return this.closeByHost(request);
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
        const closed = await this.closureInTransaction(transaction);
        if (closed) return { error: this.closureError(closed), status: 410 } as const;
        const round = await transaction.get<Round>("round");
        if (!round) return { error: "round_not_found", status: 404 } as const;
        const player = round.players?.find(entry => entry.id === playerId && !entry.resultRemoved && !entry.excluded);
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
        const erasedThrough = await transaction.get<number>(`historyErasedThrough:${playerId}`) ?? 0;
        const first = (await transaction.get<TournamentRestart>("tournamentRestart"))?.firstRound ?? 1;
        const start = Math.max(first, end - 95, erasedThrough + 1);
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
        return { results, nextBefore: start > Math.max(first, erasedThrough + 1) ? start : null } as const;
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
        const closed = await this.closureInTransaction(transaction);
        if (closed) return { error: this.closureError(closed), status: 410 } as const;
        const host = await transaction.get<string>("hostId");
        const legacyHost = await transaction.get<string>("legacyHostId");
        const hostHash = await transaction.get<string>("hostHash");
        const legacyAuthorized = credential && hostHash && tokenMatches(hostHash, credential) && (!host || host === legacyHost);
        if (!(host && host === playerId) && !legacyAuthorized) {
          return { error: "invalid_host_token", status: 403 } as const;
        }
        const players = new Map<string, RoundPlayer>();
        const restart = await transaction.get<TournamentRestart>("tournamentRestart");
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
        const tournamentRoom = await transaction.get<boolean>("tournamentRoom") === true;
        const inspection = tournamentRoom || (typeof payload?.inspection === "boolean" ? payload.inspection : existing?.inspection ?? false);
        let tournament = existing?.tournament;
        if (!validScramble(scramble, category)) return { error: "invalid_scramble", status: 400 } as const;
        if (!existing && previousRoundId !== undefined) return { error: "round_conflict", status: 409 } as const;
        if (tournamentRoom && !existing) {
          const competitors = await tournamentCompetitors(transaction, [...players.keys()], restart?.edition ?? 0);
          for (const id of players.keys()) if (!competitors.has(id)) players.delete(id);
          const cuts = tournamentCuts(payload?.cuts, players.size);
          if (restart && payload?.tournamentEdition !== restart.edition) {
            return { error: "tournament_restart_conflict", status: 409 } as const;
          }
          const roleRevision = await transaction.get<number>("tournamentRoleRevision") ?? 0;
          if (payload?.tournamentRoleRevision !== undefined && payload.tournamentRoleRevision !== roleRevision) {
            return { error: "invalid_tournament_format", status: 409 } as const;
          }
          if (!hostConnected || payload?.entrantCount !== players.size || !cuts) return { error: "invalid_tournament_format", status: 409 } as const;
          tournament = { cuts, stage: 1, attempt: 1, attemptCount: category === "6x6" || category === "7x7" ? 3 : 5,
            completed: [], ...(restart ? { edition: restart.edition } : {}) };
          await transaction.put("tournamentRoster", [...players.keys()]);
        }
        if (existing) {
          if (previousRoundId === undefined || existing.previousRoundId === previousRoundId) {
            return { round: roundWithStats(existing, stats) } as const;
          }
          if (existing.id !== previousRoundId) return { error: "round_conflict", status: 409 } as const;
          if (tournament && tournamentFinished(tournament)) return { round: roundWithStats(existing, stats) } as const;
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
          if (tournament) {
            players.clear();
            const lastAttempt = tournament.attempt === tournament.attemptCount;
            const priorPlayers = existing.players ?? [];
            let eligible = new Set(priorPlayers.map(player => player.id));
            if (lastAttempt) {
              const standings = tournamentStandings(existing, stats, true);
              tournament = { ...tournament, completed: [...tournament.completed, { stage: tournament.stage, standings }] };
              if (tournamentFinished(tournament)) {
                existing.tournament = tournament;
                await transaction.put({ round: existing, activityDeadline: Date.now() + roomActivityTimeout });
                return { round: roundWithStats(existing, stats) } as const;
              }
              eligible = new Set(standings.slice(0, tournament.cuts[tournament.stage - 1]).map(player => player.id));
              tournament = { ...tournament, stage: tournament.stage + 1, attempt: 1 };
            } else {
              tournament = { ...tournament, attempt: tournament.attempt + 1 };
            }
            for (const player of priorPlayers) {
              if (eligible.has(player.id)) {
                players.set(player.id, { id: player.id, name: player.name, role: player.id === host ? "host" : "guest",
                  status: "ready", milliseconds: null });
              }
            }
          }
          let statsChanged = !tournament && awardRound(existing, stats);
          for (const player of existing.players ?? []) {
            const summary = stats[player.id];
            if (summary && !summary.name && hasHistory(summary)) {
              summary.name = player.name;
              statsChanged = true;
            }
          }
          if (statsChanged) await transaction.put("playerStats", stats);
        }
        const created: Round = { id: crypto.randomUUID(), scramble, category, inspection,
          number: existing ? (existing.number ?? 1) + 1 : restart?.firstRound ?? 1,
          ...(existing ? { previousRoundId: existing.id, lastScoredRound: existing.lastScoredRound ?? null, moderationRevision: existing.moderationRevision } : {}),
          attemptProtocol: 1, players: [...players.values()], ...(tournament ? { tournament } : {}) };
        await transaction.put({ round: created, category, activityDeadline: Date.now() + roomActivityTimeout });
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
      const rawEdit = payload?.editableResult ?? payload?.tournamentResult;
      const edit = parseEditableResult(rawEdit);
      const predicted = edit && roomMark(edit);
      if (rawEdit !== undefined &&
          (!isResult || !edit || predicted?.milliseconds !== (isDnf ? null : milliseconds) ||
           predicted?.inspectionPlusTwo !== inspectionPlusTwo || dnfReason !== undefined)) {
        return json({ version: 1, error: "invalid_result" }, 400);
      }
      const isCorrection = edit !== undefined && edit.revision > 0;
      const playerId = await hashToken(playerToken);
      const outcome = await this.ctx.storage.transaction(async transaction => {
        const closed = await this.closureInTransaction(transaction);
        if (closed) return { error: this.closureError(closed), status: 410 } as const;
        if ((await transaction.get<Record<string, string>>("removedPlayers"))?.[playerId]) {
          return { error: "player_removed", status: 403 } as const;
        }
        const saved = await transaction.get<Round>("round");
        if (!saved || saved.id !== roundId) {
          if (!isResult) return { error: "round_not_found", status: 404 } as const;
          if (!saved) return await transaction.get<TournamentRestart>("tournamentRestart")
            ? { error: "round_closed", status: 409 } as const
            : { error: "round_not_found", status: 404 } as const;
          const number = await transaction.get<number>(`roundNumber:${roundId}`);
          const erasedThrough = await transaction.get<number>(`historyErasedThrough:${playerId}`) ?? 0;
          const first = (await transaction.get<TournamentRestart>("tournamentRestart"))?.firstRound ?? 1;
          const receipt = number === undefined || number < first || number <= erasedThrough ? undefined :
            await transaction.get<StoredResult>(`result:${number}:${playerId}`);
          if (receipt?.roundId !== roundId || receipt.forced ||
              (receipt.attemptId !== undefined && receipt.attemptId !== attemptId && !(isCorrection && !attemptId)) ||
              (isCorrection && (receipt.editableResult ?? receipt.tournamentResult)?.revision !== edit.revision) ||
              receipt.milliseconds !== (isDnf ? null : milliseconds) || receipt.inspectionPlusTwo !== inspectionPlusTwo) {
            return { error: "round_closed", status: 409 } as const;
          }
          const stats = await transaction.get<RoomStats>("playerStats") ?? {};
          return { round: roundWithStats(saved, stats) } as const;
        }
        const round = { ...saved, players: saved.players ?? [] };
        const player = round.players.find(entry => entry.id === playerId);
        if (!player) return { error: "not_round_player", status: 403 } as const;
        if (player.excluded || player.resultRemoved) return { error: "round_closed", status: 409 } as const;
        if (!isResult && requestedStatus === "inspecting" && !round.inspection) return { error: "inspection_disabled", status: 409 } as const;
        const correctionWithoutAttempt = isCorrection && player.status === "finished" && !attemptId;
        if (player.attemptId !== undefined && player.attemptId !== attemptId && !correctionWithoutAttempt) {
          return { error: "attempt_conflict", status: 409 } as const;
        }
        if (round.attemptProtocol === 1 && attemptId === undefined && !correctionWithoutAttempt) {
          return { error: "attempt_required", status: 409 } as const;
        }
        const stats = await transaction.get<RoomStats>("playerStats") ?? {};
        const finished = player.status === "finished";
        if (isResult && (!finished || isCorrection)) {
          if ((dnfReason === "inspection_timeout" || (edit?.originalInspectionPlusTwo ?? inspectionPlusTwo)) && !round.inspection) {
            return { error: "inspection_disabled", status: 409 } as const;
          }
          const existingEdit = finished ? player.editableResult ?? player.tournamentResult ?? initialEditableResult(player) : undefined;
          if (isCorrection && (round.tournament && tournamentFinished(round.tournament) ||
              (finished && (!existingEdit || existingEdit.baseMilliseconds !== edit.baseMilliseconds ||
                existingEdit.originalInspectionPlusTwo !== edit.originalInspectionPlusTwo)))) {
            return { error: "round_closed", status: 409 } as const;
          }
          if (existingEdit && edit && edit.revision <= existingEdit.revision) {
            return { round: roundWithStats(round, stats) } as const;
          }
          const result = isDnf ? null : milliseconds as number;
          const reason = isDnf && edit?.penalty === "dnf" ? "manual"
            : dnfReason === "inspection_timeout" || dnfReason === "interrupted" ? dnfReason : undefined;
          const category = round.category ?? "3x3";
          const number = round.number ?? 1;
          if (finished && !round.tournament) undoRoundAward(round, stats);
          const summary = playerStats(player, stats, number, category);
          const entry: HistoryResult = { roundNumber: number, milliseconds: result,
            ...(category === "3x3" ? {} : { category }), ...(reason ? { dnfReason: reason } : {}),
            ...(inspectionPlusTwo ? { inspectionPlusTwo } : {}) };
          savePlayerStats(stats, player, category, finished ? replaceResult(summary, player, entry)
            : recordResult(summary, result, number, category, reason, inspectionPlusTwo));
          player.attemptId ??= attemptId;
          player.status = "finished";
          player.milliseconds = result;
          player.inspectionPlusTwo = inspectionPlusTwo;
          player.editableResult = edit ?? initialEditableResult(player);
          delete player.tournamentResult;
          round.resultRevision = (round.resultRevision ?? round.tournamentRevision ?? 0) + 1;
          if (!round.tournament) awardRound(round, stats);
          const { roundNumber: _number, ...stored } = entry;
          await transaction.put(`result:${number}:${playerId}`, {
            ...stored, roundId: round.id, playerId, attemptId: player.attemptId,
            ...(player.editableResult && player.editableResult.revision > 0 ? { editableResult: player.editableResult } : {}),
          } satisfies StoredResult);
          await transaction.put({ round, playerStats: stats, activityDeadline: Date.now() + roomActivityTimeout });
        } else if (!finished) {
          // The first status or result claims the attempt in the same transaction as the update.
          const previousStatus = player.status;
          const previousAttempt = player.attemptId;
          player.attemptId ??= attemptId;
          if (requestedStatus === "solving") player.status = "solving";
          else if (requestedStatus === "inspecting" && player.status === "ready") player.status = "inspecting";
          if (previousStatus !== player.status) {
            await transaction.put({ round, activityDeadline: Date.now() + roomActivityTimeout });
          } else if (previousAttempt !== player.attemptId) {
            await transaction.put("round", round);
          }
        }
        return { round: roundWithStats(round, stats) } as const;
      });
      if ("error" in outcome) return json({ version: 1, error: outcome.error }, outcome.status);
      await this.broadcast();
      return json({ version: 1, round: outcome.round });
    }
    if (url.pathname.endsWith("/rematch") && request.method === "POST") return this.rematch(request);
    if (url.pathname.endsWith("/role") && request.method === "POST") return this.changeTournamentRole(request);
    if (url.pathname.endsWith("/host") && request.method === "POST") {
      const token = request.headers.get("X-Cuvo-Player-Token");
      if (!token || !/^[0-9a-f]{64}$/.test(token)) return json({ version: 1, error: "invalid_player_token" }, 403);
      const requester = await hashToken(token);
      const target = (await readPayload(request))?.playerId;
      if (typeof target !== "string" || !/^[0-9a-f]{64}$/.test(target) || requester === target) {
        return json({ version: 1, error: "invalid_successor" }, 400);
      }
      return this.ctx.blockConcurrencyWhile(async () => {
        const closed = await this.checkClosure();
        if (closed) return this.closedRoom(closed);
        const connected = this.connected().filter(p => p.authenticated);
        if (await this.ctx.storage.get("hostId") !== requester || !connected.some(p => p.id === requester)) {
          return json({ version: 1, error: "not_host" }, 403);
        }
        if (!connected.some(p => p.id === target)) {
          return json({ version: 1, error: "successor_disconnected" }, 409);
        }
        if (await this.ctx.storage.get<boolean>("tournamentRoom")) {
          const candidates = await this.tournamentHostCandidates(connected);
          if (!candidates.has(target)) return json({ version: 1, error: "invalid_successor" }, 409);
        }
        await this.assignHost(target);
        await this.broadcast();
        return json({ version: 1 });
      });
    }
    if (url.pathname.endsWith("/moderation") && request.method === "POST") return this.moderate(request);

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
    const isTournament = url.pathname.startsWith("/v1/tournaments/");
    const watching = request.headers.get("X-Cuvo-Spectator") === "1";
    if (playerToken === null ? isTournament : !/^[0-9a-f]{64}$/.test(playerToken)) {
      return json({ version: 1, error: "invalid_player_token" }, 403);
    }
    const id = playerToken ? await hashToken(playerToken) : crypto.randomUUID();
    return this.ctx.blockConcurrencyWhile(async () => {
      const closed = await this.checkClosure();
      if (closed) return this.closedRoom(closed);
      const availability = await this.roomAvailability();
      const error = await this.accessError(availability, request, id, role === "host");
      if (error) return error;
      if (availability.paused && !isTournament && await this.ctx.storage.get("hostId")) {
        await this.ctx.storage.put("hostDeadline", Date.now() + reconnectWindow);
      }
      await this.updateHost();
      const pair = new WebSocketPair();
      const [client, server] = Object.values(pair);
      let joinedAt = Date.now();
      if (playerToken) {
        const admission = await this.ctx.storage.transaction(async transaction => {
          const closed = await this.closureInTransaction(transaction);
          if (closed) return { closed } as const;
          const joinedKey = `joined:${id}`;
          const previousJoin = await transaction.get<number>(joinedKey);
          const joinedAt = previousJoin ?? Date.now();
          const joined: Record<string, number | TournamentMembership> = { [joinedKey]: joinedAt };
          if (isTournament) {
            if (!await this.tournamentAdmits(transaction, id, watching)) return { late: true } as const;
            const memberKey = `tournamentMember:${id}`;
            if (previousJoin === undefined) {
              joined[memberKey] = { defaultRole: watching ? "spectator" : "competitor" };
            } else if (watching) {
              const roster = await transaction.get<string[]>("tournamentRoster");
              if (roster && !roster.includes(id)) {
                const edition = (await transaction.get<TournamentRestart>("tournamentRestart"))?.edition ?? 0;
                const member = await transaction.get<TournamentMembership>(memberKey);
                joined[memberKey] = {
                  defaultRole: member?.defaultRole ?? "competitor", selection: { edition, role: "spectator" },
                };
              }
            }
          }
          await transaction.put(joined);
          return { joinedAt } as const;
        });
        if (admission.closed) return this.closedRoom(admission.closed);
        if (admission.joinedAt === undefined) return this.tournamentStarted();
        joinedAt = admission.joinedAt;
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
      await this.broadcast(undefined, { includePreviousFor: url.pathname.startsWith("/v1/tournaments/") ? server : undefined });
      return new Response(null, { status: 101, webSocket: client });
    });
  }

  private closureError(reason: RoomClosure): "room_closed" | "room_expired" {
    return reason === "host" ? "room_closed" : "room_expired";
  }

  private closedRoom(reason: RoomClosure): Response {
    return json({ version: 1, error: this.closureError(reason) }, 410, { "Cache-Control": "no-store" });
  }

  private async closureInTransaction(transaction: DurableObjectTransaction): Promise<RoomClosure | undefined> {
    const values = await transaction.get<RoomClosure | number | boolean>(
      ["closedReason", "created", "expiresAt", "activityDeadline"]);
    const closed = values.get("closedReason") as RoomClosure | undefined;
    if (closed || !values.get("created")) return closed;
    const now = Date.now();
    let empty = values.get("expiresAt") as number | undefined;
    let activity = values.get("activityDeadline") as number | undefined;
    if (activity === undefined) {
      // Old rooms only recorded the empty-room deadline, using a 24-hour interval.
      activity = now + roomActivityTimeout;
      if (empty !== undefined) empty += roomEmptyTimeout - legacyEmptyTimeout;
      await transaction.put({ activityDeadline: activity, ...(empty !== undefined ? { expiresAt: empty } : {}) });
      const next = Math.min(empty ?? Infinity, activity);
      const current = await transaction.getAlarm();
      if (current === null || current > next) await transaction.setAlarm(next);
    }
    const reason = empty !== undefined && empty <= activity && empty <= now ? "empty"
      : activity <= now ? "inactive" : undefined;
    if (reason) {
      await transaction.put("closedReason", reason);
      await transaction.setAlarm(now);
    }
    return reason;
  }

  private async checkClosure(): Promise<RoomClosure | undefined> {
    return this.ctx.storage.transaction(transaction => this.closureInTransaction(transaction));
  }

  private async closeByHost(request: Request): Promise<Response> {
    const token = request.headers.get("X-Cuvo-Player-Token");
    if (!token || !/^[0-9a-f]{64}$/.test(token)) return json({ version: 1, error: "invalid_player_token" }, 403);
    const requester = await hashToken(token);
    return this.ctx.blockConcurrencyWhile(async () => {
      const result = await this.ctx.storage.transaction(async transaction => {
        const closed = await this.closureInTransaction(transaction);
        if (closed) return this.closedRoom(closed);
        if (await transaction.get("hostId") !== requester ||
            !this.connected().some(player => player.authenticated && player.id === requester)) {
          return json({ version: 1, error: "not_host" }, 403);
        }
        await transaction.put("closedReason", "host" satisfies RoomClosure);
        await transaction.setAlarm(Date.now());
        return null;
      });
      if (result) return result;
      await this.purgeClosedRoom("host");
      return json({ version: 1 });
    });
  }

  private async purgeClosedRoom(reason: RoomClosure): Promise<void> {
    const event = JSON.stringify({ version: 1, type: "room_closed", participants: [], reason });
    for (const socket of this.ctx.getWebSockets()) {
      if (socket.readyState !== WebSocket.OPEN) continue;
      try {
        socket.send(event);
        socket.close(reason === "host" ? 4004 : 4005, this.closureError(reason));
      } catch { /* The socket already disconnected. */ }
    }
    await this.ctx.storage.transaction(async transaction => {
      const keys = [...(await transaction.list({ limit: 128 })).keys()];
      const data = keys.filter(key => key !== "closedReason");
      if (data.length) await transaction.delete(data);
      if (keys.length === 128) await transaction.setAlarm(Date.now() + 1);
      else await transaction.deleteAlarm();
    });
  }

  private async rematch(request: Request): Promise<Response> {
    const token = request.headers.get("X-Cuvo-Player-Token");
    if (!token || !/^[0-9a-f]{64}$/.test(token)) return json({ version: 1, error: "invalid_player_token" }, 403);
    const requester = await hashToken(token);
    const roundId = (await readPayload(request))?.roundId;
    if (typeof roundId !== "string" || !/^[0-9a-f-]{36}$/.test(roundId)) {
      return json({ version: 1, error: "invalid_round" }, 400);
    }
    return this.ctx.blockConcurrencyWhile(async () => {
      const outcome = await this.ctx.storage.transaction(async transaction => {
        const closed = await this.closureInTransaction(transaction);
        if (closed) return { error: this.closureError(closed), status: 410 } as const;
        if (!await transaction.get<boolean>("tournamentRoom")) return { error: "not_found", status: 404 } as const;
        if (await transaction.get("hostId") !== requester ||
            !this.connected().some(player => player.authenticated && player.id === requester)) {
          return { error: "not_host", status: 403 } as const;
        }
        const round = await transaction.get<Round>("round");
        const restart = await transaction.get<TournamentRestart>("tournamentRestart");
        if (!round && restart?.finishedRoundId === roundId) return {};
        if (!round?.tournament || round.id !== roundId || !tournamentFinished(round.tournament)) {
          return { error: "tournament_not_finished", status: 409 } as const;
        }
        const next = {
          edition: (restart?.edition ?? 0) + 1,
          firstRound: (round.number ?? 1) + 1,
          finishedRoundId: round.id,
        } satisfies TournamentRestart;
        await transaction.put({
          tournamentRestart: next, previousTournament: round.tournament, activityDeadline: Date.now() + roomActivityTimeout,
        });
        await transaction.delete(["round", "playerStats", "tournamentRoster"]);
        return {};
      });
      if ("error" in outcome && outcome.error) return json({ version: 1, error: outcome.error }, outcome.status);
      await this.broadcast(undefined, { includePreviousFor: "all" });
      return json({ version: 1 });
    });
  }

  private async changeTournamentRole(request: Request): Promise<Response> {
    const token = request.headers.get("X-Cuvo-Player-Token");
    if (!token || !/^[0-9a-f]{64}$/.test(token)) return json({ version: 1, error: "invalid_player_token" }, 403);
    const requester = await hashToken(token);
    const payload = await readPayload(request);
    const target = payload?.playerId;
    const role = payload?.role;
    if (typeof target !== "string" || !/^[0-9a-f]{64}$/.test(target) ||
        (role !== "competitor" && role !== "spectator")) {
      return json({ version: 1, error: "invalid_tournament_role" }, 400);
    }
    return this.ctx.blockConcurrencyWhile(async () => {
      const result = await this.ctx.storage.transaction(async transaction => {
        const closed = await this.closureInTransaction(transaction);
        if (closed) return { error: this.closureError(closed), status: 410 } as const;
        if (!await transaction.get<boolean>("tournamentRoom")) return { error: "not_found", status: 404 } as const;
        const connected = this.connected().filter(player => player.authenticated);
        if (!connected.some(player => player.id === requester) ||
            (requester !== target && await transaction.get("hostId") !== requester)) {
          return { error: "role_forbidden", status: 403 } as const;
        }
        if (!connected.some(player => player.id === target)) return { error: "player_not_connected", status: 409 } as const;
        const edition = (await transaction.get<TournamentRestart>("tournamentRestart"))?.edition ?? 0;
        if (await transaction.get("round") || payload?.tournamentEdition !== edition) {
          return { error: "tournament_roles_locked", status: 409 } as const;
        }
        const key = `tournamentMember:${target}`;
        const membership = await transaction.get<TournamentMembership>(key);
        if (tournamentRole(membership, edition) !== role) {
          const roleRevision = await transaction.get<number>("tournamentRoleRevision") ?? 0;
          await transaction.put({
            [key]: { defaultRole: membership?.defaultRole ?? "competitor", selection: { edition, role } } satisfies TournamentMembership,
            tournamentRoleRevision: roleRevision + 1,
          });
        }
        return {};
      });
      if ("error" in result && result.error) return json({ version: 1, error: result.error }, result.status);
      await this.updateHost();
      await this.broadcast();
      return json({ version: 1 });
    });
  }

  private async moderate(request: Request): Promise<Response> {
    const token = request.headers.get("X-Cuvo-Player-Token");
    if (!token || !/^[0-9a-f]{64}$/.test(token)) return json({ version: 1, error: "invalid_player_token" }, 403);
    const requester = await hashToken(token);
    const payload = await readPayload(request);
    const target = payload?.playerId;
    const action = payload?.action;
    if (typeof target !== "string" || !/^[0-9a-f]{64}$/.test(target) || target === requester ||
        (action !== "remove" && action !== "erase" && action !== "readmit") ||
        (payload?.eraseStats !== undefined && (action !== "remove" || typeof payload.eraseStats !== "boolean"))) {
      return json({ version: 1, error: "invalid_moderation" }, 400);
    }
    const erase = action === "erase" || payload?.eraseStats === true;
    const outcome = await this.ctx.blockConcurrencyWhile(async () => {
      const closed = await this.checkClosure();
      if (closed) return { error: this.closureError(closed), status: 410 } as const;
      const connected = this.connected().filter(player => player.authenticated);
      const active = connected.find(player => player.id === target);
      const result = await this.ctx.storage.transaction(async transaction => {
        if (await transaction.get("hostId") !== requester || !connected.some(player => player.id === requester)) {
          return { error: "not_host", status: 403 } as const;
        }
        const removed = await transaction.get<Record<string, string>>("removedPlayers") ?? {};
        if (action === "readmit") {
          if (!removed[target]) return { error: "player_not_removed", status: 409 } as const;
          delete removed[target];
          await transaction.put("removedPlayers", removed);
          return { erasedThrough: null } as const;
        }
        const round = await transaction.get<Round>("round");
        const stats = await transaction.get<RoomStats>("playerStats") ?? {};
        const player = round?.players?.find(entry => entry.id === target);
        const number = round?.number ?? (round ? 1 : 0);
        const category = round?.category ?? "3x3";
        const name = active?.name ?? player?.name ?? stats[target]?.name ?? removed[target];
        if (!name) return { error: "player_not_found", status: 404 } as const;
        const keepAttempt = action === "erase" && active !== undefined && player !== undefined && !player.excluded;
        let erasedThrough: number | null = null;
        if (erase) {
          erasedThrough = keepAttempt && player.status !== "finished" ? number - 1 : number;
          const key = `historyErasedThrough:${target}`;
          erasedThrough = Math.max(erasedThrough, await transaction.get<number>(key) ?? 0);
          await transaction.put(key, erasedThrough);
          delete stats[target];
          if (player && (player.status === "finished" || !keepAttempt)) {
            player.status = "finished";
            player.milliseconds = null;
            player.resultRemoved = true;
            delete player.inspectionPlusTwo;
            delete player.editableResult;
            delete player.tournamentResult;
          }
        }
        if (action === "remove") {
          removed[target] = name;
          await transaction.put("removedPlayers", removed);
          if (round && player && player.status !== "finished") {
            savePlayerStats(stats, player, category,
              recordResult(playerStats(player, stats, number, category), null, number, category, "player_removed"));
            player.status = "finished";
            player.milliseconds = null;
            await transaction.put(`result:${number}:${target}`,
              { roundId: round.id, playerId: target, milliseconds: null, forced: true, dnfReason: "player_removed",
                ...(category === "3x3" ? {} : { category }) });
          } else if (!erase && round && player && !player.resultRemoved && player.milliseconds !== null) {
            const key = `result:${number}:${target}`;
            if (!(await transaction.get<StoredResult>(key))) {
              savePlayerStats(stats, player, category, playerStats(player, stats, number, category));
              await transaction.put(key, { roundId: round.id, playerId: target, milliseconds: player.milliseconds,
                ...(category === "3x3" ? {} : { category }), ...(player.inspectionPlusTwo ? { inspectionPlusTwo: true } : {}) });
            }
          }
        }
        if (player && !keepAttempt) player.excluded = true;
        if (round) {
          round.moderationRevision = (round.moderationRevision ?? 0) + 1;
          awardRound(round, stats);
          await transaction.put("round", round);
          await transaction.put("playerStats", stats);
        }
        return { erasedThrough } as const;
      });
      if ("error" in result) return result;
      if (action === "remove") {
        for (const socket of this.activeSockets()) {
          const participant = socket.deserializeAttachment() as Participant;
          if (participant.id === target) socket.close(playerRemovedCloseCode, "player_removed");
        }
      }
      await this.broadcast();
      return result;
    });
    if ("error" in outcome) return json({ version: 1, error: outcome.error }, outcome.status);
    if (outcome.erasedThrough !== null) await this.eraseHistory(target, outcome.erasedThrough);
    return json({ version: 1 });
  }

  private async eraseHistory(playerId: string, through: number): Promise<void> {
    let startAfter: string | undefined;
    do {
      const batch = await this.ctx.storage.list<StoredResult>({ prefix: "result:", startAfter, limit: 128 });
      const keys = [...batch.keys()];
      const erased = keys.filter(key => {
        const [, number, id] = key.split(":");
        return id === playerId && Number(number) <= through;
      });
      if (erased.length) await this.ctx.storage.delete(erased);
      startAfter = keys.length === 128 ? keys.at(-1) : undefined;
    } while (startAfter !== undefined);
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
      const deadline = Date.now() + roomEmptyTimeout;
      await this.ctx.storage.transaction(async transaction => {
        await transaction.put("expiresAt", deadline);
        const current = await transaction.getAlarm();
        if (current === null || current > deadline) await transaction.setAlarm(deadline);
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
    if (expiresAt !== undefined && expiresAt <= Date.now()) return this.closedRoom("empty");
    const playerToken = request.headers.get("X-Cuvo-Player-Token");
    playerId ??= playerToken && /^[0-9a-f]{64}$/.test(playerToken) ? await hashToken(playerToken) : undefined;
    if (playerId && (await this.ctx.storage.get<Record<string, string>>("removedPlayers"))?.[playerId]) {
      return json({ version: 1, error: "player_removed" }, 403, { "Cache-Control": "no-store" });
    }
    if (await this.ctx.storage.get<boolean>("tournamentRoom") &&
        !await this.tournamentAdmits(this.ctx.storage, playerId, request.headers.get("X-Cuvo-Spectator") === "1")) {
      return this.tournamentStarted();
    }
    if (!paused) return;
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

  private tournamentStarted(): Response {
    return json({ version: 1, error: "tournament_started" }, 409, { "Cache-Control": "no-store" });
  }

  private async tournamentAdmits(
    storage: Pick<DurableObjectTransaction, "get">, playerId: string | undefined, watching: boolean,
  ): Promise<boolean> {
    const roster = await storage.get<string[]>("tournamentRoster");
    if (!roster) return true;
    if (!playerId) return false;
    if (watching || roster.includes(playerId)) return true;
    const edition = (await storage.get<TournamentRestart>("tournamentRestart"))?.edition ?? 0;
    return tournamentRole(await storage.get<TournamentMembership>(`tournamentMember:${playerId}`), edition) === "spectator";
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

  private async tournamentHostCandidates(connected: Participant[]): Promise<Set<string>> {
    const values = await this.ctx.storage.get<TournamentRestart | string[]>(["tournamentRestart", "tournamentRoster"]);
    return tournamentCompetitors(this.ctx.storage, [...new Set(connected.map(player => player.id))],
      (values.get("tournamentRestart") as TournamentRestart | undefined)?.edition ?? 0,
      values.get("tournamentRoster") as string[] | undefined);
  }

  private async updateHost(excluded?: WebSocket, left = false): Promise<void> {
    const host = await this.ctx.storage.get<string>("hostId");
    if (!host) return;
    const connected = this.connected(excluded).filter(p => p.authenticated);
    const deadline = await this.ctx.storage.get<number>("hostDeadline");
    if (connected.some(p => p.id === host)) {
      if (deadline !== undefined) await this.assignHost(host);
      return;
    }
    const tournament = await this.ctx.storage.get<boolean>("tournamentRoom");
    const hostLeft = tournament && left && (excluded?.deserializeAttachment() as Participant | undefined)?.id === host;
    if (tournament && connected.length && (hostLeft || (deadline !== undefined && Date.now() >= deadline))) {
      const eligible = await this.tournamentHostCandidates(connected);
      const candidates = [...new Set(connected.filter(player => eligible.has(player.id)).map(player => player.id))];
      if (candidates.length) await this.assignHost(candidates[Math.floor(Math.random() * candidates.length)]);
      else if (hostLeft) await this.ctx.storage.put("hostDeadline", Date.now());
    } else if (!tournament && deadline !== undefined && Date.now() >= deadline && connected.length) {
      connected.sort((a, b) => (a.joinedAt ?? 0) - (b.joinedAt ?? 0));
      await this.assignHost(connected[0].id);
    } else if (hostLeft || deadline === undefined) {
      await this.ctx.storage.put("hostDeadline", Date.now() + (hostLeft ? 0 : reconnectWindow));
    }
  }

  async alarm(): Promise<void> {
    await this.ctx.blockConcurrencyWhile(async () => {
      const closed = await this.checkClosure();
      if (closed) { await this.purgeClosedRoom(closed); return; }
      for (const socket of this.ctx.getWebSockets()) {
        if (socket.readyState === WebSocket.OPEN && this.heartbeatExpiry(socket) <= Date.now()) {
          await this.noteOffline(socket, false);
          socket.close(4000, "heartbeat_timeout");
        }
      }
      await this.roomAvailability();
      await this.updateHost();
      await this.broadcast(undefined, { rescheduleAlarm: true });
    });
  }

  webSocketMessage(socket: WebSocket): void {
    socket.send(JSON.stringify({ version: 1, type: "error", error: "unsupported_message" }));
  }

  async webSocketClose(socket: WebSocket, _code: number, reason: string): Promise<void> {
    await this.ctx.blockConcurrencyWhile(async () => {
      if (await this.checkClosure()) return;
      await this.noteOffline(socket, reason === "leave");
      await this.roomAvailability(socket);
      await this.updateHost(socket, reason === "leave");
      await this.broadcast(socket);
    });
  }

  async webSocketError(socket: WebSocket): Promise<void> {
    await this.ctx.blockConcurrencyWhile(async () => {
      if (await this.checkClosure()) return;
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
        if (await transaction.get("closedReason")) return new Map<string, number>();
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

  private async broadcast(
    excluded?: WebSocket,
    { includePreviousFor, rescheduleAlarm }: { includePreviousFor?: WebSocket | "all"; rescheduleAlarm?: boolean } = {},
  ): Promise<void> {
    if (await this.checkClosure()) return;
    const keys = ["round", "playerStats", "category", "nextAliasTag", "tournamentRestart", "tournamentRoom",
      "tournamentRoster", "tournamentRoleRevision"];
    if (includePreviousFor) keys.push("previousTournament");
    const stored = await this.ctx.storage.get<Round | RoomStats | TournamentRestart | Tournament | string[] | string | number | boolean>(keys);
    const saved = stored.get("round") as Round | undefined;
    const stats = stored.get("playerStats") as RoomStats | undefined ?? {};
    const round = saved ? roundWithStats(saved, stats) : null;
    const sockets = this.activeSockets(excluded);
    const host = await this.ctx.storage.get<string>("hostId");
    const connected = [...new Map(sockets.map(socket => socket.deserializeAttachment() as Participant)
      .map(participant => [participant.id, participant])).values()];
    const restart = stored.get("tournamentRestart") as TournamentRestart | undefined;
    const isTournament = stored.get("tournamentRoom") === true;
    const competitors = isTournament ? await tournamentCompetitors(this.ctx.storage, connected.map(player => player.id),
      restart?.edition ?? 0, stored.get("tournamentRoster") as string[] | undefined) : undefined;
    const participants = connected.map(participant => ({
      id: participant.id, name: participant.name,
      role: host ? (participant.id === host ? "host" : "guest") : participant.role,
      ...(competitors ? { tournamentRole: competitors.has(participant.id) ? "competitor" : "spectator" } : {}),
    }));
    const category = stored.get("category") as string | undefined ?? round?.category;
    const standings = [...(round?.players ?? []), ...(round?.nonRoundPlayers ?? [])];
    const removed = await this.ctx.storage.get<Record<string, string>>("removedPlayers") ?? {};
    const removedNames = Object.entries(removed).map(([id, name]) => ({ id, name }));
    const aliasTags = await this.aliasTags([...participants, ...standings, ...removedNames], stored.has("nextAliasTag"));
    const connectedIds = new Set(participants.map(p => p.id));
    const now = Date.now();
    const deadline = await this.ctx.storage.get<number>("hostDeadline");
    const deadlines = sockets.map(socket => this.heartbeatExpiry(socket));
    const expiresAt = await this.ctx.storage.get<number>("expiresAt");
    if (expiresAt !== undefined && expiresAt > now) deadlines.push(expiresAt);
    const activity = await this.ctx.storage.get<number>("activityDeadline");
    if (activity !== undefined) deadlines.push(Math.max(activity, now + 1));
    const hostCandidates = connected.some(player => player.authenticated && (!competitors || competitors.has(player.id)));
    if (deadline !== undefined && (deadline > now || hostCandidates)) {
      // The reconnect grace period can elapse between updateHost and broadcast.
      deadlines.push(Math.max(deadline, now + 1));
    }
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
        if (await transaction.get("closedReason")) return;
        const current = await transaction.getAlarm();
        if (rescheduleAlarm || current === null || current <= Date.now() || current > next) await transaction.setAlarm(next);
      });
    }
    const previous = stored.get("previousTournament") as Tournament | undefined;
    const state = { version: 1, type: "room_state", managedHost: true, participants, category, round,
      ...(restart ? { tournamentEdition: restart.edition } : {}),
      ...(isTournament ? { tournamentRoleRevision: stored.get("tournamentRoleRevision") ?? 0 } : {}),
      presence, aliasTags, hostReconnecting: deadline !== undefined && deadline > now };
    const message = JSON.stringify(state);
    const previousEntrants = new Set(previous?.completed[0]?.standings.map(player => player.id));
    const previousMessage = previous ? JSON.stringify({ ...state, previousTournament: {
      ...previous, finished: true, standings: previous.completed.at(-1)?.standings ?? [],
    } }) : message;
    const hostSocket = sockets.find(socket => (socket.deserializeAttachment() as Participant).id === host);
    let hostMessage = message;
    if (hostSocket && !isTournament) {
      const names = new Map(Object.entries(removed));
      for (const player of [...standings, ...participants]) {
        if (/^[0-9a-f]{64}$/.test(player.id)) names.set(player.id, player.name);
      }
      const moderationPlayers = [...names].filter(([id]) => id !== host).map(([id, name]) => ({
        id, name, connected: connectedIds.has(id), removed: id in removed,
        hasStats: (stats[id] !== undefined && hasHistory(stats[id])) ||
          !!round?.players.some(player => player.id === id && player.solveCount > 0),
      }));
      hostMessage = JSON.stringify({ ...state, moderationPlayers });
    }
    for (const socket of sockets) {
      const participant = socket.deserializeAttachment() as Participant;
      try {
        const includePrevious = (includePreviousFor === "all" || includePreviousFor === socket) && previousEntrants.has(participant.id);
        socket.send(includePrevious ? previousMessage : participant.id === host ? hostMessage : message);
      } catch {
        // A close event will update the remaining participants.
      }
    }
  }
}
