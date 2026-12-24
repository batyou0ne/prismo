// The Broken Prism Tower: 12 floors in 3 acts. Between floors the player takes a lens
// that bends the rules for the rest of the climb. Every fourth floor a Warden breaks one.
import { RULES, newFloor, newGame, type Floor, type Rules, type State } from './engine.ts';
import { mix, shuffled, type Rng } from './random.ts';

export type Warden = 'column' | 'violet' | 'tide';
export const WARDENS: readonly Warden[] = ['column', 'violet', 'tide'];

/** Order is the unlock order: the first STARTING_LENSES are open from the start. */
export const LENSES = [
  'spark', 'amber', 'patience', 'twin', 'breath', 'sand', 'quick', 'seed',
  'mirror', 'heart', 'rainbow', 'wildfire', 'crystal', 'heavy', 'golden', 'shield',
] as const;
export type Lens = (typeof LENSES)[number];
export const STARTING_LENSES = 8;

export interface FloorPlan { number: number; act: 1 | 2 | 3; target: number; limit: number; warden: Warden | null }
const plan: [number, number, Warden | null][] = [
  [300, 15, null], [480, 16, null], [620, 17, null], [600, 18, 'column'],
  [780, 18, null], [980, 19, null], [1150, 20, null], [950, 20, 'violet'],
  [1300, 20, null], [1500, 21, null], [1700, 22, null], [2600, 23, 'tide'],
];
export const FLOORS: readonly FloorPlan[] = plan.map(([target, limit, warden], i) => ({
  number: i + 1, act: (Math.floor(i / 4) + 1) as 1 | 2 | 3, target, limit, warden,
}));

const EFFECTS: Record<Lens, (f: Floor, r: Rules) => void> = {
  spark: (f) => { f.lineBonus += 25; },
  amber: (f) => { f.amberBonus += 40; },
  patience: (_, r) => { r.streakGrace = 5; },
  twin: (f) => { f.multiBoost *= 1.3; },
  breath: (f) => { f.limit += 3; },
  sand: (f) => { f.dotEachTray = true; },
  quick: (_, r) => { r.meterLine *= 1.5; r.meterHarmony *= 1.5; r.meterPure *= 1.5; },
  seed: () => {}, // Sets the starting meter, see floorState.
  mirror: (_, r) => { r.harmonyNeed -= 1; },
  heart: (f) => { f.piecesPerHarmony += 1; },
  rainbow: (f) => { f.rainbowBonus += 60; },
  wildfire: (_, r) => { r.streakStep = 0.3; r.streakCap = 4; },
  crystal: (_, r) => { r.perfect *= 3; },
  heavy: (f) => { f.largeBonus += 20; },
  golden: (_, r) => { r.harmonyExtra += 1; r.pureExtra += 1; },
  shield: (f) => { f.rescues += 1; },
};

export interface Run {
  seed: number;
  /** Index into FLOORS of the floor being played or offered next. */
  floor: number;
  cleared: number;
  lenses: Lens[];
  /** Score of every floor played, a failed one included. */
  scores: number[];
  phase: 'lens' | 'playing' | 'won' | 'lost';
  options: Lens[];
  /** Lenses this run may offer. */
  pool: Lens[];
  state: State | null;
}

export function floorState(run: Pick<Run, 'seed' | 'floor' | 'lenses'>): State {
  const p = FLOORS[run.floor];
  const f = newFloor(p.target, p.limit);
  // Every floor starts empty, so the full perfect-board bonus would win a floor by itself.
  const r: Rules = { ...RULES, perfect: 100 };
  if (p.warden === 'column') f.lines = 'columns';
  if (p.warden === 'violet') { f.heavyColor = 5; f.dullColor = 5; }
  if (p.warden === 'tide') { f.turnTray = true; f.keepLocked = true; }
  for (const l of run.lenses) EFFECTS[l](f, r);
  const s = newGame(mix(run.seed, run.floor + 1), { rules: r, floor: f });
  return run.lenses.includes('seed') ? { ...s, meter: r.meterMax / 2 } : s;
}

function offer(run: Run): Run {
  const r: Rng = { s: mix(run.seed, 0x1e45, run.floor) };
  const options = shuffled(run.pool.filter((l) => !run.lenses.includes(l)), r).slice(0, 3);
  return options.length ? { ...run, phase: 'lens', options, state: null } : { ...run, phase: 'playing', options: [], state: floorState(run) };
}
export const newRun = (seed: number, pool: readonly Lens[]): Run =>
  offer({ seed, floor: 0, cleared: 0, lenses: [], scores: [], phase: 'lens', options: [], pool: [...pool], state: null });

export function chooseLens(run: Run, lens: Lens): Run | null {
  if (run.phase !== 'lens' || !run.options.includes(lens)) return null;
  const t: Run = { ...run, lenses: [...run.lenses, lens], options: [], phase: 'playing' };
  return { ...t, state: floorState(t) };
}

/** Moves the run on once its floor has ended. Returns the run unchanged while it is still being played. */
export function finishFloor(run: Run): Run {
  const s = run.state;
  if (run.phase !== 'playing' || !s?.floor || (s.floor.status === 'playing' && !s.over)) return run;
  const t: Run = { ...run, scores: [...run.scores, s.score], state: null };
  if (s.floor.status !== 'cleared') return { ...t, phase: 'lost' };
  const cleared = run.cleared + 1;
  return cleared === FLOORS.length ? { ...t, cleared, phase: 'won' } : offer({ ...t, cleared, floor: run.floor + 1 });
}
export const abandon = (run: Run): Run =>
  run.phase === 'won' || run.phase === 'lost' ? run
    : { ...run, phase: 'lost', state: null, options: [], scores: run.state ? [...run.scores, run.state.score] : run.scores };

export const totalScore = (run: Run): number => run.scores.reduce((a, b) => a + b, 0);
export const wardensBeaten = (run: Run): number => FLOORS.slice(0, run.cleared).filter((f) => f.warden).length;

/** What the tower remembers between runs. */
export interface Progress { runs: number; wins: number; bestFloor: number; bestTotal: number; lenses: number; pages: number }
export const NEW_PROGRESS: Progress = { runs: 0, wins: 0, bestFloor: 0, bestTotal: 0, lenses: STARTING_LENSES, pages: 0 };
export const unlocked = (p: Progress): Lens[] => LENSES.slice(0, p.lenses);
export interface Reward { lenses: Lens[]; bestFloor: boolean; bestTotal: boolean }

/** Records a finished run. Every run unlocks one lens, plus one for each Warden beaten. */
export function record(p: Progress, run: Run): { progress: Progress; reward: Reward } {
  const total = totalScore(run), wardens = wardensBeaten(run);
  const lenses = Math.min(LENSES.length, p.lenses + 1 + wardens);
  return {
    progress: {
      runs: p.runs + 1, wins: p.wins + (run.phase === 'won' ? 1 : 0), bestFloor: Math.max(p.bestFloor, run.cleared),
      bestTotal: Math.max(p.bestTotal, total), lenses, pages: Math.max(p.pages, wardens),
    },
    reward: { lenses: LENSES.slice(p.lenses, lenses), bestFloor: p.bestFloor > 0 && run.cleared > p.bestFloor, bestTotal: p.bestTotal > 0 && total > p.bestTotal },
  };
}
