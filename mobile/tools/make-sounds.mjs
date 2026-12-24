// Synthesizes every sound effect, so the game ships no third-party audio: npm run assets
import { mkdirSync, writeFileSync } from 'node:fs';
const RATE = 44100, dir = new URL('../assets/sounds/', import.meta.url);
mkdirSync(dir, { recursive: true });
/** [frequency, start, length, gain, bright] */
const SOUNDS = {
  pickup: [[880, 0, 0.05, 0.25]],
  place: [[220, 0, 0.09, 0.55], [440, 0, 0.05, 0.2]],
  clear: [[659.3, 0, 0.3, 0.5, 1], [987.8, 0.06, 0.36, 0.5, 1]],
  multi: [[523.3, 0, 0.3, 0.45, 1], [659.3, 0.06, 0.3, 0.45, 1], [784, 0.12, 0.34, 0.45, 1], [1046.5, 0.18, 0.45, 0.45, 1]],
  harmony: [523.3, 659.3, 784, 987.8, 1174.7, 1568].map((f, i) => [f, i * 0.05, 0.5, 0.35, 1]),
  power: [[392, 0, 0.2, 0.4], [784, 0.08, 0.4, 0.4, 1]],
  over: [[392, 0, 0.3, 0.4], [311.1, 0.2, 0.3, 0.4], [261.6, 0.4, 0.6, 0.4]],
  best: [[784, 0, 0.2, 0.5, 1], [1046.5, 0.1, 0.2, 0.5, 1], [1568, 0.2, 0.55, 0.5, 1]],
};
for (const [name, notes] of Object.entries(SOUNDS)) {
  const n = Math.ceil((Math.max(...notes.map(([, s, l]) => s + l)) + 0.02) * RATE), data = new Float64Array(n);
  for (const [f, start, len, gain, bright] of notes) {
    const from = Math.floor(start * RATE), count = Math.floor(len * RATE);
    for (let i = 0; i < count && from + i < n; i++) {
      const t = i / RATE, end = Math.min(1, (len - t) / 0.015);
      const s = Math.sin(2 * Math.PI * f * t) + (bright ? 0.3 * Math.sin(2 * Math.PI * f * 2.01 * t) : 0);
      data[from + i] += s * Math.min(1, t / 0.004) * Math.exp(-t * (bright ? 9 : 22)) * end * gain * 0.6;
    }
  }
  const wav = Buffer.alloc(44 + n * 2);
  wav.write('RIFF', 0); wav.writeUInt32LE(36 + n * 2, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22); wav.writeUInt32LE(RATE, 24); wav.writeUInt32LE(RATE * 2, 28);
  wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(n * 2, 40);
  data.forEach((v, i) => wav.writeInt16LE(Math.round(Math.tanh(v) * 32000), 44 + i * 2));
  writeFileSync(new URL(`${name}.wav`, dir), wav);
}
console.log('sounds ready');
