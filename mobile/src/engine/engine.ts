// The rules of Prismo. Pure functions on plain data: no UI, no clock, no storage.
import {
  COLORS, LINES, SIZE, canPlace, cellsAt, emptyBoard, fitsAnywhere, fullLines, mainColor,
  type Board, type Cell, type Color, type Line, type LineRule,
} from './board.ts';
import { int, mix, next, type Rng } from './random.ts';
import { SHAPES, canTurn, isLarge, rotationsOf, shapeIndex } from './shapes.ts';

export type Power = 'turn' | 'recast' | 'flare';
export const POWERS: readonly Power[] = ['turn', 'recast', 'flare'];
/** 0, 1, 2 are tray slots. */
export type Source = 0 | 1 | 2 | 'keep';
export const SOURCES: readonly Source[] = [0, 1, 2, 'keep'];
export interface Piece { id: number; shape: number; color: Color }

/** All balancing numbers. Tower lenses change a copy of these. */
export interface Rules {
  perCell: number;
  perCleared: number;
  /** Gems of one color a full line needs to be a Harmony. */
  harmonyNeed: number;
  /** Extra value of a Harmony line, in lines: 2 makes it worth 3×. */
  harmonyExtra: number;
  /** The same for a line of a single color. */
  pureExtra: number;
  perfect: number;
  streakStep: number;
  streakCap: number;
  /** Placements in a row without a clear before the streak resets. */
  streakGrace: number;
  meterMax: number;
  meterLine: number;
  meterHarmony: number;
  meterPure: number;
}
export const RULES: Rules = {
  perCell: 1, perCleared: 10, harmonyNeed: 6, harmonyExtra: 2, pureExtra: 4, perfect: 300,
  streakStep: 0.2, streakCap: 3, streakGrace: 3,
  meterMax: 100, meterLine: 7, meterHarmony: 35, meterPure: 60,
};

/** Goal and special rules of one tower floor. */
export interface Floor {
  target: number;
  limit: number;
  used: number;
  status: 'playing' | 'cleared' | 'failed';
  lines: LineRule;
  /** Lines of this color are never Harmony. */
  dullColor: Cell;
  /** Every tray holds a large piece of this color. */
  heavyColor: Cell;
  turnTray: boolean;
  keepLocked: boolean;
  lineBonus: number;
  amberBonus: number;
  rainbowBonus: number;
  multiBoost: number;
  piecesPerHarmony: number;
  dotEachTray: boolean;
  largeBonus: number;
  rescues: number;
}
export const newFloor = (target: number, limit: number): Floor => ({
  target, limit, used: 0, status: 'playing', lines: 'all', dullColor: 0, heavyColor: 0, turnTray: false,
  keepLocked: false, lineBonus: 0, amberBonus: 0, rainbowBonus: 0, multiBoost: 1, piecesPerHarmony: 0,
  dotEachTray: false, largeBonus: 0, rescues: 0,
});

export interface State {
  board: Board;
  tray: readonly (Piece | null)[];
  keep: Piece | null;
  score: number;
  best: number;
  streak: number;
  dry: number;
  meter: number;
  /** A full meter is waiting for the player to pick a power. */
  choosing: boolean;
  held: Power | null;
  /** Turn was used on this piece: it turns freely until a piece is placed. */
  turning: number | null;
  over: boolean;
  moves: number;
  rng: number;
  nextId: number;
  /** Trays dealt so far. */
  deals: number;
  /** Daily Prism: tray n depends only on this seed and n, so every player gets the same pieces. */
  fixedSeed: number | null;
  rules: Rules;
  floor: Floor | null;
}

export interface Outcome {
  placed: number[];
  lines: Line[];
  harmony: Line[];
  pure: Line[];
  /** Cleared cells with the color they had. */
  cleared: { index: number; color: Color }[];
  points: number;
  streakMultiplier: number;
  perfect: boolean;
  newBest: boolean;
  charged: boolean;
  extraPieces: number;
  rescued: boolean;
}

// MARK: Starting

export function newGame(seed: number, opts: { best?: number; board?: Board; fixed?: boolean; rules?: Rules; floor?: Floor } = {}): State {
  const s: State = {
    board: opts.board ?? emptyBoard(), tray: [], keep: null, score: 0, best: opts.best ?? 0, streak: 0, dry: 0,
    meter: 0, choosing: false, held: null, turning: null, over: false, moves: 0, rng: seed >>> 0, nextId: 1, deals: 0,
    fixedSeed: opts.fixed ? seed >>> 0 : null, rules: opts.rules ?? RULES, floor: opts.floor ?? null,
  };
  return settle(deal(s));
}

