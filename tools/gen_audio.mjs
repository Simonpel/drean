// Sintetizza musica ed effetti di DREAN in assets/music e assets/sfx. Uso: node tools/gen_audio.mjs
// Tema ricorrente: le note D - E - A (re, mi, la): le lettere di DREAN che sono anche note.
import fs from 'node:fs';
const OUT = new URL('../assets/', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1').replaceAll('%20', ' ');
fs.mkdirSync(OUT + 'music', { recursive: true }); fs.mkdirSync(OUT + 'sfx', { recursive: true });
const SR = 32000, TAU = Math.PI * 2;
let seed = 1; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const N = { c: 0, d: 2, e: 4, f: 5, g: 7, a: 9, b: 11 };
const midi = s => { const m = /^([a-g])([#b]?)(-?\d)$/.exec(s); return 12 * (+m[3] + 1) + N[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0); };
const hz = m => 440 * 2 ** ((m - 69) / 12);
const CH = { '': [0, 4, 7], m: [0, 3, 7], '7': [0, 4, 7, 10], m7: [0, 3, 7, 10], maj7: [0, 4, 7, 11], sus: [0, 5, 7], dim: [0, 3, 6], add9: [0, 4, 7, 14], m9: [0, 3, 7, 14], '5': [0, 7, 12], aug: [0, 4, 8] };
const chord = (s, o = 3) => { const m = /^([A-G])([#b]?)(.*)$/.exec(s); const r = midi(m[1].toLowerCase() + m[2] + o); return CH[m[3]].map(i => r + i); };

// Strumenti: (freq, t, durata) -> campione
const saw = p => 2 * (p - Math.floor(p + .5)), sq = (p, d = .5) => (p % 1) < d ? 1 : -1, tri = p => 4 * Math.abs((p % 1) - .5) - 1;
const env = (t, d, a, r) => Math.min(1, t / a) * (t > d ? Math.max(0, 1 - (t - d) / r) : 1);
const I = {
  pulse: { r: .08, f: (f, t, d) => sq(f * t + .003 * Math.sin(t * 34), .25) * env(t, d, .005, .08) * (.5 + .5 * Math.exp(-t * 3)) * .5 },
  square: { r: .06, f: (f, t, d) => sq(f * t) * env(t, d, .004, .06) * .4 * (.4 + .6 * Math.exp(-t * 5)) },
  tri: { r: .1, f: (f, t, d) => tri(f * t) * env(t, d, .006, .1) },
  bass: { r: .06, f: (f, t, d) => (tri(f * t) * .8 + Math.sin(TAU * f * t) * .5) * env(t, d, .004, .06) * (.6 + .4 * Math.exp(-t * 4)) },
  sbass: { r: .05, f: (f, t, d) => Math.tanh(saw(f * t) * 1.3 * (.3 + Math.exp(-t * 6)) + Math.sin(TAU * f * t)) * env(t, d, .003, .05) * .7 },
  bell: { r: 1.2, f: (f, t, d) => Math.sin(TAU * f * t + 2.2 * Math.exp(-t * 4) * Math.sin(TAU * f * 3.01 * t)) * Math.exp(-t * 2.4) * .7 },
  box: { r: .9, f: (f, t, d) => (Math.sin(TAU * f * t) + .35 * Math.sin(TAU * f * 4 * t) * Math.exp(-t * 9)) * Math.exp(-t * 3.4) * .7 },
  pluck: { r: .3, f: (f, t, d) => (tri(f * t) * .6 + sq(f * t, .3) * .25 * Math.exp(-t * 14)) * Math.exp(-t * 5) },
  ep: { r: .4, f: (f, t, d) => Math.sin(TAU * f * t + 1.1 * Math.exp(-t * 3) * Math.sin(TAU * f * 2 * t)) * env(t, d, .006, .4) * (.35 + .65 * Math.exp(-t * 2)) * .7 },
  pad: { r: 1.1, f: (f, t, d) => (tri(f * t * 1.003) + tri(f * t * .997 + .3) + Math.sin(TAU * f * t * .5)) * .3 * env(t, d, .5, 1.1) },
  organ: { r: .15, f: (f, t, d) => (Math.sin(TAU * f * t) + .5 * Math.sin(TAU * f * 2 * t) + .3 * Math.sin(TAU * f * 3 * t)) * .4 * env(t, d, .02, .15) * (1 + .12 * Math.sin(t * 38)) },
  choir: { r: .9, f: (f, t, d) => { const v = 1 + .006 * Math.sin(t * 31); return (Math.sin(TAU * f * t * v) + .5 * Math.sin(TAU * f * 2 * t * v + .4) + .18 * Math.sin(TAU * f * 3 * t)) * .42 * env(t, d, .28, .9); } },
  lead: { r: .12, f: (f, t, d) => Math.tanh((saw(f * t * 1.004) + saw(f * t * .996)) * .7) * env(t, d, .01, .12) * .45 * (1 + .1 * Math.sin(t * 36)) },
  glass: { r: 1.6, f: (f, t, d) => (Math.sin(TAU * f * t) + .4 * Math.sin(TAU * f * 2.76 * t) * Math.exp(-t * 5) + .2 * Math.sin(TAU * f * 5.4 * t) * Math.exp(-t * 9)) * Math.exp(-t * 1.7) * .5 },
};
// Mano umana: due numeri tra 0 e 1 presi dall'istante, dalla nota e dallo strumento. Niente rnd, così gli effetti restano identici.
const PIANO = new Set(['pad', 'choir']);
function umano(t, m, inst) { let x = (Math.round(t * 1000) * 73856093) ^ (m * 19349663) ^ (inst.length * 83492791 + inst.charCodeAt(0) * 2654435761); const u = () => { x ^= x << 13; x ^= x >>> 17; x ^= x << 5; return (x >>> 0) / 4294967296; }; u(); return [u(), u()]; }
// Riverbero a pettini e passa-tutto (tipo Freeverb), sulle mandate: dà una stanza alle note invece della sola eco.
// Gira due volte sul brano perché la coda della fine rientri all'inizio: le musiche vanno in loop.
function riverbero(song, L, R, wet = .3) {
  const { eL, eR, n } = song, C = [810, 862, 927, 984, 1032, 1082, 1130, 1173], A = [403, 320, 247, 163];
  const canale = (src, out, sp) => {
    const cb = C.map(d => ({ b: new Float32Array(d + sp), i: 0, z: 0 })), ab = A.map(d => ({ b: new Float32Array(d + sp), i: 0 }));
    for (let pass = 0; pass < 2; pass++) for (let i = 0; i < n; i++) {
      const x = src[i] * .3; let y = 0;
      for (const c of cb) { const o = c.b[c.i]; c.z = o * .72 + c.z * .28; c.b[c.i] = x + c.z * .86; c.i = (c.i + 1) % c.b.length; y += o; }
      for (const p of ab) { const o = p.b[p.i]; p.b[p.i] = y + o * .5; p.i = (p.i + 1) % p.b.length; y = o - y; }
      if (pass) out[i] += y * wet;
    }
  };
  canale(eL, L, 0); canale(eR, R, 23);
}
class Song {
  constructor(bpm, bars, beats = 4) { this.spb = 60 / bpm; this.beats = beats; this.len = bars * beats * this.spb; this.n = Math.round(this.len * SR); this.L = new Float32Array(this.n); this.R = new Float32Array(this.n); this.eL = new Float32Array(this.n); this.eR = new Float32Array(this.n); }
  note(inst, m, t, d, v = .3, pan = 0, send = .25) {
    // mano umana: ogni nota un filo prima o dopo (fino a 4 ms) e un po' più forte o più piano, sempre uguale a ogni rigenerazione (non usa rnd)
    const h = umano(t, m, inst), it = I[inst], f = hz(m), s0 = Math.max(0, Math.round(t * SR) + (PIANO.has(inst) ? 0 : Math.round((h[0] - .5) * .008 * SR))), n = Math.round((d + it.r) * SR);
    v *= 1 + (h[1] - .5) * .16; const l = v * Math.sqrt((1 - pan) / 2), r = v * Math.sqrt((1 + pan) / 2);
    for (let i = 0; i < n; i++) { const x = it.f(f, i / SR, d), k = (s0 + i) % this.n; this.L[k] += x * l; this.R[k] += x * r; this.eL[k] += x * l * send; this.eR[k] += x * r * send; }
  }
  // "d4 . e4 - a4": '.' pausa, '-' prolunga; ripete fino alla fine
  seq(inst, str, { step = .5, v = .3, pan = 0, send = .25, from = 0, to = 1e9, gate = .92, tr = 0 } = {}) {
    const tk = str.trim().split(/[\s|]+/), end = Math.min(this.len, to * this.beats * this.spb), dt = step * this.spb; let t = from * this.beats * this.spb;
    while (t < end - .001) for (let i = 0; i < tk.length && t < end - .001; i++, t += dt) {
      if (tk[i] === '.' || tk[i] === '-') continue;
      let k = 1; while (tk[i + k] === '-') k++;
      for (const n of tk[i].split('+')) this.note(inst, midi(n) + tr, t, dt * k * gate, v, pan, send);
    }
    return this;
  }
  chords(inst, str, { v = .12, oct = 3, beats = 4, pat = null, send = .4, pan = 0, from = 0, to = 1e9 } = {}) {
    const tk = str.trim().split(/[\s|]+/), end = Math.min(this.len, to * this.beats * this.spb); let t = from * this.beats * this.spb, i = 0;
    for (; t < end - .001; t += beats * this.spb, i++) {
      const c = chord(tk[i % tk.length], oct);
      if (!pat) c.forEach((m, k) => this.note(inst, m, t, beats * this.spb * .96, v, pan + (k - 1) * .25, send));
      else { const p = [...pat]; p.forEach((x, k) => { const tt = t + k * beats * this.spb / p.length; if (x === 'x') c.forEach(m => this.note(inst, m, tt, this.spb * .22, v, pan, send)); else if (x !== '.') { const q = +x; this.note(inst, c[q % c.length] + 12 * Math.floor(q / c.length), tt, beats * this.spb / p.length * .9, v, pan + (q - 1.5) * .15, send); } }); }
    }
    return this;
  }
  bass(inst, str, pat, { v = .3, beats = 4, oct = 2, from = 0, to = 1e9 } = {}) {
    const tk = str.trim().split(/[\s|]+/), end = Math.min(this.len, to * this.beats * this.spb); let t = from * this.beats * this.spb, i = 0; const p = [...pat];
    for (; t < end - .001; t += beats * this.spb, i++) { const r = chord(tk[i % tk.length], oct); p.forEach((x, k) => { if (x === '.') return; const m = x === '5' ? r[0] + 7 : x === '8' ? r[0] + 12 : x === '3' ? r[1] : r[0]; this.note(inst, m, t + k * beats * this.spb / p.length, beats * this.spb / p.length * .85, v, 0, .05); }); }
    return this;
  }
  drums(k, s, h, { v = .5, beats = 4, from = 0, to = 1e9 } = {}) {
    const end = Math.min(this.len, to * this.beats * this.spb), len = beats * this.spb;
    const hit = (t, d, fn, vol, send) => { const s0 = Math.round(t * SR); for (let i = 0; i < d * SR; i++) { const x = fn(i / SR) * vol, j = (s0 + i) % this.n; this.L[j] += x * .7; this.R[j] += x * .7; this.eL[j] += x * send; this.eR[j] += x * send; } };
    for (let t = from * this.beats * this.spb; t < end - .001; t += len) {
      [...k].forEach((x, i) => x === 'x' && hit(t + i * len / k.length, .22, u => Math.sin(TAU * (48 * u + 9 * (1 - Math.exp(-u * 26)))) * Math.exp(-u * 13), v, .02));
      [...s].forEach((x, i) => x !== '.' && hit(t + i * len / s.length, .18, u => ((rnd() * 2 - 1) * .7 * Math.exp(-u * 18) + Math.sin(TAU * 190 * u) * Math.exp(-u * 30) * .5), v * (x === 'o' ? .3 : .6), .12));
      let last = 0; [...h].forEach((x, i) => x !== '.' && hit(t + i * len / h.length, x === 'o' ? .16 : .05, u => { const w = rnd() * 2 - 1, y = w - last; last = w; return y * .4 * Math.exp(-u * (x === 'o' ? 16 : 60)); }, v * .45, .05));
    }
    return this;
  }
  noise(v, lo = .02, wob = .1) { let a = 0, b = 0; for (let i = 0; i < this.n; i++) { const ph = Math.sin(TAU * i / this.n * Math.round(this.len * wob)); const m = v * (.6 + .4 * ph), fade = Math.min(1, i / 8000, (this.n - i) / 8000); a += (rnd() * 2 - 1 - a) * lo; b += (rnd() * 2 - 1 - b) * lo; this.L[i] += a * m * fade * 4; this.R[i] += b * m * fade * 4; } return this; }
  save(name, { echo = .34, beats = .75, gain = .82, lp = 1, fix = 0 } = {}) {
    const D = Math.round(beats * this.spb * SR), { L, R, eL, eR, n } = this, bl = new Float32Array(n), br = new Float32Array(n);
    for (let pass = 0; pass < 2; pass++) for (let i = 0; i < n; i++) { const k = (i - D + n) % n; bl[i] = eL[k] + br[k] * echo; br[i] = eR[k] + bl[k] * echo; }
    let pk = 0, la = 0, ra = 0;
    for (let i = 0; i < n; i++) { let a = L[i] + bl[i], b = R[i] + br[i]; if (lp < 1) { la += (a - la) * lp; ra += (b - ra) * lp; a = la; b = ra; } L[i] = a; R[i] = b; pk = Math.max(pk, Math.abs(a), Math.abs(b)); }
    riverbero(this, L, R);
    for (let i = 0; i < n; i++) pk = Math.max(pk, Math.abs(L[i]), Math.abs(R[i]));
    const g = fix || 1.25 / pk; for (let i = 0; i < n; i++) { L[i] = Math.tanh(L[i] * g) * gain; R[i] = Math.tanh(R[i] * g) * gain; }
    wav(OUT + `music/${name}.wav`, [L, R]); console.log(name, this.len.toFixed(1) + 's');
    return g;
  }
}
function wav(path, chs) {
  const n = chs[0].length, c = chs.length, b = Buffer.alloc(44 + n * c * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * c * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(c, 22); b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * c * 2, 28); b.writeUInt16LE(c * 2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * c * 2, 40);
  for (let i = 0; i < n; i++) for (let k = 0; k < c; k++) b.writeInt16LE(Math.max(-1, Math.min(1, chs[k][i])) * 32767 | 0, 44 + (i * c + k) * 2);
  fs.writeFileSync(path, b);
}
const S = (bpm, bars, beats) => new Song(bpm, bars, beats);
// (12/12) I TEMI DEI PERSONAGGI: tornano, cambiati, nei brani dove quella persona c'entra.
// Norden: la macchina da cucire. Sei punti uguali e due note che scendono, in sedicesimi (una battuta).
const CUCE = (a, b, c) => `${a} ${a} ${a} ${a} ${a} ${a} ${b} - ${c} - - - . . . .`;
const ZITTO = '. . . . . . . . . . . . . . . .';
// Brace: una nota tenuta, ripetuta, e giù; poi risale piano (otto battute sugli accordi Dm F Gm Bb Dm F A A).
const BRACE = 'a5 - a5 g5 e5 - - - | d5 - c5 d5 e5 - - - | g5 - g5 f5 d5 - - - | c5 - bb4 c5 d5 - - - | a5 - a5 g5 e5 - - - | d5 - c5 d5 e5 - - - | e5 - e5 d5 c#5 - - - | b4 - a4 b4 c#5 - - -';
// Andrea: la sua ninna nanna (la stessa della canzone a strati), in re minore e in quattro quarti.
const ANDREA_M = 'd5 - e5 - a5 - - - | a5 - - - . . . . | f5 - e5 - d5 - - - | . . . . . . . . | a4 - d5 - f5 - - - | e5 - - - c5 - - - | bb4 - d5 - g5 - - - | e5 - - - - - - -';

// ---------------------------------------------------------------- MUSICHE
S(66, 16).chords('pad', 'Dm7 Bbmaj7 Gm7 A7 Dm7 Bbmaj7 Gm9 Asus', { v: .16 }).seq('box', 'd5 - e5 - a5 - - - | f5 - e5 - d5 - - - | bb4 - d5 - g5 - - - | e5 - c#5 - a4 - - -', { step: .5, v: .26, send: .5 }).seq('bell', '. . . . . . a5 . . . . . . . e5 .', { v: .08, pan: .5, send: .7, from: 8 }).bass('bass', 'Dm7 Bbmaj7 Gm7 A7', 'x.....5.', { v: .24, from: 4 }).noise(.02).save('titolo', { echo: .5 });
S(84, 16).chords('ep', 'Dm7 Dm7 Gm7 Gm7 Bbmaj7 Bbmaj7 A7 A7', { v: .13, pat: 'x..x....' }).bass('bass', 'Dm7 Dm7 Gm7 Gm7 Bbmaj7 Bbmaj7 A7 A7', 'x...x.5.', { v: .26 }).drums('x.......', '....o...', 'x.x.x.x.', { v: .3 }).seq('tri', '. . d5 - e5 - . . | a5 - - g5 - e5 - . | . . f5 - e5 - d5 . | c#5 - - - . . . .', { v: .13, from: 4, send: .5 }).seq('square', 'a5 . . . . . . .', { v: .02, pan: -.6, send: .8 }).seq('pluck', [CUCE('f5', 'e5', 'd5'), ZITTO, CUCE('e5', 'd5', 'c#5'), ZITTO].join(' | '), { step: .25, v: .045, pan: .55, send: .3, from: 12 }).save('ufficio', { lp: .5 });
S(104, 16).chords('pluck', 'D A Bm7 G D A G A', { v: .16, pat: '01210121' }).bass('bass', 'D A Bm7 G D A G A', 'x.5.x.5.', { v: .28 }).drums('x...x...', '..x...x.', 'x.x.x.x.', { v: .3 }).seq('box', 'f#5 - e5 d5 a4 - d5 - | e5 - - c#5 a4 - - - | d5 - e5 - f#5 - a5 - | g5 - f#5 e5 d5 - - -', { v: .26, send: .4 }).seq('organ', 'a4 - - - - - - - | a4 - - - - - - - | b4 - - - - - - - | b4 - - - - - - -', { v: .07, from: 8 }).save('domenica');
S(72, 16, 3).chords('pad', 'Dm9 Bbmaj7 F C Gm7 Dm7 Bbmaj7 Asus', { v: .15, beats: 3 }).chords('pluck', 'Dm9 Bbmaj7 F C Gm7 Dm7 Bbmaj7 Asus', { v: .13, beats: 3, pat: '012321', send: .5 }).seq('glass', 'd5 - - e5 - - | a5 - - - - - | f5 - e5 c5 - - | e5 - - - - - | bb4 - - d5 - - | f5 - - a5 - - | g5 - f5 d5 - - | e5 - - - - -', { v: .2, send: .6 }).seq('box', 'd5 - e5 - a5 - | - - - . . . | f5 - e5 - d5 - | - - - . . . | a4 - d5 - f5 - | e5 - - c5 - - | bb4 - d5 - g5 - | e5 - - - - -', { v: .07, tr: 12, pan: -.35, send: .65, from: 8 }).noise(.07, .015, .2).save('mare', { echo: .45 });
S(118, 16).chords('organ', 'Dm Dm A7 A7 Gm Gm A7 Dm', { v: .1, pat: '.x.x.x.x', send: .1 }).bass('sbass', 'Dm Dm A7 A7 Gm Gm A7 Dm', 'x.5.x.5.', { v: .25 }).drums('x...x...', '..o...x.', 'xxx.xxx.', { v: .36 }).seq('pluck', 'd5 e5 f5 a5 - g5 f5 e5 | d5 - a4 - d5 - . . | c#5 d5 e5 g5 - f5 e5 c#5 | a4 - - - . . . . | bb4 d5 g5 bb5 - a5 g5 f5 | d5 - g5 - d5 - . . | c#5 e5 a5 g5 f5 e5 d5 c#5 | d5 - - - a4 . d4 .', { v: .24, send: .3 }).save('mercato');
S(58, 16).chords('choir', 'Dm Eb Dm Bbm Dm Eb Gm A7', { v: .12, oct: 3 }).seq('box', 'd5 - - e5 - - a5 - | - - . . . . . . | eb5 - - f5 - - bb4 - | - - . . . . . .', { v: .2, send: .6 }).seq('bass', 'd2 - - - . . . . | eb2 - - - . . . .', { v: .3 }).seq('glass', '. . . a6 . . . . . . . . . g#6 . .', { v: .04, pan: .6, send: .8 }).seq('glass', 'd5 . e5 . a5 - - - | f5 - eb5 - d5 - - - | . . . . . . . . | f4 - bb4 - db5 - c5 - | d5 - - - . . . . | . . . . . . . . | . . . . . . . . | . . . . . . . .', { v: .05, tr: 12, pan: .4, send: .7, from: 8 }).noise(.05, .01, .15).save('archivio', { echo: .55 });
S(50, 12).chords('pad', 'Dsus Dsus Asus Asus', { v: .14, oct: 4 }).seq('glass', 'd6 . . . e6 . . . | . . . . a5 . . . | . . . . . . . . | e6 . . . . . . .', { v: .14, send: .8 }).seq('choir', 'a4 - - - - - - - | - - - - . . . . | e4 - - - - - - - | - - - - . . . .', { v: .08 }).save('bianco', { echo: .6, beats: 1.5 });
S(92, 16).chords('ep', 'Dm7 Ebmaj7 Dm7 Abmaj7 Gm7 Ebmaj7 A7 A7', { v: .12, pat: 'x..x..x.' }).bass('sbass', 'Dm7 Ebmaj7 Dm7 Abmaj7 Gm7 Ebmaj7 A7 A7', 'x..x..x.', { v: .24 }).drums('x..x....', '....x..o', 'x.xxx.xx', { v: .34 }).seq('square', 'd5 . e5 . a5 . . a5 | ab5 . g5 . eb5 . . . | d5 . e5 . a5 . g5 . | eb5 - - - . . . .', { v: .1, send: .5 }).seq('tri', 'a5 - a5 g5 e5 - - - | d5 - c5 d5 eb5 - - - | . . . . . . . . | . . . . . . . . | g5 - g5 f5 d5 - - - | c5 - bb4 c5 d5 - - -', { v: .09, send: .5, from: 8, to: 14 }).noise(.03, .3, .3).save('torre', { echo: .4 });
S(46, 12).noise(.2, .008, .12).seq('tri', 'd3 - - - - - - - | - - - - e3 - - - | a2 - - - - - - - | - - - - . . . .', { v: .18, send: .5 }).seq('box', '. . . . . . . . | . . d5 - . . . . | . . . . . . e5 - | . . . . a4 - - -', { v: .13, send: .6 }).chords('pad', 'Dm Am Bb Gm', { v: .08, oct: 2 }).save('veglia', { echo: .5, lp: .45 });
// (la canzone di Andrea è in fondo al file: base + cinque strati, uno per ogni persona liberata)
S(126, 16).bass('sbass', 'Dm Dm Bb C Dm Dm Gm A', 'x.xx.x8.', { v: .27 }).drums('x..x..x.', '....x...', 'x.x.x.xx', { v: .46 }).seq('pulse', 'd5 . e5 . a5 - g5 e5 | f5 - e5 d5 . a4 c5 . | d5 . f5 . bb5 - a5 f5 | g5 - e5 c5 . e5 g5 .', { v: .22, send: .3 }).chords('square', 'Dm Dm Bb C Dm Dm Gm A', { v: .06, oct: 4, pat: '0.1.2.1.0.1.2.1.', pan: .4, from: 4 }).seq('lead', 'a5 - - g5 f5 - e5 - | d5 - - - e5 - f5 - | g5 - - f5 d5 - bb4 - | c#5 - - - e5 - a5 -', { v: .13, from: 8, pan: -.2 }).save('scontro');
S(148, 24).bass('sbass', 'Dm Dm Bb Bb Gm Gm A A', 'xxx8xx5x', { v: .28 }).drums('x..x..x.x..x.x..', '....x.......x..o', 'x.xxx.xxx.xxx.xx', { v: .5 }).chords('organ', 'Dm Dm Bb Bb Gm Gm A A', { v: .07, oct: 4, pat: 'x..x..x.' }).seq('lead', 'd5 - e5 - a5 - - - | g5 f5 e5 - f5 - d5 - | bb4 - d5 - f5 - - - | e5 d5 c5 - d5 - bb4 - | g4 - bb4 - d5 - g5 - | f5 - d5 - bb4 - d5 - | c#5 - e5 - a5 - - - | g5 - e5 - c#5 - a4 -', { v: .19 }).seq('pulse', 'd6 a5 f5 a5 d6 a5 e6 a5 | d6 a5 f5 a5 c6 a5 f5 a5 | d6 bb5 f5 bb5 d6 bb5 e6 bb5 | d6 bb5 f5 bb5 c6 bb5 g5 bb5', { v: .08, pan: .4, from: 8 }).save('boss');
S(108, 24).chords('choir', 'D Bm7 G A Bm7 F#m7 G A', { v: .09, oct: 4 }).bass('bass', 'D Bm7 G A Bm7 F#m7 G A', 'x.x.x.x.', { v: .28 }).drums('x.....x.', '....x...', 'x.x.x.x.', { v: .36 }).seq('bell', 'd5 - e5 - a5 - f#5 - | d5 - b4 - d5 - - - | b4 - d5 - g5 - f#5 - | e5 - - - c#5 - a4 -', { v: .24, send: .5 }).chords('pluck', 'D Bm7 G A Bm7 F#m7 G A', { v: .1, oct: 4, pat: '01234321', from: 8 }).seq('pluck', [CUCE('b4', 'a4', 'g4'), CUCE('c#5', 'b4', 'a4')].join(' | '), { step: .25, v: .05, pan: -.5, send: .3, from: 22 }).save('quiete');
S(156, 24).bass('sbass', 'Dm F Gm Bb Dm F A A', 'x8x8x8x8', { v: .27 }).drums('x...x...x...x...', '....x.......x.oo', 'x.x.x.x.x.x.x.xx', { v: .5 }).seq('lead', 'd5 - - e5 - - a5 - | - - g5 - a5 - c6 - | bb5 - - a5 - - g5 - | f5 - e5 - d5 - - - | d5 - - e5 - - a5 - | - - c6 - d6 - c6 - | a5 - - - g5 - e5 - | c#5 - - - - - a4 -', { v: .2, to: 16 }).seq('lead', BRACE, { v: .2, from: 16 }).chords('organ', 'Dm F Gm Bb Dm F A A', { v: .08, oct: 4, pat: 'x.xx.xx.' }).seq('pulse', 'a5 d5 f5 d5 a5 d5 g5 d5', { v: .07, pan: -.4, from: 8 }).save('brace');
S(70, 16).chords('pad', 'Dm Bb F C Gm Dm A7 Dm', { v: .14 }).chords('organ', 'Dm Bb F C Gm Dm A7 Dm', { v: .06, oct: 2 }).seq('ep', 'd4 . e4 . a4 . . . | . . g4 . f4 . d4 . | c4 . f4 . a4 . . . | . . g4 . e4 . c4 .', { v: .24, send: .4 }).drums('x.......x.......', '........o.......', '................', { v: .4, from: 4 }).seq('bell', 'a5 - - - . . . . . . . . e5 - - -', { v: .1, send: .7, from: 8 }).bass('bass', 'Dm Bb F C Gm Dm A7 Dm', 'x...x...', { v: .24, from: 4 }).seq('pluck', [CUCE('a5', 'g5', 'f5'), CUCE('f5', 'e5', 'd5'), CUCE('c6', 'bb5', 'a5'), CUCE('g5', 'f5', 'e5'), CUCE('d6', 'c6', 'bb5'), CUCE('a5', 'g5', 'f5'), CUCE('e5', 'd5', 'c#5'), CUCE('f5', 'e5', 'd5')].join(' | '), { step: .25, v: .06, pan: .45, send: .3, from: 8 }).save('norden', { echo: .45 });
S(132, 32).chords('choir', 'Dm Bb F C Gm Dm Bb A', { v: .1, oct: 4 }).bass('sbass', 'Dm Bb F C Gm Dm Bb A', 'x.xxx.x8', { v: .27 }).drums('x..x..x.x..x..x.', '....x.......x...', 'xxx.xxx.xxx.xxxx', { v: .48, from: 4 }).seq('lead', 'd5 - - - e5 - - - | a5 - - - - - f5 - | c6 - - - a5 - - - | g5 - - - e5 - c5 - | bb5 - - - g5 - d5 - | a5 - - - f5 - d5 - | d6 - - - c6 - bb5 - | a5 - - - c#6 - e6 -', { v: .18, from: 8, to: 24 }).seq('box', ANDREA_M, { v: .24, send: .5, from: 24 }).seq('box', 'd6 e6 a6 e6 d6 a5 e5 a5', { v: .12, send: .5 }).seq('pulse', 'f5 a5 d6 a5 f5 a5 e6 a5 | d5 f5 bb5 f5 d5 f5 d6 f5 | c5 f5 a5 f5 c5 f5 c6 f5 | c5 e5 g5 e5 c5 e5 c6 e5', { v: .08, pan: .3, from: 16 }).save('sonno');
S(62, 16).chords('pad', 'D G D A Bm7 G Asus D', { v: .12 }).chords('ep', 'D G D A Bm7 G Asus D', { v: .13, pat: '01232121' }).seq('box', 'd5 - e5 - a5 - - - | b5 - a5 - f#5 - d5 - | d5 - e5 - f#5 - a5 - | e5 - - - - - - - | d5 - f#5 - b5 - a5 - | g5 - f#5 - e5 - d5 - | d5 - e5 - a5 - - - | d5 - - - - - - -', { v: .26, send: .5 }).seq('choir', 'f#4 - - - - - - - | g4 - - - - - - - | f#4 - - - - - - - | e4 - - - - - - -', { v: .08, from: 8 }).save('finale', { echo: .45 });

// ---------------------------------------------------------------- EFFETTI
function sfx(name, dur, fn, v = .7) { const n = Math.round(dur * SR), a = new Float32Array(n); for (let i = 0; i < n; i++) a[i] = Math.tanh(fn(i / SR, i / n)) * v * Math.min(1, (n - i) / 200); wav(OUT + `sfx/${name}.wav`, [a]); }
const nz = () => rnd() * 2 - 1;
sfx('blip', .05, (t, p) => sq(440 * t, .25) * (1 - p) * .5, .4);
sfx('muovi', .05, (t, p) => sq(520 * t) * (1 - p) * .4, .4);
sfx('ok', .12, (t, p) => tri((t < .05 ? 620 : 930) * t) * (1 - p), .6);
sfx('annulla', .12, (t, p) => tri((t < .05 ? 500 : 360) * t) * (1 - p), .5);
sfx('colpo', .28, (t, p) => (nz() * Math.exp(-t * 16) + Math.sin(TAU * (120 * t - 120 * t * t)) * Math.exp(-t * 10)) * 1.2);
sfx('danno', .3, (t, p) => sq((240 - 420 * t) * t, .5) * (1 - p) * .6 + nz() * Math.exp(-t * 22) * .6, .7);
sfx('nemico', .35, (t, p) => (saw((300 - 600 * t) * t) * .6 + nz() * .4) * (1 - p), .6);
sfx('palpebra', .22, (t, p) => nz() * Math.sin(Math.PI * p) * .25 + Math.sin(TAU * (260 - 500 * t) * t) * (1 - p) * .7, .6);
sfx('apri', .22, (t, p) => Math.sin(TAU * (160 + 600 * t) * t) * (1 - p) * .7, .5);
sfx('cura', .6, (t, p) => [0, .1, .2].reduce((s, d, i) => t > d ? s + Math.sin(TAU * [587, 659, 880][i] * t) * Math.exp(-(t - d) * 6) * .5 : s, 0), .7);
sfx('salva', 1.1, (t, p) => [0, .14, .28, .5].reduce((s, d, i) => t > d ? s + I.bell.f([587, 659, 880, 1174][i], t - d, 1) * .6 : s, 0), .7);
sfx('oggetto', .5, (t, p) => [0, .09, .18].reduce((s, d, i) => t > d ? s + sq([587, 880, 1174][i] * t, .25) * Math.exp(-(t - d) * 9) * .3 : s, 0), .7);
sfx('sveglio', 1.5, (t, p) => [0, .12, .24, .4, .6].reduce((s, d, i) => t > d ? s + I.glass.f([440, 587, 659, 880, 1318][i], t - d, 1) * .5 : s, 0), .7);
sfx('stacca', .9, (t, p) => (saw((440 - 430 * p) * t) * .5 + nz() * .3 * (1 - p)) * (1 - p), .7);
sfx('crepa', 1.4, (t, p) => nz() * (Math.exp(-((t * 7) % 1) * 9)) * (1 - p) + Math.sin(TAU * 46 * t) * (1 - p) * .9, .8);
sfx('porta', .25, (t, p) => nz() * Math.exp(-t * 30) * .5 + Math.sin(TAU * 90 * t) * Math.exp(-t * 18), .6);
sfx('glitch', .4, (t, p) => sq((80 + 900 * ((Math.floor(t * 40) * 7919) % 17) / 17) * t) * .4 + nz() * .2, .5);
sfx('avviso', .3, (t, p) => sq((t % .15 < .075 ? 880 : 660) * t, .25) * .4 * (1 - p * .5), .5);
sfx('laser', .3, (t, p) => saw((900 - 1600 * t) * t) * (1 - p) * .5, .5);
sfx('botto', .4, (t, p) => nz() * Math.exp(-t * 9) + Math.sin(TAU * 60 * t) * Math.exp(-t * 8), .6);
sfx('leva', .18, (t, p) => nz() * Math.exp(-t * 50) + sq(180 * t) * Math.exp(-t * 26) * .5, .6);
sfx('battito', .25, (t, p) => Math.sin(TAU * (70 - 60 * t) * t) * Math.exp(-t * 12) * 1.3, .9);
sfx('cado', .7, (t, p) => Math.sin(TAU * (500 - 420 * p) * t) * (1 - p), .6);
sfx('morte', 1.8, (t, p) => (Math.sin(TAU * (220 - 180 * p) * t) + tri((110 - 80 * p) * t) * .6) * (1 - p), .7);
sfx('nota', .7, (t, p) => I.box.f(587, t, 1), .7);

// ---------------------------------------------------------------- AMBIENTI (cicli di 12 s)
fs.mkdirSync(OUT + 'amb', { recursive: true });
function amb(name, fn, v = .8, dur = 31) {
  const n = dur * SR, x = Math.round(SR * 1.5), L = new Float32Array(n + x), R = new Float32Array(n + x); fn(L, R, n + x);
  for (let i = 0; i < x; i++) { const t = i / x; L[i] = L[i] * t + L[n + i] * (1 - t); R[i] = R[i] * t + R[n + i] * (1 - t); } // ciclo senza scatti
  let pk = 1e-6; for (let i = 0; i < n; i++) pk = Math.max(pk, Math.abs(L[i]), Math.abs(R[i]));
  wav(OUT + `amb/${name}.wav`, [L.slice(0, n), R.slice(0, n)].map(a => a.map(s => s / pk * v)));
}
const lpn = (a, n, k, g = 1, m = null) => { let y = 0, z = 0; for (let i = 0; i < n; i++) { y += ((rnd() * 2 - 1) - y) * k; z += (y - z) * k; a[i] += z * g * (m ? m(i / SR) : 1); } };
const blip = (a, t, d, f0, f1, g) => { const s = Math.floor(t * SR), n = Math.floor(d * SR); for (let i = 0; i < n && s + i < a.length; i++) { const u = i / n; a[s + i] += Math.sin(TAU * (f0 * i / SR + (f1 - f0) * u * i / SR / 2)) * Math.sin(Math.PI * u) * g; } };
// (12/12) Ambienti di 31 secondi invece di 12 (in 12 s l'orecchio sentiva il giro ricominciare: gli stessi uccelli negli stessi punti),
// con il loro seme, lo stesso numero di suoni al secondo, onde e vento che non vanno a tempo fisso.
seed = 417;
amb('pioggia', (L, R, n) => { for (const a of [L, R]) { lpn(a, n, .45, .5); lpn(a, n, .06, 1.2); for (let i = 0; i < Math.round(260 * n / SR / 12); i++) blip(a, rnd() * n / SR, .03, 900 + rnd() * 1800, 600, .06 * rnd()); } }, .5);
amb('mare', (L, R, n) => { [L, R].forEach((a, k) => { lpn(a, n, .12, 1, t => .25 + .75 * Math.max(0, Math.sin(TAU * t / 6.2 + 1.7 * Math.sin(TAU * t / 31) + k * .5)) ** 2); lpn(a, n, .4, .25, t => Math.max(0, Math.sin(TAU * t / 6.2 + 1.7 * Math.sin(TAU * t / 31) - .6 + k * .5)) ** 4); }); }, .6);
amb('vento', (L, R, n) => { [L, R].forEach((a, k) => lpn(a, n, .035, 2, t => .5 + .22 * Math.sin(TAU * t / 4.3 + k) + .16 * Math.sin(TAU * t / 11.7) + .12 * Math.sin(TAU * t / 31 + k))); }, .5);
amb('folla', (L, R, n) => { for (const a of [L, R]) { lpn(a, n, .08, .5, t => .8 + .2 * Math.sin(t * 9)); for (let i = 0; i < Math.round(190 * n / SR / 12); i++) { const t = rnd() * n / SR, f = 130 + rnd() * 240; blip(a, t, .1 + rnd() * .12, f, f * (.8 + rnd() * .4), .05); blip(a, t, .1, f * 3, f * 2.6, .018); } } }, .4);
amb('ufficio', (L, R, n) => { for (let i = 0; i < n; i++) { const t = i / SR, h = (Math.sin(TAU * 100 * t) * .5 + Math.sin(TAU * 200 * t) * .25 + Math.sin(TAU * 466 * t) * .06) * .3; L[i] += h; R[i] += h; } lpn(L, n, .05, .5); lpn(R, n, .05, .5); for (let i = 0; i < Math.round(46 * n / SR / 12); i++) { const t = rnd() * n / SR; for (let k = 0; k < 3; k++) blip(rnd() < .5 ? L : R, t + k * .09, .02, 2200, 1400, .07); } }, .3);
amb('uccelli', (L, R, n) => { lpn(L, n, .03, .5); lpn(R, n, .03, .5); for (let i = 0; i < Math.round(26 * n / SR / 12); i++) { const a = rnd() < .5 ? L : R, t = rnd() * n / SR, f = 2200 + rnd() * 1800, k = 2 + Math.floor(rnd() * 4); for (let j = 0; j < k; j++) blip(a, t + j * .13, .09, f, f * (1.1 + rnd() * .3), .16); } }, .3);
amb('cripta', (L, R, n) => { for (let i = 0; i < n; i++) { const t = i / SR; L[i] += Math.sin(TAU * 55 * t) * .25 * (1 + .4 * Math.sin(TAU * t / 6)); R[i] += Math.sin(TAU * 55.5 * t) * .25 * (1 + .4 * Math.sin(TAU * t / 4)); } lpn(L, n, .02, 1.5); lpn(R, n, .02, 1.5); for (let i = 0; i < Math.round(9 * n / SR / 12); i++) blip(rnd() < .5 ? L : R, rnd() * n / SR, .06, 1200 + rnd() * 600, 700, .14); }, .4);
amb('grotta', (L, R, n) => { lpn(L, n, .02, 1); lpn(R, n, .02, 1); for (let i = 0; i < Math.round(16 * n / SR / 12); i++) { const t = rnd() * n / SR, f = 900 + rnd() * 900; blip(L, t, .07, f, f * 1.8, .3); blip(R, t + .18, .07, f, f * 1.7, .16); } }, .4);
amb('macchine', (L, R, n) => { for (let i = 0; i < n; i++) { const t = i / SR, b = Math.exp(-((t * 1.0) % 1) * 7); const h = Math.sin(TAU * 60 * t) * .25 + (rnd() * 2 - 1) * .12 * b + Math.sin(TAU * 41 * t) * b * .5; L[i] += h; R[i] += h; } lpn(L, n, .04, .7); lpn(R, n, .04, .7); }, .4);
seed = 2321106199;   // il valore che il generatore aveva qui prima del 12/12: così tutti gli effetti dopo restano identici
console.log('ambienti ok');
// ---------------------------------------------------------------- DISCESA E RISALITA (stereo, con coda)
function sfxL(name, dur, build, v = .8) {
  const s = new Song(60, Math.ceil(dur / 4), 4); build(s); const n = Math.round(dur * SR), D1 = Math.round(.37 * SR), D2 = Math.round(.53 * SR);
  const L = s.L.slice(0, n), R = s.R.slice(0, n);
  for (let i = 0; i < n; i++) { if (i >= D1) L[i] += R[i - D1] * .42; if (i >= D2) R[i] += L[i - D2] * .42; }
  let pk = 1e-6; for (let i = 0; i < n; i++) pk = Math.max(pk, Math.abs(L[i]), Math.abs(R[i]));
  for (let i = 0; i < n; i++) { const f = Math.min(1, i / (SR * .4), (n - i) / (SR * 1.2)); L[i] *= v * f / pk; R[i] *= v * f / pk; }
  wav(OUT + `sfx/${name}.wav`, [L, R]);
}
sfxL('discesa', 13.5, s => {
  for (const [t, ch] of [[0, ['d2', 'a2', 'e3']], [3.2, ['a#1', 'f3', 'a3']], [6.4, ['g2', 'd3', 'a#3']], [9.6, ['d2', 'a2', 'e3', 'a3']]]) ch.forEach((m, k) => { s.note('choir', midi(m), t, 3.6, .16, (k - 1) * .4, .3); s.note('pad', midi(m) + 12, t, 3.6, .07, (1 - k) * .4, .3); });
  // re, mi, la che si perdono in alto
  ['d5', 'e5', 'a5', 'd6', 'e6', 'a5', 'f5', 'e5', 'd5', 'a4', 'e5', 'a5', 'd6', 'e6', 'a6'].forEach((m, k) => s.note('glass', midi(m), 1 + k * .72 + (k % 3) * .11, .6, .13 - k * .003, Math.sin(k * 2.1) * .8, .5));
  for (let k = 0; k < 40; k++) s.note('box', midi(['d6', 'e6', 'a6', 'f6', 'c7'][k % 5]), 2 + rnd() * 9.5, .2, .03 + rnd() * .03, rnd() * 2 - 1, .5);
  let a = 0, b = 0; for (let i = 0; i < 13.5 * SR; i++) { const t = i / SR, g = .035 * Math.sin(Math.PI * Math.min(1, t / 13.5)) * (1 + .5 * Math.sin(TAU * t / 3)); a += ((rnd() * 2 - 1) - a) * .05; b += ((rnd() * 2 - 1) - b) * .05; s.L[i] += a * g * 8; s.R[i] += b * g * 8; s.L[i] += Math.sin(TAU * (70 - 2.2 * t) * t) * .05 * Math.min(1, t / 3); s.R[i] += Math.sin(TAU * (70.4 - 2.2 * t) * t) * .05 * Math.min(1, t / 3); }
}, .75);
sfxL('risalita', 5.6, s => {
  ['a3', 'd4', 'e4', 'a4', 'd5', 'e5', 'a5', 'd6'].forEach((m, k) => s.note('glass', midi(m), .2 + k * .42, .5, .13, Math.sin(k) * .6, .5));
  ['d3', 'a3', 'e4'].forEach((m, k) => s.note('choir', midi(m), 0, 4.2, .16, (k - 1) * .4, .3));
  let a = 0; for (let i = 0; i < 5.6 * SR; i++) { const t = i / SR; a += ((rnd() * 2 - 1) - a) * (.02 + t * .06); s.L[i] += a * .25 * (t / 5.6); s.R[i] += a * .25 * (t / 5.6); }
}, .7);
console.log('discesa ok');

// ---------------------------------------------------------------- LA CANZONE DI ANDREA, A STRATI
// Stessa durata e stesso tempo per tutti: il gioco li fa suonare insieme (src/snd.gd, AudioStreamSynchronized).
// La base suona sempre; ogni strato si aggiunge se quella persona è stata liberata. Intera solo con tutti e cinque.
// In fondo al file apposta: niente rumore qui, così gli effetti sopra restano identici.
{
  const ACC = 'D Bm7 G A D F#m7 G Asus', A = () => S(60, 16, 3);
  const MEL = 'd5 - e5 - a5 - | - - - . . . | f#5 - e5 - d5 - | - - - . . . | a4 - d5 - f#5 - | e5 - - c#5 - - | b4 - d5 - g5 - | e5 - - - - -';
  const g = A().chords('ep', ACC, { v: .13, beats: 3, pat: '012' }).chords('pad', ACC, { v: .05, beats: 3, oct: 3 }).chords('choir', ACC, { v: .045, beats: 3, oct: 4, from: 8 }).save('andrea', { echo: .5 });
  const o = { echo: .5, fix: g };
  A().seq('organ', MEL, { v: .17, send: .4 }).save('andrea_olmo', o);                                               // Olmo: un organetto da cucina, la melodia
  A().seq('tri', 'a5 . a5 - - . | . . . . . . | a5 . a5 - - . | . . . . . .', { v: .06, pan: -.45, send: .6 }).seq('tri', 'd6 . d6 - - . | . . . . . .', { v: .04, pan: -.45, send: .6, from: 8, tr: 0 }).save('andrea_bruna', o);   // Bruna: corto, lungo, corto
  A().seq('glass', '. . d7 a6 . . | . . . . e7 . | . d7 . . . . | . . a6 d7 . .', { step: .5, v: .045, pan: .55, send: .5 }).seq('pluck', '. a6 . . . . | . . . a6 . . ', { v: .03, pan: .3, send: .3 }).save('andrea_zeno', o);   // Zeno: monetine
  A().bass('bass', ACC, 'x..', { v: .22, beats: 3, oct: 2 }).bass('bass', ACC, '..5', { v: .08, beats: 3, oct: 2, from: 4 }).save('andrea_greg', o);   // Gregorio: un basso cupo e gentile
  A().seq('bell', 'd6 . . . . . | . . . . . . | . . . a5 . . | . . . . . . | f#5 . . . . . | . . . . . . | e5 . . . . . | . . . . . .', { v: .07, send: .7 }).save('andrea_tullia', o);   // Tullia: un campanello
}
// il colpo lucido battuto con le palpebre: un tintinnio che sale (anche qui niente rumore, per non spostare gli altri)
sfx('carica', .5, (t, u) => (Math.sin(TAU * (1180 + 520 * u) * t) * Math.exp(-t * 7) + .6 * Math.sin(TAU * 1770 * t) * Math.exp(-t * 9) + .3 * Math.sin(TAU * 2650 * t) * Math.exp(-t * 14)) * Math.min(1, t * 400) * .8, .55);

// ---------------------------------------------------------------- IL PROLOGO: LO SPOT E LA STANZA SETTE
// Anche qui niente rumore del generatore comune: chi ne ha bisogno usa un generatore suo (q), così gli effetti sopra non cambiano.
// Lo spot delle Andrelline: 28 secondi a 120 battiti (14 battute) più una battuta per la coda; il gioco lo suona una volta sola.
// Marchio, notte in bianco, sogno, famiglia, scatola, «Ve lo diamo noi» sulle note re, mi, la.
{
  const s = S(120, 15);
  s.seq('bell', 'd5 . e5 . a5 - - - | d6 - - - . . . .', { v: .2, send: .5, to: 2 }).chords('pad', 'D D', { v: .07, oct: 3, to: 2 });
  s.chords('ep', 'Bm G Em', { v: .11, from: 2, to: 5, pat: 'x...x...' }).seq('tri', 'f#5 - - - e5 - - - | d5 - - - b4 - - - | e5 - - - - - - -', { v: .1, from: 2, to: 5, send: .4 });
  s.chords('pluck', 'D A Bm G G D A D', { v: .12, oct: 4, from: 5, to: 13, pat: '01210121' }).bass('bass', 'D A Bm G G D A D', 'x.5.x.5.', { v: .24, from: 5, to: 13 });
  s.drums('x...x...', '........', '........', { v: .38, from: 5, to: 14 });
  s.seq('box', 'd5 - e5 - a5 - - - | f#5 - e5 - d5 - - - | e5 - f#5 - a5 - b5 - | b5 - a5 - f#5 - d5 - | e5 - - - a4 - - - | c#6 - b5 - a5 - e5 - | f#5 - - - d5 - - -', { v: .24, send: .35, from: 5, to: 12 });
  s.seq('glass', 'a5 c#6 e6 a6 . . . . | d6 f#6 a6 d7 . . . .', { step: .25, v: .07, pan: .4, send: .6, from: 10, to: 12 });
  s.chords('organ', 'G A D D', { v: .07, oct: 4, from: 12, to: 14 }).seq('lead', 'a5 - a5 - b5 - c#6 - | d6 - - - - - - -', { v: .17, from: 12, to: 14 }).seq('bell', '. . . . . . . . | d5 . e5 . a5 - - -', { v: .14, from: 12, to: 14, send: .6 });
  s.save('spot', { echo: .3 });
}
// la stanza sette di notte: il ronzio del neon, un monitor lontano, la macchina da cucire a raffiche
{
  let q = 417; const r = () => { q = (q * 1103515245 + 12345) >>> 0; return q / 4294967296; };
  const n = 12 * SR, x = Math.round(SR * 1.5), L = new Float32Array(n + x), R = new Float32Array(n + x);
  for (let i = 0; i < n + x; i++) { const t = i / SR, h = (Math.sin(TAU * 100 * t) * .4 + Math.sin(TAU * 200 * t) * .18) * .12; L[i] += h; R[i] += h * .9; }
  let a = 0; for (let i = 0; i < n + x; i++) { a += ((r() * 2 - 1) - a) * .03; L[i] += a * .5; R[i] += a * .45; }
  for (const t0 of [2.2, 6.2, 10.2]) { const s0 = Math.round(t0 * SR); for (let i = 0; i < .08 * SR; i++) { const v = Math.sin(TAU * 880 * i / SR) * .05 * Math.sin(Math.PI * i / (.08 * SR)); R[s0 + i] += v; L[s0 + i] += v * .4; } }
  for (const [t0, d] of [[0.6, 1.9], [4.4, .8], [7.6, 2.6]]) for (let k = 0; k < d * 13; k++) {
    const s0 = Math.round((t0 + k / 13) * SR);
    for (let i = 0; i < .045 * SR; i++) { const u = i / SR, v = (Math.sin(TAU * 1500 * u) * .25 + (r() * 2 - 1) * .5) * Math.exp(-u * 120) + Math.sin(TAU * 140 * u) * Math.exp(-u * 60) * .35; L[s0 + i] += v * .5; R[s0 + i] += v * .7; }
  }
  for (let i = 0; i < x; i++) { const t = i / x; L[i] = L[i] * t + L[n + i] * (1 - t); R[i] = R[i] * t + R[n + i] * (1 - t); }
  let pk = 1e-6; for (let i = 0; i < n; i++) pk = Math.max(pk, Math.abs(L[i]), Math.abs(R[i]));
  wav(OUT + 'amb/clinica.wav', [L.slice(0, n), R.slice(0, n)].map(c => c.map(v => v / pk * .45)));
  console.log('prologo ok');
}
// ---------------------------------------------------------------- IL TEASER (tools/teaser.gd): 16,5 secondi montati sugli stacchi
// 120 battiti, una battuta = 2 s. Carillon re-mi-la al buio, salita, colpo sullo scontro (8 s), quattro lampi (10-11 s),
// solo coro sul mare del nucleo, campana e coro sul titolo (12,5 s). Una battuta in più per la coda. Niente rumore.
{
  const s = S(120, 9);
  s.note('bell', midi('d4'), 1.0, 1.4, .26, 0, .6);
  s.chords('pad', 'Dm Dm Bb Bb', { v: .1, oct: 3, from: .5, to: 4 });
  s.seq('box', 'd5 - e5 - a5 - - - | f5 - e5 - d5 - - - | d5 - e5 - a5 - c6 - | bb5 - a5 - e5 - - -', { v: .22, send: .5, from: .75, to: 3.75 });
  s.seq('glass', 'a5 d6 e6 a6', { step: .25, v: .07, from: 3.75, to: 4, send: .6 });
  s.bass('sbass', 'Dm Bb', 'x.xx.x8.', { v: .26, from: 4, to: 5.5 });
  s.drums('x..x..x.', '........', '........', { v: .55, from: 4, to: 5.5 });
  s.seq('lead', 'd5 - e5 - a5 - g5 e5 | f5 e5 d5 - a5 - - -', { v: .15, from: 4, to: 5 });
  s.seq('pulse', 'd6 a5 e6 a5', { step: .5, v: .11, from: 5, to: 5.5 });
  s.chords('choir', 'Dm', { v: .08, oct: 4, from: 5.5, to: 5.6 });
  s.chords('choir', 'D', { v: .1, oct: 4, from: 6.25, to: 6.3 }).chords('pad', 'D', { v: .1, oct: 3, from: 6.25, to: 7.5 });
  for (const [m, v, p] of [['d5', .3, 0], ['a5', .2, .3], ['d6', .12, -.3]]) s.note('bell', midi(m), 12.5, 2, v, p, .7);
  s.note('bell', midi('e5'), 14.0, 1.5, .18, .2, .7);
  s.save('teaser', { echo: .4 });
}
// ---------------------------------------------------------------- I PASSI (30/11): uno per zona più il vetro dei ponti a occhi chiusi
// Il rumore usa un generatore suo (q), non quello comune: così tutti gli effetti sopra restano identici.
{
  let q = 90417; const r = () => { q = (q * 1103515245 + 12345) >>> 0; return q / 4294967296 * 2 - 1; };
  const filtro = k => { let y = 0; return () => (y += (r() - y) * k); };
  { const f = filtro(.35); sfx('passo_duro', .09, (t) => (f() * 1.4 * Math.exp(-t * 70) + Math.sin(TAU * 95 * t) * Math.exp(-t * 45) * .9), .55); }
  { const f = filtro(.25); sfx('passo_legno', .13, (t) => ((Math.sin(TAU * 170 * t) + .5 * Math.sin(TAU * 310 * t)) * Math.exp(-t * 38) + f() * .5 * Math.exp(-t * 90)), .6); }
  { const f = filtro(.12); sfx('passo_erba', .14, (t) => f() * 2.6 * Math.min(1, t * 90) * Math.exp(-t * 26), .5); }
  { const f = filtro(.5); sfx('passo_sabbia', .15, (t) => f() * (r() > .55 ? 1.6 : .5) * Math.min(1, t * 120) * Math.exp(-t * 22), .45); }
  sfx('passo_vetro', .2, (t) => (Math.sin(TAU * 1900 * t) * .6 + Math.sin(TAU * 2870 * t) * .35 + Math.sin(TAU * 4100 * t) * .15) * Math.min(1, t * 900) * Math.exp(-t * 28), .4);
  console.log('passi ok');
}
// ---------------------------------------------------------------- (12/12) IL TETTO: IL TEMA DI BRACE
// Sul tetto la si incontra a ogni capitolo. Lento, sotto la pioggia (la pioggia è dell'ambiente, qui niente rumore).
// Prima mezzo tema sul vetro, poi intero sul triangolo; lo stesso torna nello scontro con lei e nella Torre.
{
  const ACC = 'Dm F Gm Bb Dm F A A';
  S(72, 16).chords('pad', ACC, { v: .11, oct: 3 }).chords('ep', ACC, { v: .07, pat: 'x.......x...x...', send: .4 }).bass('bass', ACC, 'x.......', { v: .2 })
    .seq('glass', 'a5 - a5 g5 e5 - - - | d5 - c5 d5 e5 - - -', { v: .07, send: .6, from: 2, to: 4 })
    .seq('tri', BRACE, { v: .17, send: .45, from: 8 })
    .seq('box', '. . . . . . . . | . . . . . . . . | . . . . . . . . | . . . . . . . . | . . . . . . . . | . . . . . . . . | a5 . . . . . . . | . . . . . . . .', { v: .06, tr: 12, send: .7, from: 8 })
    .save('tetto', { echo: .45 });
}
