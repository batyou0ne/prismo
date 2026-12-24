import { Platform, type TextStyle } from 'react-native';
import type { Color } from './engine/board.ts';

export const C = {
  night: '#0b0f2a', ink: '#1b1033', text: '#ffffff', dim: 'rgba(255,255,255,0.72)', accent: '#ffc857', danger: '#ff8a8a',
  good: '#3ddc97', sky: '#4cc9f0', line: 'rgba(255,255,255,0.09)', edge: 'rgba(255,255,255,0.18)', fill: 'rgba(255,255,255,0.08)',
  card: '#2a2140',
};
export const GEM: Record<Color, string> = { 1: '#ff6b6b', 2: '#ffc857', 3: '#3ddc97', 4: '#4cc9f0', 5: '#9b5de5' };
export const RAINBOW = [GEM[1], GEM[2], GEM[3], GEM[4], '#b689f0'];

const f = (fontFamily: string, fontSize: number): TextStyle => ({ fontFamily, fontSize, color: C.text });
export const T = {
  huge: f('Black', 54), title: f('Black', 28), head: f('Heavy', 19), body: f('Bold', 16), label: f('Bold', 14), small: f('Bold', 12.5),
};
/** Native animations everywhere except in the browser, which has no native driver. */
export const NATIVE = Platform.OS !== 'web';