// MARK: Dealing

/** Big shapes get more common, tiny ones rarer. pressure goes from 0 to 1. */
function pickShape(r: Rng, pressure: number, allowed: (shape: number) => boolean = () => true): number {
  const w = SHAPES.map((s, i) => !allowed(i) ? 0
    : s.weight * (s.cells.length >= 5 ? 1 + pressure : s.cells.length <= 2 ? 1 - 0.5 * pressure : 1));
  let roll = next(r) * w.reduce((a, b) => a + b, 0);
  let last = 0;
  for (let i = 0; i < w.length; i++) {
    if (!w[i]) continue;
    last = i;
    if (roll < w[i]) return i;
    roll -= w[i];
  }
  return last;
}

/**
 * Trays lean towards one color (two of three pieces often match), and in Endless and the
 * Tower that color leans towards one already on the board. This keeps Harmony within reach.
 */
function pickColors(r: Rng, board: Board | null): Color[] {
  let lead = COLORS[int(r, COLORS.length)];
  if (board && next(r) < 0.5) {
    const filled = board.filter((c) => c) as Color[];
    if (filled.length) lead = filled[int(r, filled.length)];
  }
  return [0, 1, 2].map((i) => (i === 0 || next(r) < 0.4 ? lead : COLORS[int(r, COLORS.length)]));
}

function dealShapes(s: State, r: Rng, pressure: number): { shape: number; color: Color }[] {
  const colors = pickColors(r, s.fixedSeed === null ? s.board : null);
  const tray = colors.map((color) => ({ shape: pickShape(r, pressure), color }));
  if (s.floor?.heavyColor) tray[0] = { shape: pickShape(r, pressure, isLarge), color: s.floor.heavyColor };
  if (s.floor?.dotEachTray) tray[2] = { shape: shapeIndex('Dot'), color: tray[2].color };
  // So the matching pieces are not always on the left.
  if (!s.floor) { const k = int(r, 3); [tray[0], tray[k]] = [tray[k], tray[0]]; }
  return tray;
}

function deal(s: State): State {
  let tray: { shape: number; color: Color }[];
  let rng = s.rng;
  if (s.fixedSeed !== null) {
    tray = dealShapes(s, { s: mix(s.fixedSeed, s.deals + 1) }, Math.min(1, s.deals / 25));
  } else {
    // Fair dealer: at least one piece fits, whenever any shape can.
    const r: Rng = { s: rng };
    const pressure = s.floor ? 0 : Math.min(1, s.score / 6000);
    let tries = 0;
    do tray = dealShapes(s, r, pressure);
    while (!tray.some((p) => fitsAnywhere(s.board, p.shape)) && ++tries < 12);
    if (!tray.some((p) => fitsAnywhere(s.board, p.shape)) && SHAPES.some((_, i) => fitsAnywhere(s.board, i))) {
      tray[2] = { ...tray[2], shape: pickShape(r, pressure, (i) => fitsAnywhere(s.board, i)) };
    }
    rng = r.s;
  }
  return { ...s, rng, deals: s.deals + 1, turning: null, nextId: s.nextId + 3, tray: tray.map((p, i) => ({ ...p, id: s.nextId + i })) };
}

// MARK: Queries

export const pieceAt = (s: State, src: Source): Piece | null => (src === 'keep' ? s.keep : s.tray[src] ?? null);
export const floorOver = (s: State): boolean => !!s.floor && s.floor.status !== 'playing';
export const piecesOf = (s: State): Piece[] => [...s.tray, s.keep].filter((p): p is Piece => !!p);
export const anyFits = (s: State): boolean => piecesOf(s).some((p) => fitsAnywhere(s.board, p.shape));
export const streakMultiplier = (r: Rules, streak: number): number =>
  streak > 1 ? Math.min(r.streakCap, 1 + r.streakStep * (streak - 1)) : 1;
const multi = (lines: number): number => (lines <= 1 ? 1 : lines === 2 ? 1.5 : lines === 3 ? 2 : 3);

