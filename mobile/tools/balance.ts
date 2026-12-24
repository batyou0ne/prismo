// Plays many games with simple bots and prints how the rules behave: npm run balance [endless|daily|tower|climb]
// Bots are not people. Use the numbers to compare one setting with another.
import { LINES, SIZE, canPlace, fullLines, mainColor, type Board } from '../src/engine/board.ts';
import * as E from '../src/engine/engine.ts';
import { int, next, type Rng } from '../src/engine/random.ts';
import { SHAPES } from '../src/engine/shapes.ts';
import * as T from '../src/engine/tower.ts';

type Bot = 'casual' | 'color' | 'planner';
function value(b: Board, color: boolean): number {
  let v = 0;
  for (let i = 0; i < 64; i++) {
    const r = i >> 3, c = i & 7;
    const f = (rr: number, cc: number) => rr < 0 || cc < 0 || rr > 7 || cc > 7 || b[rr * SIZE + cc] !== 0;
    if (!b[i]) {
      const n = +f(r - 1, c) + +f(r + 1, c) + +f(r, c - 1) + +f(r, c + 1);
      v += 4 - (n === 4 ? 25 : n === 3 ? 8 : 0);
    } else v -= (r < 7 && !b[i + 8] ? 2 : 0) + (c < 7 && !b[i + 1] ? 2 : 0);
  }
  if (color) for (let l = 0; l < 16; l++) {
    const n = LINES[l].reduce((a, i) => a + +(b[i] !== 0), 0), { count } = mainColor(b, l);
    if (count >= 2 && n - count <= 2) v += count * count * 0.7;
  }
  return v;
}
function options(s: E.State) {
  const out: [E.Source, number, number][] = [];
  for (const src of E.SOURCES) {
    const p = E.pieceAt(s, src); if (!p) continue;
    const { w, h } = SHAPES[p.shape];
    for (let r = 0; r <= 8 - h; r++) for (let c = 0; c <= 8 - w; c++) if (canPlace(s.board, p.shape, r, c)) out.push([src, r, c]);
  }
  return out;
}
function choose(s: E.State, bot: Bot, rng: Rng) {
  const depth = bot === 'planner' ? s.tray.filter(Boolean).length : 1, width = bot === 'planner' ? 6 : 1;
  let beam: { s: E.State; v: number; first?: [E.Source, number, number] }[] = [{ s, v: 0 }];
  for (let d = 0; d < depth; d++) {
    const all: typeof beam = [];
    for (const n of beam) {
      if (n.s.choosing || n.s.over || E.floorOver(n.s) || n.s.deals > s.deals) { all.push(n); continue; }
      for (const o of options(n.s)) {
        const t = E.place(n.s, ...o)!.state;
        const v = t.score * (bot === 'casual' ? 0.3 : 1) + value(t.board, bot !== 'casual') + t.meter * 0.5 + (t.choosing ? 50 : 0)
          - (t.over ? 1e4 : 0) + (t.floor?.status === 'cleared' ? 5e3 : t.floor?.status === 'failed' ? -5e3 : 0) + (bot === 'casual' ? next(rng) * 12 : 0);
        all.push({ s: t, v, first: n.first ?? o });
      }
    }
    if (!all.length) break;
    beam = all.sort((a, b) => b.v - a.v).slice(0, width);
  }
  return beam[0]?.first;
}
export interface Stat { moves: number; score: number; lines: number; harmony: number; pure: number; powers: number; end: E.State }
export function play(s: E.State, bot: Bot, seed: number, cap = 500): Stat {
  const rng = { s: seed }, st = { moves: 0, score: 0, lines: 0, harmony: 0, pure: 0, powers: 0 };
  for (;;) {
    if (s.choosing) { s = E.choosePower(s, 'flare')!; st.powers++; continue; }
    if (s.over || E.floorOver(s) || st.moves >= cap) break;
    const o = choose(s, bot, rng);
    if (o) {
      const r = E.place(s, ...o)!; s = r.state; st.moves++;
      st.lines += r.out.lines.length; st.harmony += r.out.harmony.length; st.pure += r.out.pure.length;
    } else {
      let best = [0, 1, 1];
      for (let r = 1; r < 7; r++) for (let c = 1; c < 7; c++) { const n = E.flareCells(s, r, c).length; if (n > best[0]) best = [n, r, c]; }
      const t = E.flare(s, best[1], best[2]); if (!t) break; s = t;
    }
  }
  return { ...st, score: s.score, end: s };
}
const q = (a: number[], p: number) => [...a].sort((x, y) => x - y)[Math.floor((a.length - 1) * p)];
const sum = (a: number[]) => a.reduce((x, y) => x + y, 0);
const range = (n: number) => Array.from({ length: n }, (_, i) => i);
function show(name: string, r: Stat[]) {
  const l = sum(r.map((x) => x.lines)), m = sum(r.map((x) => x.moves)), p = (k: 'moves' | 'score') => [0.1, 0.5, 0.9].map((z) => q(r.map((x) => x[k]), z)).join('/');
  console.log(`${name.padEnd(16)} moves ${p('moves')}  score ${p('score')}  harmony ${(100 * sum(r.map((x) => x.harmony)) / l).toFixed(1)}% of lines (pure ${(100 * sum(r.map((x) => x.pure)) / l).toFixed(1)}%)  games with harmony ${Math.round(100 * r.filter((x) => x.harmony).length / r.length)}%  power every ${Math.round(m / Math.max(1, sum(r.map((x) => x.powers))))} moves`);
}
const BOTS: [Bot, number][] = [['casual', 150], ['color', 150], ['planner', 12]];
const what = process.argv[2] ?? 'all', on = (n: string) => what === 'all' || what === n;
if (on('endless')) for (const [b, n] of BOTS) show(`endless ${b}`, range(n).map((i) => play(E.newGame(i * 7919 + 1), b, i + 50, b === 'planner' ? 120 : 300)));
if (on('daily')) for (const [b, n] of BOTS) {
  const r = range(n).map((i) => { const d = E.dailyFor(2027, 1 + (i % 12), 1 + (i % 28)); return { d, x: play(E.newDaily(d), b, i + 9, b === 'planner' ? 90 : 300) }; });
  show(`daily ${b}`, r.map((y) => y.x));
  console.log(`   target reached ${Math.round(100 * r.filter((y) => y.x.score >= y.d.target).length / n)}%`);
}
if (on('tower')) for (const f of T.FLOORS) {
  // Score quantiles with the lenses a player would hold by then, to set targets from.
  const cells = BOTS.map(([b, n0]) => {
    const n = b === 'planner' ? 24 : 120;
    const r = range(n).map((i) => {
      const rng = { s: i * 31 + f.number }, pool = [...T.LENSES], lenses: T.Lens[] = [];
      for (let k = 0; k < f.number; k++) lenses.push(pool.splice(int(rng, pool.length), 1)[0]);
      const s = T.floorState({ seed: i * 101 + 3, floor: f.number - 1, lenses }), open = { ...s, floor: { ...s.floor!, target: 1e9 } };
      return play(open, b, i + 1).score;
    });
    void n0;
    return `${b} clears ${String(Math.round(100 * r.filter((x) => x >= f.target).length / n)).padStart(3)}% (p25/50/75 ${[0.25, 0.5, 0.75].map((p) => q(r, p)).join('/')})`;
  });
  console.log(`floor ${String(f.number).padStart(2)} ${f.target}/${f.limit} ${(f.warden ?? '').padEnd(6)} ${cells.join('  ')}`);
}
if (on('climb')) for (const [b, n0] of BOTS) for (const pool of [8, 16]) {
  const n = b === 'planner' ? 20 : n0;
  const r = range(n).map((i) => {
    let run = T.newRun(i + 1, T.LENSES.slice(0, pool)); const rng = { s: i };
    while (run.phase === 'lens' || run.phase === 'playing') {
      if (run.phase === 'lens') { run = T.chooseLens(run, run.options[int(rng, run.options.length)])!; continue; }
      const end = play(run.state!, b, i).end; run = T.finishFloor({ ...run, state: end });
    }
    return run.cleared;
  });
  console.log(`climb ${b.padEnd(8)} ${String(pool).padStart(2)} lenses: wins ${Math.round(100 * r.filter((x) => x === 12).length / n)}%  floors p10/50/90 ${[0.1, 0.5, 0.9].map((p) => q(r, p)).join('/')}`);
}
void fullLines;
