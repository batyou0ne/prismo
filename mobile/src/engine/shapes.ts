/** Every shape the dealer can deal. Rotations of a family share its weight. */
export interface Shape {
  family: string;
  /** [row, col] from the top-left corner. */
  cells: readonly (readonly [number, number])[];
  w: number;
  h: number;
  weight: number;
  /** Index in SHAPES after a clockwise quarter turn. */
  turned: number;
}

const FAMILIES: [string, string[], number][] = [
  ['Dot', ['X'], 3],
  ['Bar2', ['XX'], 5],
  ['Bar3', ['XXX'], 6],
  ['Bar4', ['XXXX'], 5],
  ['Bar5', ['XXXXX'], 3],
  ['Corner3', ['X.', 'XX'], 6],
  ['Square', ['XX', 'XX'], 6],
  ['L4', ['X.', 'X.', 'XX'], 7],
  ['J4', ['.X', '.X', 'XX'], 7],
  ['T4', ['XXX', '.X.'], 6],
  ['S4', ['.XX', 'XX.'], 4],
  ['Z4', ['XX.', '.XX'], 4],
  ['Corner5', ['X..', 'X..', 'XXX'], 3],
  ['Plus', ['.X.', 'XXX', '.X.'], 1.5],
];

const turn = (p: string[]): string[] =>
  Array.from({ length: p[0].length }, (_, c) => Array.from({ length: p.length }, (_, r) => p[p.length - 1 - r][c]).join(''));

export const SHAPES: readonly Shape[] = FAMILIES.flatMap(([family, pattern, weight]) => {
  const rotations: string[][] = [pattern];
  for (let q = turn(pattern); q.join('/') !== pattern.join('/'); q = turn(q)) rotations.push(q);
  return rotations.map((p, i) => ({
    family, rotations: rotations.length, i,
    cells: p.flatMap((row, r) => [...row].flatMap((ch, c) => (ch === 'X' ? [[r, c] as const] : []))),
    w: p[0].length, h: p.length, weight: weight / rotations.length,
  }));
}).map(({ rotations, i, ...s }, index) => ({ ...s, turned: index - i + ((i + 1) % rotations) }));

export const shapeIndex = (family: string, rotation = 0): number => SHAPES.findIndex((s) => s.family === family) + rotation;
export const isLarge = (shape: number): boolean => SHAPES[shape].cells.length >= 5;
/** Squares, dots and pluses look the same after a turn. */
export const canTurn = (shape: number): boolean => SHAPES[shape].turned !== shape;
export function rotationsOf(shape: number): number[] {
  const all = [shape];
  for (let s = SHAPES[shape].turned; s !== shape; s = SHAPES[s].turned) all.push(s);
  return all;
}
