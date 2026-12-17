// Musica del trailer di DREAN (tools/trailer.gd, montaggio in DaVinci Resolve). Uso: node tools/trailer_musica.mjs
// Scritta sugli stacchi del montaggio (tools/trailer_monta.lua): 96 battiti, una battuta = 2,5 s, re minore come il gioco
// (il tema re-mi-la, le lettere di DREAN che sono anche note), il titolo in re maggiore come nel teaser.
// Usa gli strumenti di gen_audio.mjs (letti da lì, senza toccarlo) a 48 kHz. Esce in build/trailer/music/musica.wav e, normalizzata con ffmpeg, trailer_musica.wav.
import fs from 'node:fs';
const ROOT = new URL('../', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1').replaceAll('%20', ' ');
const src = fs.readFileSync(ROOT + 'tools/gen_audio.mjs', 'utf8');
const a = src.indexOf('const SR'), b = src.indexOf('const S = ');
const OUT = ROOT + 'build/trailer/';
fs.mkdirSync(OUT + 'music', { recursive: true });
const K = new Function('fs', 'OUT', src.slice(a, b).replace('const SR = 32000', 'const SR = 48000') +
  '; return { Song, I, midi, chord, SR, TAU };')(fs, OUT);
const { Song, midi, SR, TAU } = K;

const BAR = 2.5;               // secondi per battuta
const s = new Song(96, 44);    // 110 s
let q = 417; const r = () => { q = (q * 1103515245 + 12345) >>> 0; return q / 4294967296 * 2 - 1; };
const add = (t, n, fn, pan = 0) => { const s0 = Math.round(t * SR); for (let i = 0; i < n && s0 + i < s.n; i++) { const x = fn(i / SR, i / n); s.L[s0 + i] += x * (1 - pan) * .5 * 2; s.R[s0 + i] += x * (1 + pan) * .5 * 2; s.eL[s0 + i] += x * .15; s.eR[s0 + i] += x * .15; } };
// colpo basso: un tonfo che scende, con un po' di rumore in testa
const tonfo = (t, v = .6) => { let ph = 0; add(t, Math.round(2.2 * SR), (u) => { ph += TAU * (32 + 60 * Math.exp(-u * 9)) / SR; return (Math.sin(ph) * Math.exp(-u * 1.6) + r() * .5 * Math.exp(-u * 30)) * v * .3; }); };
// salita di rumore filtrato, che si apre e cresce fino a t1
const salita = (t0, t1, v = .25) => { let y = 0; add(t0, Math.round((t1 - t0) * SR), (u, k) => { y += (r() - y) * (.01 + .5 * k * k); return y * v * k * k * 1.2; }); };
// battito di cuore lontano
const cuore = (t, v = .3) => { for (const d of [0, .22]) { let ph = 0; add(t + d, Math.round(.3 * SR), (u) => { ph += TAU * 48 / SR; return Math.sin(ph) * Math.exp(-u * 14) * (d ? v * .7 : v); }); } };
// rullante che si infittisce fino a t1
const rullo = (t0, t1, v = .3) => { let t = t0, k = 0; while (t < t1) { const p = (t - t0) / (t1 - t0); add(t, Math.round(.12 * SR), (u) => r() * Math.exp(-u * 30) * v * (.3 + .7 * p)); t += .3125 / (1 + Math.floor(p * 3)); k++; } };
const B = x => x * BAR;

// ---- I. 0-3,75 la sveglia al buio, 4:17 sulla battuta 1
s.chords('pad', 'Dm', { v: .08, oct: 2, from: 0, to: 1.5 });
s.note('bell', midi('d4'), B(1), 1.8, .3, 0, .6); tonfo(B(1), .35);
// 3,75-8,75 Ivo a letto: il carillon
s.chords('pad', 'Dm Bbmaj7', { v: .09, oct: 3, from: 1.5, to: 3.5, beats: 4 });
s.seq('box', 'd5 - e5 - a5 - - - | f5 - e5 - d5 - - -', { v: .2, send: .55, from: 1.5, to: 3.5 });
// 8,75-15 lo spot suona la sua musichetta: qui solo un fondo basso
s.chords('pad', 'Dm', { v: .045, oct: 2, from: 3.5, to: 6 });
// 15-30 cartello, la Direttrice, cartello, la discesa: sale
s.note('bell', midi('a4'), B(6), 2, .16, .3, .7);
s.chords('pad', 'Dm Bb Gm A', { v: .1, oct: 3, from: 6, to: 12 });
s.seq('box', '. . . . d5 - e5 - | a5 - - - . . . . | . . . . f5 - e5 - | d5 - - - . . . .', { v: .13, send: .6, from: 7, to: 9.5 });
s.seq('glass', 'd5 a5 e6 a5 f5 a5 e6 a5', { step: .25, v: .06, send: .6, from: 9.5, to: 12 });
for (let i = 0; i < 10; i++) for (const m of ['d4', 'a4', 'f5']) s.note('choir', midi(m), B(9.5) + i * .625, .7, .02 + i * .009, 0, .5);
salita(B(10.5), B(12), .22);
// ---- II. 30-37,5 i Distretti: il passo del gioco
s.note('bell', midi('d5'), B(12), 1.6, .2, 0, .5); tonfo(B(12), .4);
s.bass('bass', 'Dm Bb F C', 'x.5.x.5.', { v: .24, from: 12, to: 15 });
s.drums('x...x...', '....o...', 'x.x.x.x.', { v: .3, from: 12, to: 15 });
s.chords('pluck', 'Dm Bb F C', { v: .12, oct: 4, pat: '01210121', from: 12, to: 15 });
s.seq('box', 'd5 - e5 - a5 - g5 e5 | f5 - e5 d5 . a4 c5 .', { v: .17, send: .4, from: 12, to: 15 });
// 37,5-45 «C'è un buco»: quasi niente
s.chords('pad', 'Dm7 Bbmaj7 Dm7', { v: .07, oct: 3, from: 15, to: 18 });
// 45-50 il ponte a occhi chiusi: vetro
s.chords('pad', 'Dsus Asus', { v: .08, oct: 3, from: 18, to: 20 });
s.seq('glass', 'd6 a5 e6 a5 f6 a5 e6 a5', { step: .25, v: .07, send: .7, pan: .2, from: 18, to: 20 });
// 50-52,5 cartello: sale
s.chords('pad', 'A', { v: .1, oct: 2, from: 20, to: 21 }); salita(B(20), B(21), .3); rullo(B(20.5), B(21), .25);
// 52,5-60 gli scontri
tonfo(B(21), .5);
s.bass('sbass', 'Dm Bb Gm A', 'x.xx.x8.', { v: .26, from: 21, to: 24 });
s.drums('x..x..x.', '....x...', 'x.x.x.xx', { v: .45, from: 21, to: 24 });
s.seq('lead', 'd5 - e5 - a5 - g5 e5 | f5 e5 d5 - a5 - - -', { v: .14, from: 21, to: 24, send: .3 });
s.chords('square', 'Dm Bb Gm A', { v: .05, oct: 4, pat: '0.1.2.1.0.1.2.1.', pan: .4, from: 22, to: 24 });
// 60-62,5 «Non serve fare male a nessuno.»: si ferma
s.note('bell', midi('d5'), B(24), 2.2, .22, 0, .7); s.chords('pad', 'Bbmaj7', { v: .09, oct: 3, from: 24, to: 25 });
// 62,5-67,5 la nonna si sveglia: maggiore, caldo
s.chords('choir', 'D G', { v: .09, oct: 4, from: 25, to: 27 }).chords('pad', 'D G', { v: .1, oct: 3, from: 25, to: 27 });
s.seq('box', 'f#5 - a5 - d6 - - - | e6 - d6 - b5 - a5 -', { v: .15, send: .6, from: 25, to: 27 });
salita(B(26.3), B(27), .35); rullo(B(26.5), B(27), .3);
// ---- III. 67,5-80 tutto quello che c'è: pieno, poi più fitto
tonfo(B(27), .6);
s.bass('sbass', 'Dm Bb Gm A Dm', 'xxx8xx5x', { v: .28, from: 27, to: 32 });
s.drums('x..x..x.x..x.x..', '....x.......x..o', 'x.xxx.xxx.xxx.xx', { v: .5, beats: 8, from: 27, to: 30 });
s.drums('x.x.x.x.x.x.x.x.', '....x.......x.x.', 'xxxxxxxxxxxxxxxx', { v: .52, beats: 8, from: 30, to: 31.5 });
s.chords('organ', 'Dm Bb Gm A Dm', { v: .07, oct: 4, pat: 'x..x..x.', from: 27, to: 32 });
s.seq('lead', 'd5 - e5 - a5 - - - | g5 f5 e5 - f5 - d5 - | bb4 - d5 - f5 - - - | c#5 - e5 - a5 - - - | d6 - c6 - a5 - e5 -', { v: .18, from: 27, to: 32 });
s.chords('choir', 'Dm Bb Gm A Dm', { v: .07, oct: 4, from: 28, to: 32 });
s.seq('pulse', 'd6 a5 f5 a5 e6 a5 f5 a5', { step: .25, v: .07, pan: .4, from: 30, to: 32 });
rullo(B(31.5), B(32), .4); salita(B(31), B(32), .3);
// ---- 80: il colpo, poi il tetto sotto la pioggia, quasi in silenzio
tonfo(B(32), .8);
for (const [m, v, p] of [['d3', .2, 0], ['a3', .14, -.3], ['d4', .12, .3]]) s.note('choir', midi(m), B(32), 2.4, v, p, .6);
s.note('bell', midi('d5'), B(32), 2.5, .25, 0, .7);
s.chords('pad', 'Dm', { v: .045, oct: 2, from: 33, to: 38 });
for (let i = 0; i < 9; i++) cuore(B(33) + i * 1.6, .16);
s.note('box', midi('a4'), B(36.5), .5, .1, 0, .7); s.note('box', midi('e5'), B(37), .5, .08, 0, .7);
// ---- 95: il titolo, in re maggiore
for (const [m, v, p] of [['d5', .3, 0], ['a5', .2, .3], ['d6', .12, -.3]]) s.note('bell', midi(m), B(38), 2.4, v, p, .7);
tonfo(B(38), .45);
s.chords('choir', 'D', { v: .1, oct: 4, from: 38, to: 39.6 }).chords('pad', 'D Bm7 G D', { v: .1, oct: 3, from: 38, to: 41.6 });
s.seq('box', '. . . . d5 - e5 - | a5 - - - f#5 - e5 - | d5 - - - - - - -', { v: .17, send: .6, from: 38.4, to: 41.4 });
s.note('bell', midi('e5'), B(39.6), 1.6, .14, .2, .7);
s.save('musica', { echo: .4 });
// Volume da web (-16 LUFS, picchi a -1,5 dB) con ffmpeg: è il file che usa il montaggio.
import { execFileSync } from 'node:child_process';
execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', OUT + 'music/musica.wav', '-af', 'loudnorm=I=-16:TP=-1.5:LRA=14',
  '-ar', '48000', '-c:a', 'pcm_s24le', OUT + 'music/trailer_musica.wav'], { stdio: 'inherit' });
console.log('scritto build/trailer/music/trailer_musica.wav');
