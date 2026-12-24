import assert from 'node:assert/strict';
import { test } from 'node:test';
import { LINES, canPlace, emptyBoard, fitsAnywhere, fullLines, type Cell, type Color } from './board.ts';
import * as E from './engine.ts';
import { SHAPES, canTurn, rotationsOf, shapeIndex } from './shapes.ts';

const P = (family: string, color: Color = 1, rotation = 0, id = 100): E.Piece => ({ id: id + rotation, shape: shapeIndex(family, rotation), color });
const make = (o: Partial<E.State> = {}): E.State => ({ ...E.newGame(1), tray: [P('Dot'), P('Dot', 1, 0, 200), P('Dot', 1, 0, 300)], ...o });
const row = (r: number, colors: Cell[], b = emptyBoard()) => { colors.forEach((c, i) => { b[r * 8 + i] = c; }); return b; };
const full = (except: number[]) => emptyBoard().map((_, i) => (except.includes(i) ? 0 : (((i + (i >> 3)) % 5) + 1)) as Cell);

test('shapes: 14 families, turning always comes back', () => {
  assert.equal(new Set(SHAPES.map((s) => s.family)).size, 14);
  SHAPES.forEach((s, i) => {
    assert.ok(s.cells.length >= 1 && s.cells.length <= 5);
    assert.equal(SHAPES[s.turned].family, s.family);
    assert.ok([1, 2, 4].includes(rotationsOf(i).length));
  });
  assert.ok(!canTurn(shapeIndex('Square')) && canTurn(shapeIndex('Bar2')));
});
test('pieces stay on the board and never overlap', () => {
  const b = row(0, [1]);
  assert.ok(!canPlace(b, shapeIndex('Dot'), 0, 0) && canPlace(b, shapeIndex('Dot'), 0, 1));
  assert.ok(!canPlace(b, shapeIndex('Bar5'), 1, 4) && !canPlace(b, shapeIndex('Dot'), -1, 0) && !canPlace(b, shapeIndex('Dot'), 8, 0));
});
test('a mixed line scores 80 and is no Harmony', () => {
  const b = row(0, [1, 2, 3, 4, 5, 1, 2, 0]); b[40] = 1;
  const { state, out } = E.place(make({ board: b }), 0, 0, 7)!;
  assert.deepEqual([out.points, out.harmony.length, out.cleared.length, state.meter], [81, 0, 8, E.RULES.meterLine]);
});
test('six of one color make a Harmony worth 3x, eight a pure line worth 5x', () => {
  const six = row(0, [1, 1, 1, 1, 1, 2, 3, 0]); six[40] = 1;
  const a = E.place(make({ board: six }), 0, 0, 7)!;
  assert.deepEqual([a.out.points, a.out.harmony.length, a.out.pure.length, a.state.meter], [241, 1, 0, E.RULES.meterHarmony]);
  const eight = row(0, [1, 1, 1, 1, 1, 1, 1, 0]); eight[40] = 1;
  const b = E.place(make({ board: eight }), 0, 0, 7)!;
  assert.deepEqual([b.out.points, b.out.pure.length, b.state.meter], [401, 1, E.RULES.meterPure]);
});
test('the preview tells which lines clear without changing anything', () => {
  const s = make({ board: row(0, [1, 1, 1, 1, 1, 2, 3, 0]) }), copy = structuredClone(s);
  assert.deepEqual(E.preview(s, 0, 0, 7), [{ line: 0, harmony: true }]);
  assert.deepEqual(s, copy);
});
test('row and column together count the crossing once', () => {
  const b = row(0, [0, 1, 2, 3, 4, 5, 1, 2]); for (let r = 1; r < 8; r++) b[r * 8] = ((r % 5) + 1) as Cell; b[63] = 1;
  const { out } = E.place(make({ board: b }), 0, 0, 0)!;
  assert.deepEqual([out.lines.length, out.cleared.length, out.points], [2, 15, 1 + 225]);
});
test('streak grows on clears and resets after three dry placements', () => {
  let s = make({ streak: 4 });
  s = E.place(s, 0, 0, 0)!.state; s = E.place(s, 1, 2, 2)!.state; assert.equal(s.streak, 4);
  s = E.place(s, 2, 4, 4)!.state; assert.equal(s.streak, 0);
});
test('a full meter offers a power, and nothing moves until it is picked', () => {
  const b = row(0, [1, 1, 1, 1, 1, 1, 1, 0]); b[40] = 1;
  const { state, out } = E.place(make({ board: b, meter: 90 }), 0, 0, 7)!;
  assert.ok(state.choosing && out.charged); assert.equal(E.place(state, 1, 0, 0), null);
  const t = E.choosePower(state, 'recast')!; assert.deepEqual([t.held, t.meter, t.choosing], ['recast', 0, false]);
});
test('a meter that filled while a power was held offers the next one after use', () => {
  const s = make({ meter: 100, held: 'recast' });
  assert.ok(!s.choosing); assert.ok(E.recast(s)!.choosing);
  const f = make({ meter: 100, held: 'flare', board: row(0, [1]) }); assert.ok(E.flare(f, 0, 0)!.choosing);
});
test('Turn can go all the way round, so a 180 degree rescue really works', () => {
  const need = rotationsOf(shapeIndex('Corner5'))[2];
  const hole = SHAPES[need].cells.map(([r, c]) => (2 + r) * 8 + 2 + c);
  let s = make({ board: full(hole), held: 'turn', tray: [P('Corner5'), null, null], keep: null });
  assert.ok(!fitsAnywhere(s.board, s.tray[0]!.shape));
  s = E.turnPiece(s, 0)!; assert.ok(!s.over && s.held === null);
  s = E.turnPiece(s, 0)!; assert.ok(!s.over);
  const r = E.place(s, 0, 2, 2)!; assert.ok(r); assert.equal(r.state.turning, null);
});
test('Turn is refused on shapes it cannot change, and only works on one piece', () => {
  const s = make({ held: 'turn', tray: [P('Square'), P('Bar2', 1, 0, 200), P('Bar3', 1, 0, 300)] });
  assert.equal(E.turnPiece(s, 0), null);
  const t = E.turnPiece(s, 1)!; assert.equal(E.turnPiece(t, 2), null); assert.ok(E.turnPiece(t, 1));
});
test('Flare on empty cells is refused and keeps the power', () => {
  assert.equal(E.flare(make({ held: 'flare' }), 4, 4), null);
});
test('the game ends when nothing fits, but not while Recast or Flare is held', () => {
  // Two lone holes in every row and column: a dot clears nothing, a square never fits.
  const board = full([0, 1, 2, 3, 4, 5, 6, 7].flatMap((i) => [i * 9, i * 8 + ((i + 4) % 8)]));
  const s = make({ board, tray: [P('Dot'), P('Square'), P('Square', 1, 0, 200)] });
  const end = (held: E.Power | null) => E.place({ ...s, held }, 0, 0, 0)!.state.over;
  assert.deepEqual([end(null), end('recast'), end('flare'), end('turn')], [true, false, false, true]);
});
test('Keep holds one piece, and keeping the last tray piece deals a new tray', () => {
  const s = make({ tray: [P('Dot'), null, null] }), t = E.keepPiece(s, 0)!;
  assert.equal(t.keep!.id, 100); assert.ok(t.tray.every(Boolean)); assert.equal(E.keepPiece(t, 0), null);
});
test('every new tray in Endless has a piece that fits', () => {
  for (let seed = 1; seed < 60; seed++) {
    let s = E.newGame(seed);
    for (let n = 0; n < 200 && !s.over; n++) {
      if (s.choosing) { s = E.choosePower(s, 'flare')!; continue; }
      const deals = s.deals; let done = false;
      for (const src of [0, 1, 2] as const) { const p = s.tray[src]; if (!p) continue;
        for (let i = 0; i < 64 && !done; i++) { const r = E.place(s, src, i >> 3, i & 7); if (r) { s = r.state; done = true; } } if (done) break; }
      if (!done) break;
      assert.equal(fullLines(s.board).length, 0);
      if (s.deals > deals) assert.ok(s.tray.some((p) => fitsAnywhere(s.board, p!.shape)));
    }
  }
});
test('Daily: everyone gets the same trays, however they play', () => {
  const d = E.dailyFor(2027, 1, 5), trays = (order: E.Source[]) => {
    let s = E.newDaily(d); const seen: string[] = [];
    while (s.deals < 4 && !s.over) {
      if (s.choosing) { s = E.choosePower(s, 'recast')!; continue; }
      const deals = s.deals; let moved = false;
      for (const src of order) for (let k = 0; k < 64 && !moved; k++) { const i = order[0] === 0 ? k : 63 - k; const r = E.place(s, src, i >> 3, i & 7); if (r) { s = r.state; moved = true; } }
      if (!moved) break;
      if (s.deals > deals) seen.push(s.tray.map((p) => `${p!.shape}:${p!.color}`).join());
    }
    return seen;
  };
  const a = trays([0, 1, 2]), b = trays([2, 1, 0]);
  assert.ok(a.length >= 2 && b.length >= 2); for (let i = 0; i < Math.min(a.length, b.length); i++) assert.equal(a[i], b[i]);
  assert.notDeepEqual(E.newDaily(d).board, E.newDaily(E.dailyFor(2027, 1, 6)).board);
  assert.equal(d.id, '2027-01-05');
});
test('a saved state survives JSON and plays on the same way', () => {
  const s = E.newGame(42), t = JSON.parse(JSON.stringify(s));
  assert.deepEqual(t, s); assert.deepEqual(E.place(t, 0, 3, 3), E.place(s, 0, 3, 3));
});
test('a new best is reported once', () => {
  const s = make({ best: 5, score: 4, tray: [P('Bar2'), P('Dot', 1, 0, 200), null] }), r = E.place(s, 0, 0, 0)!; assert.ok(r.out.newBest);
  assert.ok(!E.place(r.state, 1, 3, 1)!.out.newBest);
});
assert.equal(LINES.length, 16);
