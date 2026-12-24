// Draws gems, background, icons and store graphics with headless Chrome: npm run assets
import { execFileSync, spawn } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const CHROME = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const root = fileURLToPath(new URL('../', import.meta.url)), tmp = mkdtempSync(join(tmpdir(), 'prismo-'));
for (const d of ['assets/gems', 'store']) mkdirSync(join(root, d), { recursive: true });

const COLORS = { coral: ['#ffa5a0', '#ff6b6b', '#ad4a57'], amber: ['#ffdd98', '#ffc857', '#b08648'], mint: ['#80e9bb', '#3ddc97', '#2c9471'], sky: ['#8adef6', '#4cc9f0', '#3889ad'], violet: ['#be96ef', '#9b5de5', '#6b40a4'] };
const SYMBOL = {
  coral: '<path d="M50 27 L75 70 L25 70 Z"/>', amber: '<circle cx="50" cy="50" r="22"/>', mint: '<rect x="30" y="30" width="40" height="40" rx="6"/>',
  sky: '<path d="M50 23 L77 50 L50 77 L23 50 Z"/>', violet: '<path d="M50 22 L58 41 L78 43 L63 57 L67 77 L50 66 L33 77 L37 57 L22 43 L42 41 Z"/>',
};
let ids = 0;
const gem = (name, x, y, s, symbol = false) => {
  const [a, b, c] = COLORS[name], id = `g${ids++}`;
  return `<g transform="translate(${x} ${y}) scale(${s / 100})"><defs><linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".5" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></linearGradient><linearGradient id="${id}s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".42"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>
  <rect width="100" height="100" rx="21" fill="url(#${id})"/><rect x="11" y="11" width="78" height="78" rx="13" fill="url(#${id}s)"/>${symbol ? `<g opacity=".34" fill="#160c2e" stroke="#160c2e" stroke-width="5" stroke-linejoin="round">${SYMBOL[name]}</g>` : ''}
  <rect x="2" y="2" width="96" height="96" rx="19" fill="none" stroke="#fff" stroke-opacity=".38" stroke-width="4"/></g>`;
};
const logo = (cx, cy, s, symbol) => ['violet', 'sky', 'mint'].map((n, i) => gem(n, cx + (i - 1.5) * s * 1.05, cy - s * 1.03, s, symbol)).join('') + ['amber', 'coral'].map((n, i) => gem(n, cx + (i - 1) * s * 1.05, cy + s * 0.03, s, symbol)).join('');
const night = (w, h) => { const u = `n${ids++}`; return `<defs><linearGradient id="${u}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#24133f"/><stop offset="1" stop-color="#0b0f2a"/></linearGradient>
  ${[['v', '#9b5de5'], ['k', '#4cc9f0'], ['r', '#ff6b6b']].map(([i, c]) => `<radialGradient id="${u}${i}"><stop offset="0" stop-color="${c}" stop-opacity=".38"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`).join('')}</defs>
  <rect width="${w}" height="${h}" fill="url(#${u})"/><circle cx="${w * 0.25}" cy="${h * 0.3}" r="${Math.max(w, h) * 0.4}" fill="url(#${u}v)"/><circle cx="${w * 0.85}" cy="${h * 0.55}" r="${Math.max(w, h) * 0.36}" fill="url(#${u}k)"/><circle cx="${w * 0.35}" cy="${h * 0.95}" r="${Math.max(w, h) * 0.28}" fill="url(#${u}r)"/>`; };
const rainbow = '<defs><linearGradient id="rb"><stop offset="0" stop-color="#ff6b6b"/><stop offset=".25" stop-color="#ffc857"/><stop offset=".5" stop-color="#3ddc97"/><stop offset=".75" stop-color="#4cc9f0"/><stop offset="1" stop-color="#9b5de5"/></linearGradient></defs>';
const white = (cx, cy, s) => [[-1.5, -1.03], [-0.5, -1.03], [0.5, -1.03], [-1, 0.03], [0, 0.03]].map(([x, y]) => `<rect x="${cx + x * s * 1.05}" y="${cy + y * s}" width="${s}" height="${s}" rx="${s * 0.21}" fill="#fff"/>`).join('');
const font = `<style>@font-face{font-family:N;src:url(file://${root}node_modules/@expo-google-fonts/nunito/900Black/Nunito_900Black.ttf)}</style>`;