type Kind = 'plain' | 'harmony' | 'pure';
function kindOf(s: State, b: Board, line: Line): Kind {
  const { color, count } = mainColor(b, line);
  if (color === s.floor?.dullColor) return 'plain';
  return count === SIZE ? 'pure' : count >= s.rules.harmonyNeed ? 'harmony' : 'plain';
}

/** The lines a drop would clear, for the glow before the drop. */
export function preview(s: State, src: Source, row: number, col: number): { line: Line; harmony: boolean }[] {
  const p = pieceAt(s, src);
  if (!p || !canPlace(s.board, p.shape, row, col)) return [];
  const b = [...s.board];
  for (const i of cellsAt(p.shape, row, col)) b[i] = p.color;
  return fullLines(b, s.floor?.lines).map((line) => ({ line, harmony: kindOf(s, b, line) !== 'plain' }));
}

/** No piece fits, and nothing the player holds could open a move. */
function stuck(s: State): boolean {
  if (s.choosing || anyFits(s)) return false;
  const pieces = piecesOf(s);
  const turned = (p: Piece) => rotationsOf(p.shape).some((r) => fitsAnywhere(s.board, r));
  if (s.turning !== null && pieces.some((p) => p.id === s.turning && turned(p))) return false;
  if (s.held === 'turn') return !pieces.some(turned);
  return s.held === null;
}

// MARK: Actions. Each returns null when the move is not allowed.

const locked = (s: State): boolean => s.over || s.choosing || floorOver(s);

/** Offers a power when the meter is full and none is held, then checks for the end. */
function settle(s: State): State {
  if (floorOver(s)) return { ...s, choosing: false, over: false };
  let t = s;
  if (t.meter >= t.rules.meterMax && !t.held && !t.choosing) t = { ...t, choosing: true };
  if (stuck(t) && t.floor && t.floor.rescues > 0) t = deal({ ...t, floor: { ...t.floor, rescues: t.floor.rescues - 1 } });
  return { ...t, over: stuck(t) };
}

export function place(s: State, src: Source, row: number, col: number): { state: State; out: Outcome } | null {
  const piece = pieceAt(s, src);
  if (locked(s) || !piece || !canPlace(s.board, piece.shape, row, col)) return null;
  const { rules } = s;
  const placed = cellsAt(piece.shape, row, col);
  const full = [...s.board];
  for (const i of placed) full[i] = piece.color;

  const lines = fullLines(full, s.floor?.lines);
  const kinds = lines.map((l) => kindOf(s, full, l));
  const pure = lines.filter((_, i) => kinds[i] === 'pure');
  const harmony = lines.filter((_, i) => kinds[i] !== 'plain');
  const gone = [...new Set(lines.flatMap((l) => LINES[l]))];
  const cleared = gone.map((index) => ({ index, color: full[index] as Color }));
  const board = [...full];
  for (const i of gone) board[i] = 0;
  const perfect = lines.length > 0 && board.every((c) => !c);

  const dry = lines.length ? 0 : s.dry + 1;
  const streak = lines.length ? s.streak + 1 : dry >= rules.streakGrace ? 0 : s.streak;
  const mult = streakMultiplier(rules, streak);

  let floor = s.floor;
  let bonus = 0;
  if (floor) {
    if (placed.length >= 5) bonus += floor.largeBonus;
    for (const l of lines) {
      const colors = new Set(LINES[l].map((i) => full[i]));
      bonus += floor.lineBonus + (colors.has(2) ? floor.amberBonus : 0) + (colors.size === COLORS.length ? floor.rainbowBonus : 0);
    }
  }
  const lineValue = SIZE * rules.perCleared;
  const base = gone.length * rules.perCleared
    + (harmony.length - pure.length) * rules.harmonyExtra * lineValue + pure.length * rules.pureExtra * lineValue;
  const boost = lines.length >= 2 ? floor?.multiBoost ?? 1 : 1;
  const points = placed.length * rules.perCell + Math.round(base * multi(lines.length) * mult * boost)
    + (perfect ? rules.perfect : 0) + bonus;
  const score = s.score + points;

  const charge = (lines.length - harmony.length) * rules.meterLine
    + (harmony.length - pure.length) * rules.meterHarmony + pure.length * rules.meterPure;

  let extraPieces = 0;
  if (floor) {
    extraPieces = harmony.length * floor.piecesPerHarmony;
    const used = floor.used + 1, limit = floor.limit + extraPieces;
    floor = { ...floor, used, limit, status: score >= floor.target ? 'cleared' : used >= limit ? 'failed' : 'playing' };
  }

  let t: State = {
    ...s, board, score, best: Math.max(s.best, score), streak, dry, floor, turning: null, moves: s.moves + 1,
    meter: Math.min(rules.meterMax, s.meter + charge),
    keep: src === 'keep' ? null : s.keep,
    tray: s.tray.map((p, i) => (i === src ? null : p)),
  };
  if (!floorOver(t)) {
    if (floor?.turnTray) t = { ...t, tray: t.tray.map((p) => p && { ...p, shape: SHAPES[p.shape].turned }) };
    if (t.tray.every((p) => !p)) t = deal(t);
  }
  const before = t.floor?.rescues ?? 0;
  t = settle(t);
  return {
    state: t,
    out: {
      placed, lines, harmony, pure, cleared, points, streakMultiplier: mult, perfect, extraPieces,
      newBest: s.best > 0 && s.score < s.best && score > s.best,
      charged: t.choosing, rescued: (t.floor?.rescues ?? 0) < before,
    },
  };
}

