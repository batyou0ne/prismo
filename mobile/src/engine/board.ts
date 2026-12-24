import { SHAPES } from './shapes.ts';

export const SIZE = 8;
export const COLORS = [1, 2, 3, 4, 5] as const;
/** coral, amber, mint, sky, violet */
export type Color = (typeof COLORS)[number];
export type Cell = 0 | Color;
/** 64 cells, row by row. 0 is empty. */
export type Board = readonly Cell[];
/** 0…7 are rows, 8…15 are columns. */
export type Line = number;
export type LineRule = 'all' | 'columns' | 'rows';

export const emptyBoard = (): Cell[] => Array<Cell>(SIZE * SIZE).fill(0);
export const isRow = (line: Line): boolean => line < SIZE;
export const LINES: readonly (readonly number[])[] = Array.from({ length: SIZE * 2 }, (_, l) =>
  Array.from({ length: SIZE }, (_, i) => (l < SIZE ? l * SIZE + i : i * SIZE + l - SIZE)));

export function canPlace(b: Board, shape: number, row: number, col: number): boolean {
  const s = SHAPES[shape];
  if (row < 0 || col < 0 || row + s.h > SIZE || col + s.w > SIZE) return false;
  for (const [r, c] of s.cells) if (b[(row + r) * SIZE + col + c]) return false;
  return true;
}
export function fitsAnywhere(b: Board, shape: number): boolean {
  const s = SHAPES[shape];
  for (let r = 0; r <= SIZE - s.h; r++) for (let c = 0; c <= SIZE - s.w; c++) if (canPlace(b, shape, r, c)) return true;
  return false;
}
export function cellsAt(shape: number, row: number, col: number): number[] {
  return SHAPES[shape].cells.map(([r, c]) => (row + r) * SIZE + col + c);
}
export function fullLines(b: Board, rule: LineRule = 'all'): Line[] {
  const out: Line[] = [];
  for (let l = 0; l < LINES.length; l++) {
    if (rule === 'columns' && isRow(l)) continue;
    if (rule === 'rows' && !isRow(l)) continue;
    if (LINES[l].every((i) => b[i])) out.push(l);
  }
  return out;
}
/** The most common color of a line and how many gems have it. */
export function mainColor(b: Board, line: Line): { color: Cell; count: number } {
  const n = [0, 0, 0, 0, 0, 0];
  for (const i of LINES[line]) n[b[i]]++;
  let color: Cell = 0;
  for (const c of COLORS) if (n[c] > (color ? n[color] : 0)) color = c;
  return { color, count: color ? n[color] : 0 };
}
