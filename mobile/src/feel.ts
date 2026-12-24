// Sound and haptics. If either fails, the game goes on without it.
import { createAudioPlayer, setAudioModeAsync, type AudioPlayer } from 'expo-audio';
import * as H from 'expo-haptics';
import { Platform } from 'react-native';
import type { Settings } from './storage.ts';

const FILES = {
  pickup: require('../assets/sounds/pickup.wav'), place: require('../assets/sounds/place.wav'), clear: require('../assets/sounds/clear.wav'),
  multi: require('../assets/sounds/multi.wav'), harmony: require('../assets/sounds/harmony.wav'), power: require('../assets/sounds/power.wav'),
  over: require('../assets/sounds/over.wav'), best: require('../assets/sounds/best.wav'),
};
export type Sound = keyof typeof FILES;
const players: Partial<Record<Sound, AudioPlayer>> = {};
let on = { sound: false, haptics: false };

export function setFeel(s: Settings): void {
  on = s;
  if (!s.sound || players.best) return;
  // Respects the silent switch and keeps the player's own music going.
  setAudioModeAsync({ playsInSilentMode: false, interruptionMode: 'mixWithOthers' }).catch(() => {});
  try { for (const k of Object.keys(FILES) as Sound[]) { const p = createAudioPlayer(FILES[k]); p.volume = 0.7; players[k] = p; } } catch {}
}
export function play(name: Sound): void {
  const p = players[name];
  if (!on.sound || !p) return;
  try { p.seekTo(0).catch(() => {}); p.play(); } catch {}
}

const A = H.AndroidHaptics, I = H.ImpactFeedbackStyle, N = H.NotificationFeedbackType;
const BUZZ = {
  pickup: [A.Drag_Start, () => H.impactAsync(I.Light)],
  snap: [A.Segment_Frequent_Tick, () => H.selectionAsync()],
  place: [A.Virtual_Key, () => H.impactAsync(I.Medium)],
  refuse: [A.Reject, () => H.impactAsync(I.Soft)],
  clear: [A.Context_Click, () => H.impactAsync(I.Rigid)],
  big: [A.Confirm, () => H.notificationAsync(N.Success)],
  over: [A.Long_Press, () => H.notificationAsync(N.Error)],
} as const;
export function buzz(name: keyof typeof BUZZ): void {
  if (!on.haptics || Platform.OS === 'web') return;
  const [android, ios] = BUZZ[name];
  // This Android call needs no vibrate permission and follows the phone's own touch-feedback setting.
  (Platform.OS === 'android' ? H.performAndroidHapticsAsync(android) : ios()).catch(() => {});
}
