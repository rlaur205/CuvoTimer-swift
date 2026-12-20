export interface TournamentPlayer {
  id: string;
  name: string;
}

interface TournamentResult {
  milliseconds: number | null;
  inspectionPlusTwo?: boolean;
}

interface TournamentStanding extends TournamentPlayer {
  results: TournamentResult[];
  averageMilliseconds: number | null;
  position: number;
}

interface CompletedStage {
  stage: number;
  standings: TournamentStanding[];
}

export interface Tournament {
  cuts: number[];
  stage: number;
  attempt: number;
  attemptCount: number;
  completed: CompletedStage[];
  edition?: number;
}

export function tournamentCuts(input: unknown, count: number): number[] | undefined {
  if (!Array.isArray(input) || count < 3 || input.length < 1 || input.length > Math.min(9, count - 2)) return;
  let previous = count;
  for (const cut of input) {
    if (!Number.isSafeInteger(cut) || cut < 2 || cut >= previous) return;
    previous = cut;
  }
  return previous === 2 ? input : undefined;
}

export function tournamentFinished(tournament: Tournament): boolean {
  return tournament.completed.length === tournament.cuts.length + 1;
}

export function standingsForStage(players: TournamentPlayer[], attempts: (id: string) => TournamentResult[],
  attemptCount: number, final: boolean): TournamentStanding[] {
  const entries = players.map(player => {
    const results = attempts(player.id);
    const ranking = results.map(result => result.milliseconds === null ? Infinity : Math.floor(result.milliseconds / 10))
      .sort((a, b) => a === b ? 0 : a < b ? -1 : 1);
    // En Ao5, el quinto intento pendiente se toma como el peor para proyectar el promedio.
    const provisional = !final && attemptCount === 5 && results.length === 4;
    const counted = attemptCount === 5 ? ranking.slice(1, provisional ? undefined : -1) : ranking;
    const average = counted.reduce((sum, value) => sum + value, 0) / counted.length;
    const averageMilliseconds = (results.length === attemptCount || provisional) && Number.isFinite(average)
      ? Math.round(average) * 10 : null;
    return { ...player, results, ranking, averageMilliseconds };
  });
  // Shuffle once at closure, so exact ties are uniform and that order is then persisted.
  if (final) {
    const values = new Uint32Array(1);
    for (let index = entries.length - 1; index > 0; index--) {
      const limit = Math.floor(2 ** 32 / (index + 1)) * (index + 1);
      do { crypto.getRandomValues(values); } while (values[0] >= limit);
      const other = values[0] % (index + 1);
      [entries[index], entries[other]] = [entries[other], entries[index]];
    }
  }
  const minimumMarks = attemptCount === 5 ? 4 : attemptCount;
  const canRank = final || entries.every(entry => entry.results.length >= minimumMarks);
  if (canRank) entries.sort((a, b) => {
    const left = a.averageMilliseconds ?? Infinity;
    const right = b.averageMilliseconds ?? Infinity;
    if (left !== right) return left < right ? -1 : 1;
    for (let index = 0; index < attemptCount; index++) {
      const x = a.ranking[index] ?? Infinity;
      const y = b.ranking[index] ?? Infinity;
      if (x !== y) return x < y ? -1 : 1;
    }
    return final ? 0 : a.id.localeCompare(b.id);
  });
  return entries.map(({ ranking: _ranking, ...entry }, index) => ({
    ...entry, averageMilliseconds: canRank ? entry.averageMilliseconds : null,
    position: canRank ? index + 1 : 0,
  }));
}
