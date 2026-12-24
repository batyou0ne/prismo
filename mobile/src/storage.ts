import AsyncStorage from '@react-native-async-storage/async-storage';
import { dailyFor, type Daily, type State } from './engine/engine.ts';
import { NEW_PROGRESS, type Progress, type Run } from './engine/tower.ts';

export interface Settings { sound: boolean; haptics: boolean; reduceMotion: boolean; symbols: boolean }
export interface Save {
  v: 1;
  settings: Settings;
  tutorialDone: boolean;
  best: number;
  endless: State | null;
  daily: { id: string; best: number; state: State | null } | null;
  dailyStreak: number;
  lastDailyWin: string | null;
  run: Run | null;
  progress: Progress;
}
export const NEW_SAVE: Save = {
  v: 1, settings: { sound: true, haptics: true, reduceMotion: false, symbols: true }, tutorialDone: false,
  best: 0, endless: null, daily: null, dailyStreak: 0, lastDailyWin: null, run: null, progress: NEW_PROGRESS,
};
const KEY = 'prismo.save';

export async function loadSave(): Promise<Save> {
  try {
    const raw = JSON.parse((await AsyncStorage.getItem(KEY)) ?? 'null') as Partial<Save> | null;
    if (raw?.v !== 1) return NEW_SAVE;
    return { ...NEW_SAVE, ...raw, settings: { ...NEW_SAVE.settings, ...raw.settings }, progress: { ...NEW_PROGRESS, ...raw.progress } };
  } catch { return NEW_SAVE; }
}
// Writes queue up, so an older state never lands on top of a newer one.
let queue: Promise<unknown> = Promise.resolve();
export function writeSave(s: Save): void {
  queue = queue.then(() => AsyncStorage.setItem(KEY, JSON.stringify(s))).catch(() => {});
}

export function today(offset = 0): Daily {
  const d = new Date();
  d.setDate(d.getDate() + offset);
  return dailyFor(d.getFullYear(), d.getMonth() + 1, d.getDate());
}
/** The streak still counts if the last win was today or yesterday. */
export const liveStreak = (s: Save): number =>
  s.lastDailyWin === today().id || s.lastDailyWin === today(-1).id ? s.dailyStreak : 0;