/** file, width, height, svg, transparent */
const JOBS = [
  ...Object.keys(COLORS).flatMap((n) => [[`assets/gems/${n}.png`, 144, 144, `<svg viewBox="0 0 100 100">${gem(n, 0, 0, 100)}`, true], [`assets/gems/${n}-symbol.png`, 144, 144, `<svg viewBox="0 0 100 100">${gem(n, 0, 0, 100, true)}`, true]]),
  ['assets/background.png', 540, 1170, `<svg viewBox="0 0 540 1170">${night(540, 1170)}`],
  ['assets/rainbow.png', 512, 16, `<svg viewBox="0 0 512 16">${rainbow}<rect width="512" height="16" fill="url(#rb)"/>`],
  ['assets/icon.png', 1024, 1024, `<svg viewBox="0 0 1024 1024">${night(1024, 1024)}${logo(512, 512, 250)}`],
  // Android masks the icon: everything important stays in the middle 66%.
  ['assets/adaptive-foreground.png', 1024, 1024, `<svg viewBox="0 0 1024 1024">${logo(512, 512, 178)}`, true],
  ['assets/adaptive-background.png', 1024, 1024, `<svg viewBox="0 0 1024 1024">${night(1024, 1024)}`],
  ['assets/adaptive-monochrome.png', 1024, 1024, `<svg viewBox="0 0 1024 1024">${white(512, 512, 178)}`, true],
  ['assets/splash.png', 1024, 1024, `<svg viewBox="0 0 1024 1024">${logo(512, 512, 178)}`, true],
  ['assets/favicon.png', 500, 500, `<svg viewBox="0 0 1024 1024">${night(1024, 1024)}${logo(512, 512, 250)}`],
  ['store/play-icon-512.png', 512, 512, `<svg viewBox="0 0 1024 1024">${night(1024, 1024)}${logo(512, 512, 250)}`],
  ['store/play-feature-1024x500.png', 1024, 500, `<svg viewBox="0 0 1024 500">${night(1024, 500)}${rainbow}${logo(262, 250, 108)}<text x="475" y="282" font-family="N" font-size="132" fill="url(#rb)">Prismo</text>`],
];
// One page holds every picture, so Chrome starts only once; ffmpeg then cuts the page up.
let x = 0, y = 0, rowHeight = 0, pageWidth = 0;
const placed = JOBS.map(([file, w, h, svg, clear]) => {
  if (x + w > 3200) { x = 0; y += rowHeight; rowHeight = 0; }
  const at = { file, w, h, clear, x, y, html: svg.replace('<svg', `<svg width="${w}" height="${h}" style="position:absolute;left:${x}px;top:${y}px"`) + '</svg>' };
  x += w; rowHeight = Math.max(rowHeight, h); pageWidth = Math.max(pageWidth, x);
  return at;
});
const html = join(tmp, 'page.html'), raw = join(tmp, 'page.png');
writeFileSync(html, `${font}<body style="margin:0;background:transparent">${placed.map((p) => p.html).join('')}`);
const chrome = spawn(CHROME, ['--headless=new', `--user-data-dir=${tmp}/profile`, '--no-first-run', '--hide-scrollbars', '--allow-file-access-from-files', '--force-device-scale-factor=1', '--default-background-color=00000000', `--window-size=${pageWidth},${y + rowHeight}`, `--screenshot=${raw}`, html], { stdio: 'ignore' });
const closed = new Promise((r) => chrome.on('exit', r));
// Chrome does not always quit after writing the picture: wait for the file, then close it.
for (let n = 0, last = -1; n < 300; n++) {
  await new Promise((r) => setTimeout(r, 200));
  const size = existsSync(raw) ? statSync(raw).size : 0;
  if (size && size === last) break;
  last = size;
}
chrome.kill(); await closed;
for (const p of placed) execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', raw, '-vf', `crop=${p.w}:${p.h}:${p.x}:${p.y}`, '-pix_fmt', p.clear ? 'rgba' : 'rgb24', join(root, p.file)]);
rmSync(tmp, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
console.log(`${JOBS.length} images ready`);