/** Moves a tray piece to the empty Keep slot. */
export function keepPiece(s: State, src: Source): State | null {
  if (locked(s) || src === 'keep' || s.keep || s.floor?.keepLocked) return null;
  const piece = s.tray[src];
  if (!piece) return null;
  let t: State = { ...s, keep: piece, tray: s.tray.map((p, i) => (i === src ? null : p)) };
  if (t.tray.every((p) => !p)) t = deal(t);
  return settle(t);
}

export function choosePower(s: State, power: Power): State | null {
  if (!s.choosing) return null;
  return settle({ ...s, choosing: false, held: power, meter: 0 });
}

/** The first turn uses up the power; the same piece then turns freely until a piece is placed. */
export function turnPiece(s: State, src: Source): State | null {
  const p = pieceAt(s, src);
  if (locked(s) || !p || !canTurn(p.shape)) return null;
  const free = s.turning === p.id;
  if (!free && s.held !== 'turn') return null;
  const q: Piece = { ...p, shape: SHAPES[p.shape].turned };
  const t: State = {
    ...s, held: free ? s.held : null, turning: p.id,
    keep: src === 'keep' ? q : s.keep, tray: s.tray.map((x, i) => (i === src ? q : x)),
  };
  // A full meter waits until the turned piece is placed, so the pick never interrupts the turning.
  return { ...t, over: stuck(t) };
}

export function recast(s: State): State | null {
  if (locked(s) || s.held !== 'recast') return null;
  return settle(deal({ ...s, held: null }));
}

export function flareCells(s: State, row: number, col: number): { index: number; color: Color }[] {
  const out: { index: number; color: Color }[] = [];
  for (let r = Math.max(0, row - 1); r <= Math.min(SIZE - 1, row + 1); r++) {
    for (let c = Math.max(0, col - 1); c <= Math.min(SIZE - 1, col + 1); c++) {
      const color = s.board[r * SIZE + c];
      if (color) out.push({ index: r * SIZE + c, color });
    }
  }
  return out;
}

/** Clears a 3×3 area without points. An empty area is refused, so the power is never wasted. */
export function flare(s: State, row: number, col: number): State | null {
  const cells = flareCells(s, row, col);
  if (locked(s) || s.held !== 'flare' || !cells.length) return null;
  const board = [...s.board];
  for (const { index } of cells) board[index] = 0;
  return settle({ ...s, board, held: null });
}

// MARK: Daily Prism

export interface Daily { id: string; seed: number; target: number }
export function dailyFor(year: number, month: number, day: number): Daily {
  const seed = mix(year, month, day, 77);
  const pad = (n: number) => String(n).padStart(2, '0');
  return { id: `${year}-${pad(month)}-${pad(day)}`, seed, target: 1500 + int({ s: seed }, 5) * 200 };
}
export function dailyBoard(seed: number): Board {
  const r: Rng = { s: mix(seed, 0xd1ce) };
  const b = emptyBoard();
  const want = 10 + int(r, 5);
  for (let n = 0; n < want;) {
    const i = int(r, SIZE * SIZE);
    if (b[i]) continue;
    b[i] = COLORS[int(r, COLORS.length)];
    if (fullLines(b).length) b[i] = 0; else n++;
  }
  return b;
}
export const newDaily = (d: Daily, best = 0): State => newGame(d.seed, { best, board: dailyBoard(d.seed), fixed: true });
