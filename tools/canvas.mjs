// Mini libreria di pixel art: disegna forme su un buffer RGBA e salva PNG.
import zlib from 'node:zlib';
import fs from 'node:fs';

const cache = new Map();
export function col(c) {
  if (Array.isArray(c)) return c;
  if (!cache.has(c)) {
    let h = c.slice(1);
    if (h.length === 3) h = [...h].map(x => x + x).join('');
    cache.set(c, [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16)).concat(h.length > 6 ? parseInt(h.slice(6, 8), 16) : 255));
  }
  return cache.get(c);
}
export const mul = (c, k) => { const a = col(c); return [0, 1, 2].map(i => Math.max(0, Math.min(255, Math.round(a[i] * k)))).concat(a[3]); };
export const mix = (a, b, t) => { a = col(a); b = col(b); return [0, 1, 2, 3].map(i => Math.round(a[i] + (b[i] - a[i]) * t)); };
export function rng(seed) { let s = seed >>> 0 || 1; return () => { s = (s + 0x6D2B79F5) >>> 0; let t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + .5) / 16);
export const bayer = (x, y) => BAYER[(y & 3) * 4 + (x & 3)];

export class C {
  constructor(w, h, fill) { this.w = w; this.h = h; this.d = new Uint8Array(w * h * 4); if (fill) this.rect(0, 0, w, h, fill); }
  set(x, y, c) {
    x = Math.floor(x); y = Math.floor(y);
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return this;
    const i = (y * this.w + x) * 4, a = col(c);
    if (a[3] === 255) this.d.set(a, i);
    else if (a[3] > 0) {
      const t = a[3] / 255;
      for (let k = 0; k < 3; k++) this.d[i + k] = this.d[i + k] * (1 - t) + a[k] * t;
      this.d[i + 3] = Math.max(this.d[i + 3], a[3]);
    } else this.d.set([0, 0, 0, 0], i);
    return this;
  }
  get(x, y) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return [0, 0, 0, 0]; const i = (y * this.w + x) * 4; return [...this.d.slice(i, i + 4)]; }
  rect(x, y, w, h, c) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.set(x + i, y + j, c); return this; }
  frame(x, y, w, h, c) { this.rect(x, y, w, 1, c).rect(x, y + h - 1, w, 1, c).rect(x, y, 1, h, c).rect(x + w - 1, y, 1, h, c); return this; }
  ell(cx, cy, rx, ry, c) {
    for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++)
      if (((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1) this.set(x, y, c);
    return this;
  }
  ring(cx, cy, rx, ry, t, c) {
    for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
      const o = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2, n = ((x + .5 - cx) / (rx - t)) ** 2 + ((y + .5 - cy) / (ry - t)) ** 2;
      if (o <= 1 && n > 1) this.set(x, y, c);
    }
    return this;
  }
  poly(p, c) {
    const ys = p.map(q => q[1]);
    for (let y = Math.floor(Math.min(...ys)); y <= Math.max(...ys); y++) {
      const xs = [];
      for (let i = 0; i < p.length; i++) {
        const a = p[i], b = p[(i + 1) % p.length], yy = y + .5;
        if ((a[1] <= yy && b[1] > yy) || (b[1] <= yy && a[1] > yy)) xs.push(a[0] + (yy - a[1]) / (b[1] - a[1]) * (b[0] - a[0]));
      }
      xs.sort((a, b) => a - b);
      for (let i = 0; i + 1 < xs.length; i += 2) for (let x = Math.round(xs[i]); x < Math.round(xs[i + 1]); x++) this.set(x, y, c);
    }
    return this;
  }
  line(x0, y0, x1, y1, c, t = 1) {
    const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
    for (let i = 0; i <= n; i++) {
      const x = x0 + (x1 - x0) * i / n, y = y0 + (y1 - y0) * i / n;
      if (t <= 1) this.set(x, y, c); else this.ell(x, y, t / 2, t / 2, c);
    }
    return this;
  }
  arc(cx, cy, rx, ry, a0, a1, c, t = 1) {
    const n = Math.ceil(Math.abs(a1 - a0) * Math.max(rx, ry)) + 1; let px, py;
    for (let i = 0; i <= n; i++) { const a = a0 + (a1 - a0) * i / n, x = cx + Math.cos(a) * rx, y = cy + Math.sin(a) * ry; if (i) this.line(px, py, x, y, c, t); px = x; py = y; }
    return this;
  }
  outline(c, diag = false) {
    const s = this.d.slice(), op = (x, y) => x >= 0 && y >= 0 && x < this.w && y < this.h && s[(y * this.w + x) * 4 + 3] > 0;
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (!op(x, y))
      if (op(x - 1, y) || op(x + 1, y) || op(x, y - 1) || op(x, y + 1) || (diag && (op(x - 1, y - 1) || op(x + 1, y + 1) || op(x - 1, y + 1) || op(x + 1, y - 1)))) this.set(x, y, c);
    return this;
  }
  // Rifinitura uguale per tutti gli sprite (regola dello stile del gioco):
  // 1) se pad, un pixel di margine così il contorno non viene tagliato dal bordo dell'immagine;
  // 2) i pixel di bordo quasi neri prendono un filo di luce sui lati in alto e a sinistra (la luce del gioco viene da lì),
  //    così il contorno resta più scuro dell'oggetto anche sui vestiti neri;
  // 3) contorno di 1 pixel, colore unico, solo in orizzontale e verticale (angoli smussati).
  finish(ol, pad = false) {
    let c = this;
    if (pad) { c = new C(this.w + 2, this.h + 2); c.blit(this, 1, 1); }
    const s = c.d.slice(), op = (x, y) => x >= 0 && y >= 0 && x < c.w && y < c.h && s[(y * c.w + x) * 4 + 3] > 0;
    for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) {
      if (!op(x, y) || (op(x - 1, y) && op(x, y - 1))) continue;
      const i = (y * c.w + x) * 4, l = .3 * s[i] + .59 * s[i + 1] + .11 * s[i + 2];
      if (l < 44) for (let q = 0; q < 3; q++) c.d[i + q] = Math.round(s[i + q] * 1.25 + [106, 100, 136][q] * .28);
    }
    for (let i = 0; i < c.d.length; i += 4) if (c.d[i + 3]) c.d[i + 3] = 255;   // niente pixel semitrasparenti
    return c.outline(ol);
  }
  // Riduzione che tiene i colori netti: per ogni pixel il colore più presente nel blocco;
  // le linee scure (occhi, bocche) restano se coprono almeno un quarto del blocco.
  shrink(w, h) {
    const o = new C(w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const cnt = new Map(); let n = 0, a = 0, dk = 0, dkc = null;
      for (let yy = Math.floor(y * this.h / h); yy < (y + 1) * this.h / h; yy++) for (let xx = Math.floor(x * this.w / w); xx < (x + 1) * this.w / w; xx++) {
        const p = this.get(xx, yy); n++; if (!p[3]) continue; a++;
        const k = (p[0] << 16) | (p[1] << 8) | p[2]; cnt.set(k, (cnt.get(k) || 0) + 1);
        if (.3 * p[0] + .59 * p[1] + .11 * p[2] < 40) { dk++; dkc = k; }
      }
      if (a / n <= .45) continue;
      let best = 0, bk = 0; for (const [k, v] of cnt) if (v > best) { best = v; bk = k; }
      if (dk / a >= .25 && dkc !== null) bk = dkc;
      o.set(x, y, [bk >> 16 & 255, bk >> 8 & 255, bk & 255, 255]);
    }
    return o;
  }
  // Ombra retinata verso il basso a destra, luce in alto a sinistra.
  shade(k = .72, start = .5, amt = .5) {
    let x0 = this.w, x1 = 0, y0 = this.h, y1 = 0;
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (this.d[(y * this.w + x) * 4 + 3]) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const i = (y * this.w + x) * 4; if (!this.d[i + 3]) continue;
      const t = (x - x0) / (x1 - x0 + 1) * .4 + (y - y0) / (y1 - y0 + 1) * .6, th = start + bayer(x, y) * amt;
      const f = t > th ? k : (t < .16 + bayer(x, y) * .12 ? 1.14 : 1);
      if (f !== 1) for (let q = 0; q < 3; q++) this.d[i + q] = Math.min(255, this.d[i + q] * f);
    }
    return this;
  }
  noise(r, amt, list) { for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (this.d[(y * this.w + x) * 4 + 3] && r() < amt) this.set(x, y, list[Math.floor(r() * list.length)]); return this; }
  blit(s, dx, dy, flip = false) { for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) { const p = s.get(flip ? s.w - 1 - x : x, y); if (p[3]) this.set(dx + x, dy + y, p); } return this; }
  mirror() { const m = Math.floor(this.w / 2); for (let y = 0; y < this.h; y++) for (let x = 0; x < m; x++) { const p = this.get(x, y); this.d.set(p, (y * this.w + this.w - 1 - x) * 4); } return this; }
  scaled(w, h) { // riduzione ad area, alfa netta
    const o = new C(w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      let r = 0, g = 0, b = 0, a = 0, n = 0;
      for (let yy = Math.floor(y * this.h / h); yy < (y + 1) * this.h / h; yy++) for (let xx = Math.floor(x * this.w / w); xx < (x + 1) * this.w / w; xx++) { const p = this.get(xx, yy); n++; if (p[3]) { r += p[0]; g += p[1]; b += p[2]; a++; } }
      if (a / n > .45) o.set(x, y, [r / a, g / a, b / a, 255].map(Math.round));
    }
    return o;
  }
  save(path) {
    const raw = Buffer.alloc((this.w * 4 + 1) * this.h);
    for (let y = 0; y < this.h; y++) Buffer.from(this.d.buffer, y * this.w * 4, this.w * 4).copy(raw, y * (this.w * 4 + 1) + 1);
    const chunk = (t, d) => { const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length, 0); b.write(t, 4, 'latin1'); d.copy(b, 8); b.writeUInt32BE(zlib.crc32(b.subarray(4, 8 + d.length)), 8 + d.length); return b; };
    const ih = Buffer.alloc(13); ih.writeUInt32BE(this.w, 0); ih.writeUInt32BE(this.h, 4); ih[8] = 8; ih[9] = 6;
    fs.writeFileSync(path, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
  }
}
