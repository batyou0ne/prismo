import assert from 'node:assert/strict';
import { test } from 'node:test';
import { emptyBoard, type Cell } from './board.ts';
import * as E from './engine.ts';
import { SHAPES, isLarge, shapeIndex } from './shapes.ts';
import * as T from './tower.ts';

const start = () => { const r = T.newRun(7, T.LENSES.slice(0, 8)); return T.chooseLens(r, r.options[0])!; };
const win = (r: T.Run): T.Run => T.finishFloor({ ...r, state: { ...r.state!, floor: { ...r.state!.floor!, status: 'cleared' } } });
const at = (floor: number, lenses: T.Lens[] = []) => T.floorState({ seed: 5, floor, lenses });

test('12 floors with a Warden every fourth', () => {
  assert.equal(T.FLOORS.length, 12); assert.deepEqual(T.FLOORS.filter((f) => f.warden).map((f) => f.number), [4, 8, 12]);
});
test('a run offers three unlocked lenses and only accepts those', () => {
  const r = T.newRun(7, T.LENSES.slice(0, 8)); assert.equal(new Set(r.options).size, 3);
  assert.ok(r.options.every((l) => r.pool.includes(l))); assert.equal(T.chooseLens(r, 'shield'), null);
  assert.deepEqual(T.newRun(7, T.LENSES.slice(0, 8)), r);
});
test('climbing all floors wins, a lens never repeats, and it goes on when lenses run out', () => {
  let r = T.newRun(3, T.LENSES.slice(0, 8));
  while (r.phase === 'lens' || r.phase === 'playing') r = r.phase === 'lens' ? T.chooseLens(r, r.options[0])! : win(r);
  assert.equal(r.phase, 'won'); assert.equal(r.cleared, 12); assert.equal(new Set(r.lenses).size, 8); assert.equal(T.wardensBeaten(r), 3);
});
test('reaching the target clears a floor, running out of pieces fails it', () => {
  const s = at(0), dot = { id: 900, shape: shapeIndex('Dot'), color: 1 as const };
  const near = { ...s, score: s.floor!.target - 1, tray: [dot, null, null] }, a = E.place(near, 0, 0, 0)!.state;
  assert.equal(a.floor!.status, 'cleared'); assert.equal(E.place(a, 1, 1, 1), null);
  const last = { ...s, tray: [dot, null, null], floor: { ...s.floor!, used: s.floor!.limit - 1 } }, b = E.place(last, 0, 0, 0)!.state;
  assert.equal(b.floor!.status, 'failed'); assert.equal(T.finishFloor({ ...start(), state: b }).phase, 'lost');
});
test('wardens: rows stay, violet is heavy and dull, the tray turns and Keep is sealed', () => {
  const b = emptyBoard(); for (let c = 0; c < 7; c++) b[c] = 1;
  const dot = { id: 900, shape: shapeIndex('Dot'), color: 1 as const };
  assert.equal(E.place({ ...at(3), board: b, tray: [dot, null, null] }, 0, 0, 7)!.out.lines.length, 0);
  const v = at(7); assert.ok(isLarge(v.tray[0]!.shape) && v.tray[0]!.color === 5);
  const w = b.map((c) => (c ? 5 : 0)) as Cell[];
  assert.equal(E.place({ ...v, board: w, tray: [{ ...dot, color: 5 }, null, null] }, 0, 0, 7)!.out.harmony.length, 0);
  const t = at(11), bar = { id: 901, shape: shapeIndex('Bar3'), color: 2 as const };
  assert.equal(E.keepPiece(t, 0), null);
  assert.equal(E.place({ ...t, tray: [dot, bar, null] }, 0, 0, 0)!.state.tray[1]!.shape, SHAPES[bar.shape].turned);
});
test('lenses change the floor', () => {
  assert.equal(at(0, ['breath']).floor!.limit, T.FLOORS[0].limit + 3);
  assert.equal(at(0, ['seed']).meter, 50); assert.equal(at(0, ['mirror']).rules.harmonyNeed, 5);
  assert.equal(at(0, ['sand']).tray[2]!.shape, shapeIndex('Dot'));
  assert.equal(E.RULES.harmonyNeed, 6, 'the shared rules are never changed');
});
test('Glass Shield replaces one dead tray', () => {
  // A checkerboard leaves only single holes.
  const b = emptyBoard().map((_, i) => ((i + (i >> 3)) % 2 ? 1 : 0)) as Cell[];
  const s = at(0, ['shield']), big = { id: 1, shape: shapeIndex('Square'), color: 1 as const }, dot = { id: 2, shape: shapeIndex('Dot'), color: 2 as const };
  const r = E.place({ ...s, board: b, tray: [dot, big, null] }, 0, 0, 0)!;
  assert.ok(r.out.rescued && !r.state.over); assert.equal(r.state.floor!.rescues, 0);
});
test('progress: a lens per run, one more per Warden, records and pages', () => {
  let r = start(); for (let i = 0; i < 4; i++) { r = win(r); if (r.phase === 'lens') r = T.chooseLens(r, r.options[0])!; }
  const { progress, reward } = T.record(T.NEW_PROGRESS, T.abandon(r));
  assert.deepEqual([progress.runs, progress.bestFloor, progress.lenses, progress.pages, reward.lenses.length], [1, 4, 10, 1, 2]);
  assert.deepEqual(JSON.parse(JSON.stringify(r)), r);
});
