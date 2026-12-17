// Boss grandi, a pezzi, per gli scontri (30/11). Ogni boss è un "rig": parti disegnate a grandezza piena
// nello spazio del rig, ritagliate da sole, con l'animazione scritta accanto (la legge src/rig.gd).
// Uscita: assets/boss/<id>_<parte>[_<n>].png e assets/boss/<id>.json
// Stile: stesso contorno di tutti (C.finish), luce da in alto a sinistra, volumi a 3-4 toni con retino.
import fs from 'node:fs';
import { C, col, mul, mix, bayer, rng } from './canvas.mjs';

const OL = '#12101c', O = '#0b0912', W = '#f7f4ee';

// ------------------------------------------------------------------ attrezzi
const on = (m, x, y) => x >= 0 && y >= 0 && x < m.w && y < m.h && m.d[(y * m.w + x) * 4 + 3] > 0;
// Volume: la forma (disegnata da draw su una maschera) presa con 4 toni [scuro, medio, chiaro, lucido].
// Ombra sul lato in basso a destra larga sw, luce in alto a sinistra larga lw; grad = da che altezza (0-1) scurisce.
function vol(c, draw, ramp, o = {}) {
  const m = new C(c.w, c.h); draw(m);
  const [dk, md, lt, hi] = ramp.map(col), sw = o.sw ?? 3, lw = o.lw ?? 2, dx = o.dx ?? 1, dy = o.dy ?? 1.3;
  let y0 = c.h, y1 = 0;
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (on(m, x, y)) { y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
  const steps = (x, y, sx, sy, n) => { for (let k = 1; k <= n; k++) if (!on(m, Math.round(x + sx * k), Math.round(y + sy * k))) return k; return n + 1; };
  for (let y = y0; y <= y1; y++) for (let x = 0; x < c.w; x++) {
    if (!on(m, x, y)) continue;
    const b = bayer(x, y), br = steps(x, y, dx, dy, sw + 1), tl = steps(x, y, -dx, -dy, lw + 1);
    let t = md;
    if (br < sw || (br === sw && b < .5)) t = dk;
    else if (tl === 1 && hi && !on(m, x - 1, y) && !on(m, x, y - 1)) t = hi;
    else if (tl < lw || (tl === lw && b < .55)) t = lt;
    if (o.grad !== undefined && t === md && (y - y0) / (y1 - y0 + 1) > o.grad + b * .18) t = dk;
    c.set(x, y, t);
  }
  return m;
}
const R4 = (dk, md, lt, hi) => [dk, md, lt, hi];
const SKIN = { rosa: R4('#b07a64', '#e0b49a', '#f0cfb8', '#fae4d4'), pallida: R4('#a08a90', '#d8c4bc', '#ecdcd2', '#faf0ea'), scura: R4('#7a4a34', '#a8705a', '#c08a6e', '#d8a88a'), vecchia: R4('#9a8070', '#c8b0a0', '#dcc9ba', '#efe2d6'), grigia: R4('#86706a', '#b8a090', '#cbb4a4', '#e0ccbe') };
const limb = (c, x0, y0, x1, y1, t, ramp, o) => vol(c, m => m.line(x0, y0, x1, y1, '#fff', t), ramp, { sw: 2, lw: 1, ...o });
const piega = (c, pts, dk, lt) => { for (let i = 1; i < pts.length; i++) { c.line(pts[i - 1][0], pts[i - 1][1], pts[i][0], pts[i][1], dk); if (lt) c.line(pts[i - 1][0] - 1, pts[i - 1][1], pts[i][0] - 1, pts[i][1], lt); } };
// occhio dettagliato: aperto (bianco, iride a due toni, pupilla, luce, palpebra) o chiuso (arco con ciglia)
function occhio(c, x, y, iris, o = {}) {
  const w = o.w ?? 4, h = o.h ?? 3, s = o.s ?? 1, dk = o.ciglio ?? '#2a1a1c';
  if (o.chiuso) { c.arc(x, y - 1, w, h * .8, .25, 2.9, dk, 1); if (o.ciglia) { c.set(x - w - 1, y, dk); c.set(x + w, y, dk); } return; }
  c.ell(x, y, w, h, '#f4eee8').rect(x - w, y + h - 1, w * 2, 1, '#cfc4c0');
  const ix = x + (o.gx ?? 0), r = o.ir ?? Math.min(h, 2.6);
  c.ell(ix, y + .3, r, r + .4, mul(iris, .7)).ell(ix, y + .3, r - .9, r - .5, iris).rect(ix - .5, y - .6, 1.4, 1.6, O).set(ix - r + 1, y - r + 1, '#ffffff');
  c.arc(x, y + .2, w + .3, h + .2, 3.25, 6.15, dk, 1);   // palpebra di sopra
  if (o.ciglia) { c.set(x + s * (w + 1), y - 1, dk); c.set(x + s * (w + 1), y - 2, dk); }
}
function bocca(c, x, y, w, open, o = {}) {
  const lab = o.lab ?? '#a04a4a', dent = o.dent ?? true;
  if (!open) { c.line(x - w, y, x + w, y, lab).set(x - w - 1, y - 1, lab).set(x + w + 1, y - 1, lab); if (o.sorriso) { c.set(x - w, y - 1, lab).set(x + w, y - 1, lab); } return; }
  c.ell(x, y + 1, w, 2.6, '#3a1016').rect(x - w + 1, y - 1, w * 2 - 1, 1, dent ? '#f0e8e0' : '#3a1016').ell(x, y + 2.4, w * .55, 1, '#c85a5a');
}
// ------------------------------------------------------------------ rig
class Rig {
  constructor(id, w, h) { this.id = id; this.w = w; this.h = h; this.parts = []; }
  // frames: una funzione o una lista; o: animazione (vedi src/rig.gd)
  part(n, frames, o = {}) {
    if (!Array.isArray(frames)) frames = [frames];
    const cs = frames.map((fn, i) => { const c = new C(this.w, this.h); fn(c, i); if (!o.crudo) return c.finish(OL, true); const p = new C(this.w + 2, this.h + 2); p.blit(c, 1, 1); return p; });   // finish allarga di 1: si sposta tutto di -1 (crudo: senza contorno, per i fili sottili)
    let x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1;
    for (const c of cs) for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (c.d[(y * c.w + x) * 4 + 3]) { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); }
    if (x1 < 0) return this;
    const files = cs.map((c, i) => { const o = new C(x1 - x0 + 1, y1 - y0 + 1); for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) o.set(x - x0, y - y0, c.get(x, y)); const f = `${this.id}_${n}${cs.length > 1 ? '_' + i : ''}`; o._f = f; return o; });
    const e = { n, f: files.map(o => o._f), x: x0 - 1, y: y0 - 1, ...o };
    if (o.px !== undefined) { e.px = o.px - e.x; e.py = o.py - e.y; }   // perno nello spazio della parte
    this.parts.push(e); this._files = (this._files || []).concat(files);
    return this;
  }
  save(OUT) {
    fs.mkdirSync(OUT + 'boss', { recursive: true });
    for (const o of this._files) o.save(OUT + `boss/${o._f}.png`);
    fs.writeFileSync(OUT + `boss/${this.id}.json`, JSON.stringify({ w: this.w, h: this.h, parts: this.parts }));
  }
}

// ================================================================== CLARA
function clara() {
  const R = new Rig('clara', 168, 126), cx = 84;
  const ABITO = R4('#6e1c26', '#b23438', '#d0504c', '#ee7a6c'), GREMBO = R4('#b4aab0', '#e6e0da', '#f6f2ec', '#ffffff'), CAPELLI = R4('#3e1a12', '#6e3424', '#93492f', '#b8653f'), PELLE = SKIN.rosa;
  // il braccio col mestolo, dietro al corpo
  R.part('braccio_d', c => {
    limb(c, cx + 22, 64, cx + 40, 76, 9, ABITO); limb(c, cx + 40, 76, cx + 50, 52, 7, PELLE);
    vol(c, m => m.ell(cx + 51, 49, 5, 5, '#fff'), PELLE, { sw: 2, lw: 1 });
    vol(c, m => m.line(cx + 50, 54, cx + 56, 8, '#fff', 3), R4('#6a6e7c', '#a8acb8', '#c8ccd6', '#eef0f4'), { sw: 1, lw: 1 });
    vol(c, m => m.ell(cx + 57, 7, 7, 5, '#fff'), R4('#6a6e7c', '#a8acb8', '#c8ccd6', '#eef0f4'), { sw: 2, lw: 2 });
    c.ell(cx + 57, 6, 5, 2, '#9a3020').rect(cx + 54, 5, 3, 1, '#c84a30');   // sugo nel mestolo
    c.rect(cx + 47, 46, 7, 2, mul(PELLE[0], 1)).rect(cx + 47, 49, 6, 1, PELLE[0]);   // dita
  }, { a: 'ruota', px: cx + 24, py: 66, deg: 4, sp: 1.3, ph: .5, fa: 'colpo' });
  // corpo: abito rosso, grembiule col ricamo, fiocco
  R.part('corpo', c => {
    vol(c, m => m.poly([[cx - 52, 126], [cx - 30, 70], [cx - 22, 58], [cx + 22, 58], [cx + 30, 70], [cx + 52, 126]], '#fff'), ABITO, { sw: 4, grad: .72 });
    piega(c, [[cx - 30, 92], [cx - 38, 126]], ABITO[0], ABITO[2]); piega(c, [[cx + 28, 94], [cx + 40, 126]], ABITO[0]); piega(c, [[cx - 22, 104], [cx - 24, 126]], ABITO[0]);
    vol(c, m => m.poly([[cx - 20, 60], [cx + 20, 60], [cx + 18, 84], [cx - 18, 84]], '#fff'), GREMBO, { sw: 2 });   // pettorina
    vol(c, m => m.poly([[cx - 26, 84], [cx + 26, 84], [cx + 38, 124], [cx - 38, 124]], '#fff'), GREMBO, { sw: 3, grad: .8 });
    for (let x = cx - 37; x < cx + 38; x += 5) c.ell(x + 2, 124, 2.4, 1.6, GREMBO[1]).set(x + 2, 125, GREMBO[0]);   // orlo a smerlo
    c.rect(cx - 26, 82, 52, 3, '#c8403f').rect(cx - 26, 82, 52, 1, '#e86a5c');   // cintura
    vol(c, m => m.poly([[cx - 6, 83], [cx - 14, 78], [cx - 15, 88], [cx - 6, 85]], '#fff').poly([[cx + 6, 83], [cx + 14, 78], [cx + 15, 88], [cx + 6, 85]], '#fff'), ABITO, { sw: 1, lw: 1 });
    c.rect(cx - 3, 81, 6, 5, ABITO[1]).rect(cx - 2, 82, 2, 1, ABITO[3]);
    for (const [x, y] of [[-12, 96], [8, 100], [-4, 110], [16, 114], [-20, 114], [2, 92]]) {   // cuoricini ricamati a punto croce
      const X = cx + x; c.set(X, y, '#d0504c').set(X + 2, y, '#d0504c').rect(X - 1, y + 1, 5, 1, '#d0504c').rect(X, y + 2, 3, 1, '#d0504c').set(X + 1, y + 3, '#d0504c');
    }
    vol(c, m => m.rect(cx + 8, 100, 14, 11, '#fff'), GREMBO, { sw: 1, lw: 1 }); c.rect(cx + 8, 100, 14, 1, GREMBO[0]).rect(cx + 10, 103, 10, 1, '#d8a0a0');   // tasca
    c.rect(cx - 16, 62, 32, 1, GREMBO[0]); for (let x = cx - 14; x < cx + 15; x += 4) c.set(x, 63, '#d0504c');
    c.rect(cx - 7, 56, 14, 4, PELLE[1]).rect(cx - 7, 56, 14, 1, PELLE[0]);   // scollo
  }, { a: 'respira', amp: 1, sp: 1.5 });
  // braccio col piatto dell'arrosto, davanti
  R.part('braccio_s', [0, 1].map(f => c => {
    limb(c, cx - 22, 64, cx - 40, 78, 9, ABITO); limb(c, cx - 40, 78, cx - 56, 70, 7, PELLE);
    vol(c, m => m.ell(cx - 64, 70, 22, 5, '#fff'), R4('#9aa0ac', '#e4e8ee', '#f8f8fa', '#ffffff'), { sw: 2, lw: 1 });   // piatto
    c.ring(cx - 64, 70, 18, 3.6, 1, '#c8ccd6');
    vol(c, m => m.ell(cx - 64, 63, 15, 8, '#fff'), R4('#5a2a14', '#8a4a22', '#b86a34', '#e09050'), { sw: 3, lw: 2 });   // arrosto
    for (let i = 0; i < 4; i++) c.line(cx - 72 + i * 5, 58, cx - 74 + i * 5, 68, '#5a2a14');
    c.ell(cx - 52, 67, 3, 2, '#3f8a3c').ell(cx - 76, 67, 3, 2, '#3f8a3c').set(cx - 76, 66, '#6ab858');   // rosmarino
    vol(c, m => m.ell(cx - 56, 71, 5, 4, '#fff'), PELLE, { sw: 2, lw: 1 });
    const s = f ? 2 : 0;   // fumo
    for (const [x, y] of [[-70, 48], [-62, 44], [-56, 50]]) { c.set(cx + x + s, y, '#f5f2ea').set(cx + x + s - 1, y - 2, '#f5f2ea').set(cx + x + s, y - 4, '#e0dcd4').set(cx + x + s + 1, y - 6, '#e0dcd4'); }
  }), { a: 'dondola', amp: 1, sp: 1.5, ph: 1.2, dy: 1, fa: 'ciclo', fps: 3 });
  // testa
  R.part('testa', c => {
    vol(c, m => m.rect(cx - 6, 46, 12, 12, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.ell(cx, 10, 11, 9, '#fff'), CAPELLI, { sw: 3 });   // chignon
    c.arc(cx, 10, 8, 6, 3.6, 5.6, CAPELLI[0]).arc(cx + 1, 11, 5, 4, .4, 2.6, CAPELLI[0]);
    vol(c, m => m.ell(cx, 32, 16, 19, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.poly([[cx - 18, 36], [cx - 17, 18], [cx - 8, 10], [cx + 8, 10], [cx + 17, 18], [cx + 18, 36], [cx + 14, 24], [cx + 4, 19], [cx - 6, 20], [cx - 14, 26]], '#fff'), CAPELLI, { sw: 2 });
    piega(c, [[cx - 6, 12], [cx - 13, 24]], CAPELLI[0]); piega(c, [[cx + 2, 12], [cx + 10, 22]], CAPELLI[0]); c.line(cx - 4, 13, cx + 6, 13, CAPELLI[3]);
    c.ell(cx - 9, 39, 3, 2, '#f0a898').ell(cx + 10, 39, 3, 2, '#f0a898');   // guance
    c.line(cx, 33, cx + 1, 38, PELLE[0]).set(cx - 1, 39, PELLE[0]).set(cx + 1, 39, PELLE[0]);   // naso
    c.line(cx - 12, 27, cx - 5, 26, CAPELLI[0]).line(cx + 5, 26, cx + 12, 27, CAPELLI[0]);   // sopracciglia
    c.set(cx - 17, 34, '#e8d070').set(cx + 17, 34, '#e8d070');   // orecchini
  }, { a: 'segue', p: 'corpo', amp: 1, sp: 1.5, ph: -.4 });
  R.part('occhi', [0, 1, 2].map(f => c => {
    const ch = f === 1, gl = f === 2;
    occhio(c, cx - 8, 31, gl ? '#ff6ad8' : '#3f8a55', { chiuso: ch, ciglia: true, s: -1, w: 4, h: 3 });
    occhio(c, cx + 8, 31, gl ? '#ff6ad8' : '#3f8a55', { chiuso: ch, ciglia: true, s: 1, w: 4, h: 3 });
  }), { a: 'segue', p: 'testa', fa: 'occhi', fase2: 2 });
  R.part('bocca', [0, 1].map(f => c => { bocca(c, cx, 44, 5, f === 1, { lab: '#b04048', sorriso: true }); if (!f) c.rect(cx - 4, 45, 8, 1, '#d87070'); }), { a: 'segue', p: 'testa', fa: 'bocca' });
  // la copia che si vede: pixel rosa che sfarfallano accanto alla testa
  R.part('copia', [0, 1, 2].map(f => c => { const r = rng(40 + f); for (let i = 0; i < 9; i++) { const x = cx + 14 + Math.floor(r() * 14), y = 18 + Math.floor(r() * 34); c.rect(x, y, 2 + Math.floor(r() * 3), 2, r() < .5 ? '#ff8af0' : '#ffd0f8'); } }), { a: 'segue', p: 'testa', fa: 'ciclo', fps: 6, vis: 'fase>=1' });
  return R;
}

// ================================================================== GUARDAMARE
function guardamare() {
  const R = new Rig('guardamare', 188, 120), cx = 94;
  const GUSCIO = R4('#7a2c1a', '#c05434', '#e07a50', '#f8a878'), SCURO = R4('#5a1e12', '#8a3a24', '#a8452a', '#c86a48'), BLU = R4('#16263e', '#2c4a73', '#456a98', '#6a90c0');
  R.part('zampe', c => {
    for (let i = 0; i < 4; i++) for (const s of [-1, 1]) {
      const x0 = cx + s * (30 + i * 7), y0 = 82 + i * 2, x1 = cx + s * (48 + i * 12), y1 = 96 + i * 3, x2 = cx + s * (54 + i * 13), y2 = 118;
      limb(c, x0, y0, x1, y1, 6, SCURO); limb(c, x1, y1, x2, y2, 4, SCURO); c.set(x2, y2 - 1, '#f0d0b0');
    }
  }, { a: 'fermo' });
  R.part('chela_s', [0, 1].map(f => c => {
    limb(c, cx - 40, 66, cx - 62, 54, 10, GUSCIO); limb(c, cx - 62, 54, cx - 72, 38, 9, GUSCIO);
    vol(c, m => m.ell(cx - 76, 30, 13, 12, '#fff'), GUSCIO, { sw: 3 });
    const a = f ? 0 : 7;   // la pinza: aperta / chiusa
    vol(c, m => m.poly([[cx - 86, 26], [cx - 92, 6 - a], [cx - 80, 2 - a], [cx - 74, 20]], '#fff'), GUSCIO, { sw: 2 });
    vol(c, m => m.poly([[cx - 70, 22], [cx - 66, 8 + a], [cx - 60, 12 + a], [cx - 66, 30]], '#fff'), GUSCIO, { sw: 2 });
    for (const [x, y] of [[-88, 10 - a], [-84, 6 - a], [-66, 14 + a]]) c.set(cx + x, y, '#ffe0c0');
    c.ell(cx - 80, 34, 2, 1.5, GUSCIO[0]).ell(cx - 72, 26, 1.5, 1, GUSCIO[3]);
  }), { a: 'ruota', px: cx - 40, py: 66, deg: 3, sp: 1.1, fa: 'colpo' });
  R.part('chela_d', [0, 1].map(f => c => {
    limb(c, cx + 40, 66, cx + 62, 54, 10, GUSCIO); limb(c, cx + 62, 54, cx + 72, 38, 9, GUSCIO);
    vol(c, m => m.ell(cx + 76, 30, 13, 12, '#fff'), GUSCIO, { sw: 3 });
    const a = f ? 0 : 7;
    vol(c, m => m.poly([[cx + 86, 26], [cx + 92, 6 - a], [cx + 80, 2 - a], [cx + 74, 20]], '#fff'), GUSCIO, { sw: 2 });
    vol(c, m => m.poly([[cx + 70, 22], [cx + 66, 8 + a], [cx + 60, 12 + a], [cx + 66, 30]], '#fff'), GUSCIO, { sw: 2 });
    for (const [x, y] of [[88, 10 - a], [84, 6 - a], [66, 14 + a]]) c.set(cx + x, y, '#ffe0c0');
  }), { a: 'ruota', px: cx + 40, py: 66, deg: 3, sp: 1.1, ph: 2, fa: 'colpo' });
  R.part('antenne', c => { limb(c, cx - 18, 52, cx - 24, 26, 5, SCURO); limb(c, cx + 18, 52, cx + 24, 26, 5, SCURO); }, { a: 'dondola', amp: 1, sp: .9 });
  R.part('occhi', [0, 1].map(f => c => {
    for (const s of [-1, 1]) {
      vol(c, m => m.ell(cx + s * 25, 19, 9, 9, '#fff'), R4('#b8b0a8', '#e8e2da', '#f8f4ee', '#ffffff'), { sw: 2 });
      if (f) { c.arc(cx + s * 25, 18, 7, 4, .2, 2.9, O, 2); continue; }
      c.ell(cx + s * 25 + s, 20, 5, 6, '#12101c').ell(cx + s * 25 + s, 21, 3, 3, '#3a2a1a').set(cx + s * 25 + s - 2, 17, '#ffffff').set(cx + s * 25 + s - 1, 17, '#ffffff');
      for (let i = 0; i < 4; i++) c.set(cx + s * 25 - 6 + i * 4, 11, '#5a1e12');   // venuzze di sale
    }
  }), { a: 'segue', p: 'antenne', fa: 'occhi' });
  R.part('corpo', c => {
    vol(c, m => m.ell(cx, 72, 54, 30, '#fff'), GUSCIO, { sw: 4, grad: .7 });
    vol(c, m => m.ell(cx, 62, 44, 18, '#fff'), R4('#c05434', '#e07a50', '#f09868', '#ffc098'), { sw: 2 });   // dorso
    const r = rng(77); for (let i = 0; i < 26; i++) { const a = r() * Math.PI * 2, d = .3 + r() * .65, x = cx + Math.cos(a) * 50 * d, y = 70 + Math.sin(a) * 26 * d; c.ell(x, y, 1.5, 1.2, r() < .5 ? GUSCIO[0] : GUSCIO[3]); }
    for (const [x, y] of [[-34, 78], [-30, 82], [36, 80], [40, 76]]) c.ell(cx + x, y, 3, 2, '#e8e0d0').set(cx + x, y, '#a89880');   // denti di cane
    c.arc(cx, 66, 46, 22, .4, 2.75, GUSCIO[0], 1);
    // bocca a griglia coi denti
    c.rect(cx - 24, 84, 48, 9, '#2a0a0e'); for (let i = 0; i < 8; i++) c.rect(cx - 23 + i * 6, 84, 4, 4, '#f0e8d8').set(cx - 23 + i * 6, 87, '#c8c0b0');
    c.rect(cx - 24, 92, 48, 1, '#5a1e12');
    vol(c, m => m.rect(cx - 22, 96, 44, 8, '#fff'), BLU, { sw: 1, lw: 1 }); c.rect(cx - 18, 99, 26, 2, '#e8e4dc'); c.rect(cx + 12, 98, 6, 4, '#ffd060');   // la fascia col distintivo
  }, { a: 'respira', amp: 1, sp: 1.1 });
  R.part('berretto', c => { vol(c, m => m.poly([[cx - 16, 50], [cx - 13, 40], [cx + 13, 40], [cx + 16, 50]], '#fff'), BLU, { sw: 2 }); c.rect(cx - 19, 49, 38, 3, '#12182a').rect(cx - 4, 42, 8, 5, '#ffd060').set(cx - 1, 43, '#fff0a0'); }, { a: 'segue', p: 'corpo' });
  R.part('lanterna', [0, 1].map(f => c => {
    vol(c, m => m.rect(cx - 10, 40, 20, 4, '#fff'), R4('#2a2a34', '#4a4a58', '#6a6a7a', '#8a8a9a'), { sw: 1, lw: 1 });
    vol(c, m => m.poly([[cx - 11, 22], [cx, 14], [cx + 11, 22]], '#fff'), R4('#5a1414', '#a82a2a', '#c84a3a', '#e86a5a'), { sw: 1, lw: 1 });
    c.rect(cx - 9, 22, 18, 18, f ? '#fff6c8' : '#ffd46a'); c.ell(cx, 31, 5, 6, f ? '#ffffff' : '#fff2b0');
    for (let x = -9; x <= 9; x += 6) c.rect(cx + x, 22, 1, 18, '#3a3a48');
    c.rect(cx - 9, 22, 18, 1, '#3a3a48'); c.set(cx, 12, '#c8a040');
  }), { a: 'segue', p: 'corpo', fa: 'ciclo', fps: 2 });
  return R;
}

// ================================================================== IL BANCO
function banco() {
  const R = new Rig('banco', 176, 128), cx = 86;
  const ORO = R4('#7a5418', '#c9a14a', '#e8c86a', '#fff0b0'), VELL = R4('#240c28', '#4a1f4d', '#6a3070', '#8a4a90'), BORD = R4('#4a1020', '#8c2f45', '#a8455a', '#c86a7a');
  R.part('leva', [0, 1].map(f => c => {
    vol(c, m => m.rect(cx + 70, 66, 10, 12, '#fff'), R4('#4a4a58', '#888a98', '#a8aab8', '#d0d2dc'), { sw: 1, lw: 1 });
    const ty = f ? 82 : 22; vol(c, m => m.line(cx + 77, 70, cx + 82, ty + 6, '#fff', 4), R4('#4a4a58', '#888a98', '#a8aab8', '#d0d2dc'), { sw: 1, lw: 1 });
    vol(c, m => m.ell(cx + 82, ty, 7, 7, '#fff'), R4('#6a1420', '#c8404f', '#e8606a', '#ffa0a0'), { sw: 2, lw: 2 });
  }), { a: 'fermo', fa: 'colpo' });
  R.part('mobile', c => {
    vol(c, m => m.rect(cx - 70, 30, 140, 92, '#fff'), ORO, { sw: 3 });
    vol(c, m => m.rect(cx - 62, 38, 124, 78, '#fff'), VELL, { sw: 2, grad: .8 });
    vol(c, m => m.rect(cx - 74, 116, 148, 12, '#fff'), BORD, { sw: 2 });
    for (let x = cx - 70; x < cx + 70; x += 10) c.rect(x, 119, 6, 2, '#c86a7a');
    for (let y = 40; y < 114; y += 6) for (let x = cx - 60 + (y % 12 ? 3 : 0); x < cx + 60; x += 6) c.set(x, y, '#5a2a60');   // velluto a rombi
    // finestra dei rulli (i simboli li disegna lo scontro)
    c.rect(cx - 48, 62, 96, 32, '#12101c'); c.rect(cx - 50, 60, 100, 2, ORO[3]).rect(cx - 50, 94, 100, 2, ORO[0]);
    for (let i = 0; i < 3; i++) c.rect(cx - 45 + i * 31, 64, 28, 28, '#f7f0e0').rect(cx - 45 + i * 31, 64, 28, 3, '#c8bfa8').rect(cx - 45 + i * 31, 89, 28, 3, '#c8bfa8');
    // la bocca: vassoio delle monete coi denti d'oro
    c.rect(cx - 36, 100, 72, 14, '#1a0810');
    for (let i = 0; i < 9; i++) { c.poly([[cx - 35 + i * 8, 100], [cx - 28 + i * 8, 100], [cx - 31.5 + i * 8, 107]], ORO[2]); c.poly([[cx - 35 + i * 8, 114], [cx - 28 + i * 8, 114], [cx - 31.5 + i * 8, 108]], ORO[1]); }
    c.ell(cx + 10, 111, 4, 2, ORO[3]).ell(cx - 14, 112, 4, 2, ORO[2]);
    for (const s of [-1, 1]) for (let y = 44; y < 112; y += 12) c.ell(cx + s * 66, y, 2, 2, ORO[3]).set(cx + s * 66 + 1, y + 1, ORO[0]);
  }, { a: 'respira', amp: 1, sp: .8, disegna: 'rulli' });
  R.part('insegna', [0, 1].map(f => c => {
    vol(c, m => m.poly([[cx - 74, 32], [cx - 60, 10], [cx, 2], [cx + 60, 10], [cx + 74, 32]], '#fff'), BORD, { sw: 2 });
    for (let i = 0; i < 13; i++) { const u = i / 12, x = cx - 70 + u * 140, y = 30 - Math.sin(u * Math.PI) * 24; c.ell(x, y, 2.5, 2.5, (i + f) % 2 ? '#fff0b0' : '#ff8a3c').set(x - 1, y - 1, '#ffffff'); }
    vol(c, m => m.poly([[cx - 18, 20], [cx, 8], [cx + 18, 20], [cx, 30]], '#fff'), ORO, { sw: 2 });
    c.ell(cx, 19, 6, 4, '#f7f4ee').ell(cx, 19, 3, 3, '#c8404f').ell(cx, 19, 1.4, 1.4, O);
  }), { a: 'segue', p: 'mobile', fa: 'ciclo', fps: 3 });
  R.part('occhi', [0, 1].map(f => c => {
    for (const s of [-1, 1]) {
      const x = cx + s * 34;
      vol(c, m => m.ell(x, 48, 10, 8, '#fff'), ORO, { sw: 2 });
      if (f) { c.ell(x, 48, 8, 6, '#3a1a2a').line(x - 7, 48, x + 7, 48, ORO[3]); continue; }
      c.ell(x, 48, 8, 6, '#f7f4ee').ell(x, 49, 5, 5, '#8c1f2a').ell(x, 49, 3.6, 3.6, '#e04050').ell(x, 49, 1.6, 2.6, O).set(x - 3, 46, '#ffffff').set(x - 2, 46, '#ffffff');
    }
  }), { a: 'segue', p: 'mobile', fa: 'occhi' });
  return R;
}

// ================================================================== LA PROFESSORESSA
function prof() {
  const R = new Rig('prof', 176, 128), cx = 88;
  const MAGLIA = R4('#1e1828', '#3a2f4b', '#54466a', '#6e5e88'), CAP = R4('#56505e', '#857f8c', '#a8a2ae', '#cac4d0'), PELLE = SKIN.vecchia;
  R.part('lavagna', c => {
    vol(c, m => m.rect(cx - 76, 4, 152, 62, '#fff'), R4('#4a3020', '#7a5434', '#9a6c44', '#b8875a'), { sw: 2 });
    c.rect(cx - 72, 8, 144, 54, '#1f3a2c');
    const r = rng(28); for (let i = 0; i < 40; i++) c.set(cx - 72 + Math.floor(r() * 144), 8 + Math.floor(r() * 54), '#2a4a38');
    const g = '#c8d4c8';
    // l'appello: righe di nomi a matita di gesso, spuntate; in fondo un 28 cerchiato
    for (let i = 0; i < 6; i++) { const y = 13 + i * 7; c.line(cx - 66, y, cx - 66 + 14 + (i * 7) % 12, y, g).line(cx - 48, y, cx - 44, y + 2, g).line(cx - 44, y + 2, cx - 40, y - 2, g); }
    for (let i = 0; i < 5; i++) { const y = 13 + i * 7; c.line(cx + 36, y, cx + 50 + (i * 5) % 14, y, g); if (i !== 2) c.line(cx + 58, y - 2, cx + 62, y + 2, g).line(cx + 62, y - 2, cx + 58, y + 2, g); }
    c.ring(cx + 56, 54, 8, 5, 1, g); c.line(cx + 51, 52, cx + 53, 51, g).line(cx + 53, 51, cx + 53, 57, g).line(cx + 51, 57, cx + 54, 54, g); c.line(cx + 57, 51, cx + 60, 51, g).line(cx + 57, 51, cx + 57, 57, g).line(cx + 57, 57, cx + 60, 57, g).line(cx + 60, 51, cx + 60, 57, g).line(cx + 57, 54, cx + 60, 54, g);
    c.rect(cx - 70, 63, 30, 2, '#e8e8e0').rect(cx + 40, 63, 8, 2, '#f0c8c8');   // gessi e cimosa
  }, { a: 'fermo' });
  const braccia = s => c => {
    const X = v => cx + s * v;
    for (const [it, sy, ex, ey, hx, hy] of [['penna', 70, -46, 80, -60, 54], ['righello', 82, -52, 96, -68, 84], ['gesso', 94, -42, 112, -62, 114]]) {
      limb(c, X(-24), sy, X(ex), ey, 6, MAGLIA); limb(c, X(ex), ey, X(hx), hy, 5, MAGLIA);
      vol(c, m => m.ell(X(hx), hy, 4, 4, '#fff'), PELLE, { sw: 1, lw: 1 });
      if (it === 'penna') vol(c, m => m.line(X(hx), hy, X(hx - 3), hy - 16, '#fff', 2), R4('#7a1420', '#c8404f', '#e8606a', '#ffa0a0'), { sw: 1, lw: 1 });
      if (it === 'righello') { vol(c, m => m.line(X(hx + 4), hy + 3, X(hx - 14), hy - 12, '#fff', 4), R4('#8a6a28', '#d8b860', '#f0d880', '#fff0b0'), { sw: 1, lw: 1 }); for (let i = 0; i < 5; i++) c.set(X(hx - 1 - i * 3), hy - 2 - i * 2, '#8a6a28'); }
      if (it === 'gesso') c.rect(X(hx - 4) - 1, hy - 7, 3, 6, '#f4f4ec').set(X(hx - 4), hy - 7, '#ffffff');
    }
  };
  R.part('braccia_s', braccia(1), { a: 'ruota', px: cx - 24, py: 82, deg: 3, sp: 1.6 });
  R.part('braccia_d', braccia(-1), { a: 'ruota', px: cx + 24, py: 82, deg: 3, sp: 1.6, ph: 3.1 });
  R.part('corpo', c => {
    vol(c, m => m.poly([[cx - 46, 128], [cx - 34, 70], [cx - 22, 62], [cx + 22, 62], [cx + 34, 70], [cx + 46, 128]], '#fff'), MAGLIA, { sw: 4, grad: .75 });
    vol(c, m => m.poly([[cx - 12, 62], [cx + 12, 62], [cx, 92]], '#fff'), R4('#a8a4ac', '#d8d4dc', '#eeeaf0', '#ffffff'), { sw: 1, lw: 1 });
    vol(c, m => m.poly([[cx - 14, 60], [cx - 2, 62], [cx - 8, 70]], '#fff').poly([[cx + 14, 60], [cx + 2, 62], [cx + 8, 70]], '#fff'), R4('#c8c4cc', '#f4f0f6', '#ffffff', '#ffffff'), { sw: 1, lw: 1 });   // colletto
    for (let y = 96; y < 126; y += 8) c.ell(cx, y, 1.6, 1.6, '#a8a2ae');
    c.line(cx - 2, 92, cx - 2, 128, MAGLIA[0]); c.ell(cx - 18, 76, 3, 3, '#c8a040').set(cx - 19, 75, '#fff0b0');   // spilla
    for (let y = 104; y < 128; y += 3) c.line(cx - 40 + (y - 104) * .2, y, cx - 30, y, MAGLIA[0]);
  }, { a: 'respira', amp: 1, sp: 1.3 });
  R.part('testa', c => {
    vol(c, m => m.rect(cx - 6, 48, 12, 14, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.ell(cx, 8, 11, 7, '#fff'), CAP, { sw: 2 }); c.line(cx + 6, 2, cx + 14, -2, '#c8a040').line(cx + 7, 4, cx + 15, 1, '#c8a040');   // crocchia e matita infilata
    vol(c, m => m.ell(cx, 32, 17, 21, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.poly([[cx - 19, 34], [cx - 18, 16], [cx - 8, 10], [cx + 8, 10], [cx + 18, 16], [cx + 19, 34], [cx + 15, 22], [cx + 4, 16], [cx - 6, 16], [cx - 15, 22]], '#fff'), CAP, { sw: 2 });
    for (let i = 0; i < 4; i++) c.line(cx - 12 + i * 7, 13, cx - 16 + i * 8, 22, CAP[0]);
    c.line(cx - 13, 24, cx - 4, 26, '#5a5060').line(cx + 4, 26, cx + 13, 24, '#5a5060');   // sopracciglia aggrottate
    c.line(cx, 31, cx + 1, 38, PELLE[0]).line(cx - 1, 39, cx + 2, 39, PELLE[0]);
    for (const s of [-1, 1]) { c.line(cx + s * 14, 40, cx + s * 11, 44, PELLE[0]); c.line(cx + s * 15, 31, cx + s * 17, 33, PELLE[0]); }   // rughe
    c.rect(cx - 2, 29, 4, 1, '#3a3040');   // ponte degli occhiali
  }, { a: 'segue', p: 'corpo', amp: 1, sp: 1.3, ph: -.5 });
  R.part('occhi', [0, 1, 2].map(f => c => {
    for (const s of [-1, 1]) {
      const x = cx + s * 9;
      c.ring(x, 30, 8, 7, 1.6, '#3a3040');
      if (f === 2) { c.ell(x, 30, 6.4, 5.4, '#fffbe8'); c.line(x - 4, 33, x + 2, 26, '#ffffff', 2); continue; }
      c.ell(x, 30, 6.4, 5.4, '#dcecf4');
      occhio(c, x, 30, '#5a6a8a', { chiuso: f === 1, w: 3, h: 2, ir: 1.8, ciglio: '#3a3040' });
    }
  }), { a: 'segue', p: 'testa', fa: 'occhi', gancio: 'appello' });
  R.part('bocca', [0, 1].map(f => c => { if (!f) { c.line(cx - 6, 45, cx + 6, 45, '#7a3a3a').set(cx - 7, 46, '#7a3a3a').set(cx + 7, 46, '#7a3a3a'); } else bocca(c, cx, 45, 5, true, { lab: '#7a3a3a' }); }), { a: 'segue', p: 'testa', fa: 'bocca' });
  return R;
}

// ================================================================== FERMO
function fermo() {
  const R = new Rig('fermo', 160, 128), cx = 80;
  const GIACCA = R4('#0c0b10', '#1b1a22', '#2c2a36', '#3e3c4c'), CAMICIA = R4('#a8a8b4', '#e0e0e8', '#f2f2f6', '#ffffff'), PELLE = SKIN.rosa.map(x => mix(x, '#a89090', .25)), CAP = R4('#08080a', '#151419', '#24222c', '#3a3846');
  R.part('braccio_s', c => {
    limb(c, cx - 26, 66, cx - 40, 92, 11, GIACCA); limb(c, cx - 40, 92, cx - 44, 108, 9, GIACCA);
    vol(c, m => m.poly([[cx - 64, 88], [cx - 38, 86], [cx - 36, 122], [cx - 62, 124]], '#fff'), R4('#4a2a1a', '#7a4a2c', '#9a6440', '#b88058'), { sw: 2 });   // la cartella
    c.rect(cx - 58, 92, 18, 24, '#f2ecdc').rect(cx - 56, 96, 12, 1, '#8a8478').rect(cx - 56, 100, 14, 1, '#8a8478').rect(cx - 56, 104, 10, 1, '#8a8478'); c.rect(cx - 56, 109, 6, 3, '#6a5fd0');
    vol(c, m => m.ell(cx - 42, 110, 5, 4, '#fff'), PELLE, { sw: 1, lw: 1 });
  }, { a: 'segue', p: 'corpo' });
  R.part('corpo', c => {
    vol(c, m => m.poly([[cx - 44, 128], [cx - 38, 68], [cx - 18, 56], [cx + 18, 56], [cx + 38, 68], [cx + 44, 128]], '#fff'), GIACCA, { sw: 4, grad: .8 });
    vol(c, m => m.poly([[cx - 11, 56], [cx + 11, 56], [cx + 6, 96], [cx - 6, 96]], '#fff'), CAMICIA, { sw: 1, lw: 1 });
    vol(c, m => m.poly([[cx - 3, 60], [cx + 3, 60], [cx + 4, 88], [cx, 94], [cx - 4, 88]], '#fff'), R4('#000000', '#08080c', '#1a1a24', '#2a2a38'), { sw: 1, lw: 1 });
    c.rect(cx - 3, 57, 6, 4, '#08080c');
    vol(c, m => m.poly([[cx - 12, 56], [cx - 22, 60], [cx - 10, 96]], '#fff').poly([[cx + 12, 56], [cx + 22, 60], [cx + 10, 96]], '#fff'), R4('#14131a', '#26242e', '#363442', '#4a4858'), { sw: 1, lw: 1 });   // rever
    c.rect(cx + 16, 72, 6, 4, '#6a5fd0').set(cx + 17, 73, '#b8acff');   // spilla col Velo
    c.rect(cx + 22, 82, 10, 2, '#e0e0e8');   // fazzoletto
    for (const y of [104, 116]) c.ell(cx - 1, y, 1.4, 1.4, '#3e3c4c');
    piega(c, [[cx - 30, 96], [cx - 34, 128]], GIACCA[0]); piega(c, [[cx + 28, 100], [cx + 32, 128]], GIACCA[0]);
  }, { a: 'respira', amp: 1, sp: 1.0 });
  R.part('braccio_d', c => {
    limb(c, cx + 26, 66, cx + 44, 78, 11, GIACCA); limb(c, cx + 44, 78, cx + 54, 50, 9, GIACCA);
    c.rect(cx + 50, 48, 9, 3, '#f2f2f6');
    vol(c, m => m.ell(cx + 55, 44, 5, 5, '#fff'), PELLE, { sw: 1, lw: 1 });
    vol(c, m => m.line(cx + 56, 42, cx + 62, 10, '#fff', 3), R4('#2a2470', '#6a5fd0', '#8f7fff', '#d0c8ff'), { sw: 1, lw: 1 }); c.set(cx + 62, 8, '#ffffff').set(cx + 63, 7, '#d0c8ff');   // la penna
    c.line(cx + 52, 42, cx + 54, 40, PELLE[0]);
  }, { a: 'ruota', px: cx + 28, py: 66, deg: 3, sp: .9, fa: 'colpo' });
  R.part('testa', c => {
    vol(c, m => m.rect(cx - 6, 44, 12, 14, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.ell(cx, 30, 15, 19, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.poly([[cx - 16, 30], [cx - 16, 14], [cx - 6, 7], [cx + 8, 7], [cx + 16, 13], [cx + 16, 28], [cx + 12, 17], [cx - 2, 15], [cx - 12, 19]], '#fff'), CAP, { sw: 2 });
    c.line(cx + 2, 9, cx + 13, 15, '#5a5a6a').line(cx + 3, 10, cx + 12, 16, '#4a4a58');   // la ciocca grigia
    for (let i = 0; i < 4; i++) c.line(cx - 10 + i * 6, 9, cx - 14 + i * 7, 18, CAP[2]);
    c.line(cx - 13, 24, cx - 4, 27, O, 2).line(cx + 13, 24, cx + 4, 27, O, 2);   // sopracciglia dritte e scure
    c.line(cx, 30, cx + 1, 36, PELLE[0]).set(cx + 2, 37, PELLE[0]);
    c.line(cx - 11, 36, cx - 9, 40, PELLE[0]).line(cx + 11, 36, cx + 9, 40, PELLE[0]);
    c.set(cx - 15, 30, PELLE[0]).set(cx + 15, 30, PELLE[0]);
  }, { a: 'segue', p: 'corpo', amp: 1, sp: 1.0, ph: -.3 });
  R.part('occhi', [0, 1].map(f => c => {
    for (const s of [-1, 1]) {
      const x = cx + s * 7;
      if (f) { c.line(x - 4, 30, x + 4, 30, O); continue; }
      c.poly([[x - 4, 30], [x + 4, 29], [x + 3, 32], [x - 3, 32]], '#ecead8'); c.rect(x - 1 + s, 29, 2, 3, '#3a3450').set(x + s, 30, O); c.line(x - 4, 29, x + 4, 28, O);
    }
  }), { a: 'segue', p: 'testa', fa: 'occhi' });
  R.part('bocca', [0, 1].map(f => c => { if (!f) c.line(cx - 5, 42, cx + 5, 42, '#6a3f34').line(cx - 4, 43, cx + 4, 43, PELLE[0]); else bocca(c, cx, 42, 4, true, { lab: '#6a3f34' }); }), { a: 'segue', p: 'testa', fa: 'bocca' });
  return R;
}

// ================================================================== DIRETTRICE QUIETE
function quiete() {
  const R = new Rig('quiete', 180, 130), cx = 90;
  const ABITO = R4('#8a7ab0', '#cfc3e6', '#e2d8f4', '#f6f0ff'), CAP = R4('#7a8094', '#b9bfcf', '#d4d8e4', '#f0f2f8'), PELLE = SKIN.pallida;
  R.part('alone', [0, 1, 2].map(f => c => {
    c.ell(cx, 62, 86, 62, '#d6ccf0'); c.ell(cx, 62, 80, 56, '#ebe4fa'); c.ell(cx, 62, 72, 50, '#f6f2ff');
    for (let y = 8; y < 124; y += 3) for (let x = 0; x < 180; x++) if (on(c, x, y) && (x + y) % 2) c.set(x, y, '#e2daf6');   // righe di schermo
    const k = [0, 6, 12][f]; c.ring(cx, 62, 36 + k * 3, 24 + k * 2.2, 1, '#cfc3e6'); c.ring(cx, 62, 56 + k, 40 + k * .7, 1, '#ddd2f4');
  }), { a: 'fermo', fa: 'ciclo', fps: 1.2 });
  R.part('braccio_s', c => {
    limb(c, cx - 24, 66, cx - 46, 80, 10, ABITO); limb(c, cx - 46, 80, cx - 62, 62, 8, ABITO);
    vol(c, m => m.ell(cx - 66, 56, 6, 7, '#fff'), PELLE, { sw: 2, lw: 1 });
    for (let i = 0; i < 4; i++) c.rect(cx - 70 + i * 3, 47 - (i === 0 || i === 3 ? 0 : 2), 2, 6, PELLE[1]).set(cx - 70 + i * 3, 47 - (i === 0 || i === 3 ? 0 : 2), PELLE[2]);   // la mano aperta: «respiri»
    c.rect(cx - 61, 54, 2, 5, PELLE[1]);
  }, { a: 'ruota', px: cx - 24, py: 66, deg: 4, sp: .7 });
  R.part('corpo', c => {
    vol(c, m => m.poly([[cx - 48, 130], [cx - 36, 70], [cx - 22, 60], [cx + 22, 60], [cx + 36, 70], [cx + 48, 130]], '#fff'), ABITO, { sw: 4, grad: .8 });
    vol(c, m => m.poly([[cx - 10, 60], [cx + 10, 60], [cx, 84]], '#fff'), R4('#c8c0d8', '#f2eefa', '#ffffff', '#ffffff'), { sw: 1, lw: 1 });
    vol(c, m => m.poly([[cx - 11, 60], [cx - 22, 64], [cx - 6, 100]], '#fff').poly([[cx + 11, 60], [cx + 22, 64], [cx + 6, 100]], '#fff'), R4('#9a8ac0', '#d8ccee', '#ece4fa', '#ffffff'), { sw: 1, lw: 1 });
    // la spilla: l'occhio della DREAN
    c.ell(cx + 22, 80, 7, 4, '#f6f2ff').ell(cx + 22, 80, 3, 3, '#7a5fd0').ell(cx + 22, 80, 1.2, 1.2, O).set(cx + 21, 79, '#ffffff'); c.arc(cx + 22, 80, 8, 5, 3.3, 6.1, '#5a4a90', 1);
    c.rect(cx - 30, 84, 14, 6, '#f6f2ff').rect(cx - 29, 86, 10, 1, '#8a7ab0');   // il cartellino
    for (const y of [104, 116]) c.ell(cx, y, 1.6, 1.6, '#9a8ac0');
    piega(c, [[cx - 26, 100], [cx - 30, 130]], ABITO[0]); piega(c, [[cx + 26, 104], [cx + 32, 130]], ABITO[0]);
  }, { a: 'respira', amp: 1, sp: .7 });
  R.part('braccio_d', [0, 1].map(f => c => {
    limb(c, cx + 24, 66, cx + 44, 84, 10, ABITO); limb(c, cx + 44, 84, cx + 58, 70, 8, ABITO);
    vol(c, m => m.rect(cx + 56, 60, 12, 11, '#fff'), R4('#9a9aa8', '#eeeef4', '#ffffff', '#ffffff'), { sw: 2, lw: 1 }); c.ring(cx + 70, 65, 3, 3, 1, '#cfcfd8');   // la tazza
    c.rect(cx + 57, 61, 10, 2, '#5a3420'); c.rect(cx + 58, 66, 8, 1, '#7a5fd0');
    vol(c, m => m.ell(cx + 58, 70, 5, 4, '#fff'), PELLE, { sw: 1, lw: 1 });
    const s = f ? 1 : -1; for (const [x, y] of [[59, 54], [64, 50]]) c.set(cx + x + s, y, '#f0ecf8').set(cx + x - s, y - 2, '#f0ecf8').set(cx + x + s, y - 4, '#e0dcea');
  }), { a: 'ruota', px: cx + 24, py: 66, deg: 3, sp: .7, ph: 2, fa: 'ciclo', fps: 2 });
  R.part('testa', c => {
    vol(c, m => m.rect(cx - 6, 46, 12, 14, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.poly([[cx - 20, 50], [cx - 21, 22], [cx - 12, 8], [cx + 12, 8], [cx + 21, 22], [cx + 20, 50], [cx + 14, 52], [cx - 14, 52]], '#fff'), CAP, { sw: 3 });
    vol(c, m => m.ell(cx, 32, 15, 19, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.poly([[cx - 16, 30], [cx - 15, 16], [cx - 4, 11], [cx + 10, 12], [cx + 16, 18], [cx + 16, 26], [cx + 6, 18], [cx - 8, 20]], '#fff'), CAP, { sw: 2 });
    for (let i = 0; i < 5; i++) c.line(cx - 18 + i * 1, 26 + i * 5, cx - 19 + i, 30 + i * 5, CAP[0]).line(cx + 18 - i, 26 + i * 5, cx + 19 - i, 30 + i * 5, CAP[0]);
    c.line(cx, 31, cx + 1, 37, PELLE[0]); c.ell(cx - 9, 38, 3, 1.6, '#f0c8d8').ell(cx + 9, 38, 3, 1.6, '#f0c8d8');
    c.line(cx - 12, 25, cx - 5, 24, CAP[0]).line(cx + 5, 24, cx + 12, 25, CAP[0]);
  }, { a: 'segue', p: 'corpo', amp: 1, sp: .7, ph: -.6 });
  R.part('occhi', [0, 1].map(f => c => {
    for (const s of [-1, 1]) { const x = cx + s * 7; if (!f) { c.arc(x, 29, 4, 2.4, .3, 2.85, '#3a2a4a', 1); c.set(x + s * 4, 29, '#3a2a4a'); } else occhio(c, x, 30, '#7a5fd0', { w: 4, h: 3, ciglia: true, s }); }
  }), { a: 'segue', p: 'testa', fase2: 1 });
  R.part('bocca', [0, 1].map(f => c => { if (!f) c.arc(cx, 40, 5, 3, .35, 2.8, '#8c4a5c', 1); else bocca(c, cx, 41, 4, true, { lab: '#8c4a5c' }); }), { a: 'segue', p: 'testa', fa: 'bocca' });
  return R;
}

// ================================================================== BRACE
function brace() {
  const R = new Rig('brace', 168, 128), cx = 84;
  const ARANCIO = R4('#8a2a10', '#d8622b', '#f0884a', '#ffb878'), BENDE = R4('#a89a80', '#e6dcc8', '#f6f0e2', '#ffffff'), PELLE = SKIN.scura.map(x => mix(x, '#c08060', .3)), CAP = R4('#a8a090', '#e0dad0', '#f2eee6', '#ffffff');
  R.part('fiamme', [0, 1, 2].map(f => c => {
    const r = rng(11 + f);
    for (let i = 0; i < 11; i++) {
      const x = 4 + i * 15 + Math.floor(r() * 6), h = 50 + Math.floor(r() * 46) + (i % 2) * 12, w = 10 + Math.floor(r() * 8);
      c.poly([[x - w, 128], [x + Math.floor(r() * 8) - 4, 128 - h], [x + w, 128]], i % 3 ? '#c8303a' : '#a82a2a');
      c.poly([[x - w * .6, 128], [x + Math.floor(r() * 6) - 3, 128 - h * .7], [x + w * .6, 128]], '#ff8a3c');
      c.poly([[x - w * .3, 128], [x, 128 - h * .4], [x + w * .3, 128]], '#ffd27a');
    }
    for (let i = 0; i < 8; i++) c.rect(Math.floor(r() * 168), Math.floor(r() * 60) + 10, 2, 2, r() < .5 ? '#ffd27a' : '#ff8a3c');   // faville
  }), { a: 'fermo', fa: 'ciclo', fps: 7 });
  R.part('corpo', c => {
    vol(c, m => m.poly([[cx - 46, 128], [cx - 38, 70], [cx - 20, 58], [cx + 20, 58], [cx + 38, 70], [cx + 46, 128]], '#fff'), ARANCIO, { sw: 4, grad: .78 });
    vol(c, m => m.poly([[cx - 12, 58], [cx + 12, 58], [cx + 8, 128], [cx - 8, 128]], '#fff'), R4('#14101a', '#2a2430', '#3c3446', '#524860'), { sw: 2 });
    vol(c, m => m.poly([[cx - 12, 58], [cx - 24, 62], [cx - 10, 110]], '#fff').poly([[cx + 12, 58], [cx + 24, 62], [cx + 10, 110]], '#fff'), R4('#a8401a', '#e8763a', '#ff9a5a', '#ffc090'), { sw: 1, lw: 1 });
    c.rect(cx - 6, 56, 12, 4, PELLE[1]);
    for (let y = 72; y < 128; y += 9) c.line(cx - 34 + (y - 72) * .12, y, cx - 28, y + 3, ARANCIO[0]);
    c.rect(cx + 26, 96, 8, 6, ARANCIO[0]).rect(cx + 27, 97, 6, 1, ARANCIO[2]);   // tasca: c'era la scheggia
    for (const [x, y] of [[-30, 84], [24, 110], [-18, 118]]) c.rect(cx + x, y, 2, 2, '#3a2a20');   // bruciature
  }, { a: 'respira', amp: 1, sp: 2.0 });
  const pugno = s => c => {
    limb(c, cx + s * 30, 66, cx + s * 36, 96, 11, ARANCIO); limb(c, cx + s * 36, 96, cx + s * 22, 72, 9, ARANCIO);
    vol(c, m => m.ell(cx + s * 19, 66, 9, 8, '#fff'), BENDE, { sw: 2, lw: 2 });
    for (let i = 0; i < 4; i++) c.line(cx + s * 12, 61 + i * 3, cx + s * 26, 62 + i * 3, BENDE[0]);
    for (let i = 0; i < 3; i++) c.line(cx + s * (13 + i * 4), 60, cx + s * (13 + i * 4), 63, BENDE[0]);
    c.set(cx + s * 14, 60, '#c8402a').set(cx + s * 15, 61, '#c8402a');
  };
  R.part('pugno_s', pugno(-1), { a: 'dondola', amp: 2, sp: 2.4, dy: 1, ph: 0, fa: 'colpo' });
  R.part('pugno_d', pugno(1), { a: 'dondola', amp: 2, sp: 2.4, dy: 1, ph: 3.1 });
  R.part('testa', c => {
    vol(c, m => m.rect(cx - 6, 44, 12, 14, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.ell(cx, 30, 15, 19, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.poly([[cx - 17, 32], [cx - 19, 18], [cx - 14, 8], [cx - 4, 2], [cx + 8, 3], [cx + 18, 10], [cx + 20, 24], [cx + 16, 32], [cx + 14, 18], [cx + 6, 13], [cx - 2, 16], [cx - 10, 14], [cx - 14, 22]], '#fff'), CAP, { sw: 2 });
    for (const [x0, y0, x1, y1] of [[-16, 10, -22, 4], [-6, 3, -8, -2], [6, 3, 10, -2], [16, 9, 22, 6], [-18, 24, -22, 28]]) vol(c, m => m.line(cx + x0, y0 + 4, cx + x1, y1 + 4, '#fff', 3), CAP, { sw: 1, lw: 1 });   // ciocche ritte
    c.line(cx - 12, 24, cx - 4, 26, '#4a3020', 2).line(cx + 12, 24, cx + 4, 26, '#4a3020', 2);
    c.line(cx, 30, cx + 1, 36, PELLE[0]).set(cx - 1, 37, PELLE[0]);
    c.line(cx + 9, 40, cx + 12, 38, '#7a3a2a');   // cicatrice sul mento
  }, { a: 'segue', p: 'corpo', amp: 1, sp: 2.0, ph: -.4 });
  R.part('occhi', [0, 1].map(f => c => { for (const s of [-1, 1]) occhio(c, cx + s * 7, 30, '#c8402a', { chiuso: f === 1, w: 4, h: 2.6, ir: 2, ciglio: '#3a2018' }); }), { a: 'segue', p: 'testa', fa: 'occhi' });
  R.part('bocca', [0, 1].map(f => c => { if (!f) c.line(cx - 4, 42, cx + 2, 42, '#6a2f22').line(cx + 2, 42, cx + 6, 40, '#6a2f22'); else bocca(c, cx, 42, 4, true, { lab: '#6a2f22' }); }), { a: 'segue', p: 'testa', fa: 'bocca' });
  return R;
}

// ================================================================== AUGUSTO NORDEN
function norden() {
  const R = new Rig('norden', 184, 128), cx = 92;
  const POLT = R4('#2a0e14', '#4a1f2a', '#5f2834', '#7a3a46'), GIACCA = R4('#3a1018', '#6b2430', '#8a3440', '#a84a58'), PELLE = SKIN.vecchia, BIAN = R4('#a8a49c', '#dcd8d0', '#efeeea', '#ffffff'), NERO = R4('#08080c', '#1a1a22', '#2c2c38', '#4a4a5a');
  R.part('poltrona', c => {
    vol(c, m => m.poly([[cx - 52, 128], [cx - 54, 22], [cx - 40, 8], [cx + 40, 8], [cx + 54, 22], [cx + 52, 128]], '#fff'), POLT, { sw: 4, grad: .7 });
    for (let y = 22; y < 110; y += 14) for (let x = cx - 40 + (y % 28 ? 7 : 0); x < cx + 42; x += 14) { c.ell(x, y, 1.5, 1.5, POLT[0]); c.line(x, y, x + 7, y + 7, POLT[0]).line(x, y, x - 7, y + 7, POLT[0]); }   // capitonné
    vol(c, m => m.ell(cx - 58, 72, 12, 34, '#fff').ell(cx + 58, 72, 12, 34, '#fff'), POLT, { sw: 3 });   // orecchioni
  }, { a: 'fermo' });
  R.part('corpo', c => {
    vol(c, m => m.poly([[cx - 40, 128], [cx - 34, 74], [cx - 18, 64], [cx + 18, 64], [cx + 34, 74], [cx + 40, 128]], '#fff'), GIACCA, { sw: 4, grad: .75 });
    vol(c, m => m.poly([[cx - 9, 64], [cx + 9, 64], [cx, 92]], '#fff'), R4('#b8ae98', '#efe5d2', '#faf4e8', '#ffffff'), { sw: 1, lw: 1 });
    vol(c, m => m.poly([[cx - 10, 64], [cx - 20, 68], [cx - 8, 104]], '#fff').poly([[cx + 10, 64], [cx + 20, 68], [cx + 8, 104]], '#fff'), R4('#2a0a10', '#4a1820', '#5f2430', '#7a3440'), { sw: 1, lw: 1 });
    c.rect(cx + 16, 80, 2, 10, '#c8a040'); c.ell(cx + 17, 91, 3, 3, '#c8a040').ell(cx + 17, 91, 1.6, 1.6, '#f0e0a0');   // la catenella dell'orologio
    c.rect(cx - 26, 84, 8, 3, '#e8b0c0');   // un nastrino viola: un ritaglio della fascia
    c.rect(cx - 25, 85, 6, 1, '#7a3fa8');
  }, { a: 'respira', amp: 1, sp: .8 });
  R.part('testa', c => {
    vol(c, m => m.rect(cx - 5, 50, 10, 16, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.ell(cx, 36, 15, 19, '#fff'), PELLE, { sw: 3 });
    vol(c, m => m.ell(cx - 15, 36, 5, 11, '#fff').ell(cx + 15, 36, 5, 11, '#fff'), BIAN, { sw: 2 });   // i capelli bianchi ai lati
    c.ell(cx - 16, 30, 2, 3, BIAN[3]); c.arc(cx, 24, 9, 5, 3.6, 5.8, PELLE[3], 1);
    for (const [a, b] of [[-10, 46], [-9, 49], [10, 46], [9, 49], [-12, 40], [12, 40]]) c.set(cx + a, b, PELLE[0]);   // rughe
    c.line(cx - 11, 29, cx - 4, 30, '#efeeea').line(cx + 4, 30, cx + 11, 29, '#efeeea');   // sopracciglia bianche
    c.line(cx, 36, cx + 1, 43, PELLE[0]).set(cx - 1, 44, PELLE[0]).set(cx + 2, 44, PELLE[0]);
    c.line(cx - 7, 49, cx - 3, 48, PELLE[0]).line(cx + 3, 48, cx + 7, 49, PELLE[0]);
  }, { a: 'segue', p: 'corpo', amp: 1, sp: .8, ph: -.5 });
  R.part('occhi', [0, 1].map(f => c => {
    for (const s of [-1, 1]) {
      const x = cx + s * 7;
      c.ell(x, 36, 4, 3, '#a8908a');   // occhiaie
      // i fili gli tengono su le palpebre: quando prova a sbatterle si abbassano solo a metà
      occhio(c, x, 35, '#6a5a58', { w: 3, h: f === 1 ? 1 : 2, ir: 1.6, ciglio: '#4a3a3a' });
      c.rect(x - 5, 32, 10, 1, '#c8ccd6').rect(x - 5, 38, 10, 1, '#a8acb8').rect(x - 5, 32, 1, 7, '#c8ccd6').rect(x + 4, 32, 1, 7, '#a8acb8');   // occhiali squadrati
    }
    c.rect(cx - 2, 33, 4, 1, '#c8ccd6').line(cx - 12, 33, cx - 15, 31, '#c8ccd6').line(cx + 12, 33, cx + 15, 31, '#c8ccd6');
  }), { a: 'segue', p: 'testa', fa: 'occhi' });
  R.part('bocca', [0, 1].map(f => c => { if (!f) c.line(cx - 5, 47, cx + 5, 47, '#6a4a44').set(cx - 6, 48, '#6a4a44').set(cx + 6, 48, '#6a4a44'); else bocca(c, cx, 47, 4, true, { lab: '#6a4a44', dent: false }); }), { a: 'segue', p: 'testa', fa: 'bocca' });
  // (12/12) i due fili che gli tengono su le palpebre: chiari, tesi verso l'alto fino fuori dall'inquadratura (lo dicono i testi: «I fili vibrano»)
  R.part('fili', c => { for (const s of [-1, 1]) { const x = cx + s * 7; c.line(x, 33, x + s * 4, 0, '#e8e4f0'); c.line(x + 1, 33, x + 1 + s * 4, 0, '#8e8a9c'); c.set(x, 33, '#ffffff').set(x - 1, 33, '#e8e4f0').set(x + 1, 34, '#8e8a9c'); } }, { a: 'segue', p: 'testa', crudo: 1 });
  // la macchina da cucire davanti, sul tavolino, con la fascia viola
  R.part('tavolo', c => {
    vol(c, m => m.rect(cx - 70, 108, 140, 8, '#fff'), R4('#3a2214', '#6a4426', '#8a5a34', '#a87448'), { sw: 2 });
    vol(c, m => m.poly([[cx - 70, 104], [cx + 30, 104], [cx + 34, 110], [cx - 74, 110]], '#fff'), R4('#3a1858', '#6a3fa8', '#8a5fc8', '#b088e8'), { sw: 1, lw: 1 });   // la fascia
    for (let x = cx - 66; x < cx + 28; x += 4) c.set(x, 107, '#d0b8f0');   // l'impuntura
  }, { a: 'fermo' });
  R.part('macchina', [0, 1].map(f => c => {
    vol(c, m => m.rect(cx - 6, 96, 64, 12, '#fff').rect(cx + 40, 72, 18, 30, '#fff').rect(cx - 6, 70, 64, 10, '#fff').rect(cx - 8, 76, 10, 16, '#fff'), NERO, { sw: 2 });
    c.rect(cx + 4, 72, 30, 2, '#c8a040').rect(cx + 10, 98, 20, 1, '#c8a040'); c.ell(cx + 22, 75, 3, 2, '#c8a040');   // le decorazioni d'oro
    vol(c, m => m.ell(cx + 62, 82, 7, 10, '#fff'), R4('#4a4a58', '#888a98', '#a8aab8', '#d0d2dc'), { sw: 2 });   // il volano
    c.line(cx + 62, 74 + f * 2, cx + 62, 90 - f * 2, '#4a4a58').line(cx + 56, 82, cx + 68, 82, '#4a4a58');
    c.rect(cx - 4, 92 + f * 4, 2, 8 - f * 2, '#d0d2dc').set(cx - 4, 99 + f * 2, '#ffffff');   // l'ago su e giù
    c.rect(cx - 2, 64, 3, 6, '#e8e0d0').rect(cx - 3, 63, 5, 2, '#c8a040');   // il rocchetto
    c.line(cx - 1, 66, cx - 6, 78, '#d8c8f0');
  }), { a: 'fermo', fa: 'ciclo', fps: 8 });
  R.part('mani', c => {
    limb(c, cx - 28, 76, cx - 40, 98, 9, GIACCA); limb(c, cx - 40, 98, cx - 22, 104, 7, GIACCA);
    vol(c, m => m.ell(cx - 18, 104, 6, 4, '#fff'), PELLE, { sw: 1, lw: 1 });
    limb(c, cx + 28, 76, cx + 30, 96, 9, GIACCA);
    vol(c, m => m.ell(cx + 28, 101, 5, 4, '#fff'), PELLE, { sw: 1, lw: 1 });
  }, { a: 'dondola', amp: 1, sp: 2.4 });
  return R;
}

// ================================================================== IL SONNO
function sonno() {
  const R = new Rig('sonno', 208, 126), cx = 104, cy = 62;
  R.part('raggi', c => {
    for (let i = 0; i < 18; i++) { const a = i * Math.PI * 2 / 18, l = i % 2 ? 92 : 104; c.poly([[cx + Math.cos(a - .08) * 30, cy + Math.sin(a - .08) * 30], [cx + Math.cos(a) * l, cy + Math.sin(a) * l * .62], [cx + Math.cos(a + .08) * 30, cy + Math.sin(a + .08) * 30]], i % 2 ? '#2b2750' : '#3a3470'); }
  }, { a: 'gira', sp: .08, px: cx, py: cy });
  R.part('bianco', c => {
    vol(c, m => m.ell(cx, cy, 74, 44, '#fff'), R4('#0c0a1e', '#1a1838', '#262350', '#3a3470'), { sw: 4 });
    vol(c, m => m.ell(cx, cy, 64, 32, '#fff'), R4('#a8a0c8', '#e0dcf0', '#f0eefa', '#ffffff'), { sw: 4, lw: 3 });
    const r = rng(5); for (let i = 0; i < 8; i++) { let x = cx + (r() < .5 ? -1 : 1) * (56 - r() * 6), y = cy + (r() - .5) * 30; for (let k = 0; k < 9; k++) { const nx = x + (x < cx ? 2 : -2), ny = y + (r() - .5) * 3; c.line(x, y, nx, ny, '#d89aa8'); x = nx; y = ny; } }   // venuzze
  }, { a: 'respira', amp: 1, sp: .6 });
  R.part('iride', c => {
    c.ell(cx, cy, 26, 26, '#3a2f90'); c.ell(cx, cy, 24, 24, '#6a5fd0'); c.ell(cx, cy, 20, 20, '#8f7fff');
    for (let i = 0; i < 36; i++) { const a = i * Math.PI / 18; c.line(cx + Math.cos(a) * 11, cy + Math.sin(a) * 11, cx + Math.cos(a) * (19 + (i % 3) * 2), cy + Math.sin(a) * (19 + (i % 3) * 2), i % 2 ? '#4a3fa0' : '#b8acff'); }
    c.ell(cx, cy, 11, 11, '#080714'); c.ell(cx - 8, cy - 9, 4, 4, '#ffffff'); c.ell(cx + 6, cy + 7, 1.6, 1.6, '#d0c8ff');
  }, { a: 'guarda', p: 'bianco', rx: 30, ry: 8 });
  // le palpebre: 5 fotogrammi da aperte a chiuse (le sceglie lo scontro)
  R.part('palpebre', [0, 1, 2, 3, 4].map(f => c => {
    const k = f / 4, PAL = R4('#14102c', '#2b2750', '#3a3470', '#4a4490');
    vol(c, m => { for (let y = 0; y < 126; y++) for (let x = 0; x < 208; x++) { const u = (x + .5 - cx) / 74, v = (y + .5 - cy) / 44; if (u * u + v * v > 1) continue; const e = Math.sqrt(Math.max(0, 1 - u * u)), top = -e + (e * 1.05) * k * 1.0, bot = e - e * 1.05 * k * 1.0; if (v < top * .78 - .22 * (1 - k) || v > bot * .78 + .22 * (1 - k)) m.set(x, y, '#fff'); } }, PAL, { sw: 2, lw: 2 });
    // le ciglia sul bordo di sopra
    for (let i = -6; i <= 6; i++) { const u = i / 7, e = Math.sqrt(1 - u * u), v = -e + e * 1.05 * k; const y = cy + (v * .78 - .22 * (1 - k)) * 44, x = cx + u * 74; c.line(x, y, x + u * 6, y - 7 + Math.abs(u) * 2, '#0c0a1e', 2); }
    if (f === 4) c.line(cx - 60, cy, cx + 60, cy, '#0c0a1e', 2);
  }), { a: 'segue', p: 'bianco', fa: 'gancio', gancio: 'palpebre' });
  return R;
}

export function bosses(OUT, only) {
  for (const f of [clara, guardamare, banco, prof, fermo, quiete, brace, norden, sonno]) if (!only || f.name === only) f().save(OUT);
  return 9;
}
