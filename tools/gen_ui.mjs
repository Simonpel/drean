// Sfondi del menu di pausa (il fascicolo di Ivo). Uso: node tools/gen_ui.mjs
import fs from 'node:fs';
import { C, mul, mix, rng, bayer } from './canvas.mjs';
const OUT = new URL('../assets/ui/', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1').replaceAll('%20', ' ');
fs.mkdirSync(OUT, { recursive: true });
const W = 480, H = 270;
const rot = (pts, cx, cy, a) => pts.map(([x, y]) => [cx + (x - cx) * Math.cos(a) - (y - cy) * Math.sin(a), cy + (x - cx) * Math.sin(a) + (y - cy) * Math.cos(a)]);
const rectPts = (x, y, w, h) => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];
const shadow = (c, pts, d = 4, a = '#00000070') => c.poly(pts.map(([x, y]) => [x + d, y + d]), a);

function desk(c, kind, r) {
  if (kind === 'veglia' || kind === 'cartone') {
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const pl = Math.floor(y / 34), g = Math.sin(x * .03 + pl * 7 + Math.sin(y * .25 + pl) * 1.2) * .5 + .5;
      let q = mix('#3a2a24', '#4a362c', Math.floor(g * 4) / 4 + (bayer(x, y) - .5) * .12); if (y % 34 === 0) q = [34, 24, 22, 255]; c.set(x, y, q);
    }
    // tazza e anello di caffè
    c.ring(438, 40, 25, 25, 2, '#2a1c16').ring(437, 41, 23, 23, 1, '#33231b');
    // lampada: alone
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const d = Math.hypot(x - 250, y - 90) / 300; if (d < 1 && bayer(x, y) > d * 1.1) { const p = c.get(x, y); c.set(x, y, [p[0] * 1.12, p[1] * 1.1, p[2] * 1.05, 255].map(v => Math.min(255, Math.round(v)))); } }
  } else if (kind === 'sogno') {
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const n = Math.sin(x * .021 + Math.sin(y * .03) * 2) + Math.sin(y * .034 - x * .012); const t = (n + 2) / 4; c.set(x, y, mix('#0c0a1e', '#2b2358', Math.floor((t + (bayer(x, y) - .5) * .25) * 5) / 5)); }
    for (let i = 0; i < 90; i++) c.set(r() * W, r() * H, r() < .3 ? '#ffffff' : '#8f86c8');
    for (const [x, y, a] of [[22, 60, .5], [452, 210, -.4], [448, 26, .9], [20, 226, -.7]]) { const p = rot(rectPts(x - 13, y - 17, 26, 34), x, y, a); c.poly(p, '#b8b0dc'); for (let i = 0; i < 4; i++) { const l = rot([[x - 9, y - 10 + i * 6], [x + 8, y - 10 + i * 6]], x, y, a); c.line(...l[0], ...l[1], '#8a80b8'); } }
  } else {
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) c.set(x, y, mix('#2c2e2c', '#383a36', bayer(x, y) * .6 + (Math.sin(x * .05) * Math.sin(y * .07)) * .2 + r() * .25));
    for (let k = 0; k < 6; k++) { let x = r() * W, y = r() * H; for (let i = 0; i < 60; i++) { c.set(x, y, '#1c1d1b'); x += r() * 3 - 1; y += r() * 2 - .6; } }
    c.line(0, 150, 480, 140, '#1c1d1b').line(300, 0, 310, 270, '#1c1d1b');
  }
}
const PAL = {
  veglia: { f: '#c9a56a', fd: '#a9854e', p: '#efe6cf', p2: '#e2d7bb', ln: '#c6bb9c', card: '#f5f2ea', accent: '#8c2f45', ink: '#3a3340' },
  cartone: { f: '#b08a5c', fd: '#93703f', p: '#d8c29a', p2: '#c9b187', ln: '#b89c6c', card: '#d8c29a', accent: '#7a5a34', ink: '#3a3028' },
  sogno: { f: '#6a5aa0', fd: '#54468a', p: '#d6cff0', p2: '#c3bae6', ln: '#a89fd2', card: '#e6e0fa', accent: '#4a3fa0', ink: '#2a2350' },
  reale: { f: '#8a7a62', fd: '#6b5d49', p: '#cfc8b6', p2: '#bfb7a3', ln: '#bfb7a3', card: '#cfc8b6', accent: '#444', ink: '#2c2a26' },
};
for (const [kind, P] of Object.entries(PAL)) {
  const c = new C(W, H), r = rng(11); desk(c, kind, r);
  if (kind === 'reale') {
    // niente fascicolo: un cartone strappato e un foglio raccolto da terra
    const pts = []; for (let x = 24; x <= 456; x += 12) pts.push([x, 26 + r() * 5]); for (let y = 30; y <= 250; y += 12) pts.push([456 - r() * 5, y]); for (let x = 456; x >= 24; x -= 12) pts.push([x, 250 - r() * 5]); for (let y = 250; y >= 26; y -= 12) pts.push([24 + r() * 5, y]);
    shadow(c, pts, 5); c.poly(pts, P.f); for (let y = 32; y < 248; y += 5) c.line(30, y, 450, y, P.fd);
    for (let i = 0; i < 900; i++) { const x = 30 + r() * 420, y = 32 + r() * 212; c.set(x, y, mul(P.f, .9 + r() * .2)); }
    const s = []; for (let x = 178; x <= 436; x += 9) s.push([x, 44 + r() * 3]); for (let y = 46; y <= 240; y += 9) s.push([437 - r() * 4, y]); for (let x = 436; x >= 178; x -= 9) s.push([x, 240 - r() * 3]); for (let y = 240; y >= 46; y -= 9) s.push([177 + r() * 3, y]);
    shadow(c, s, 3); c.poly(s, P.p); for (let i = 0; i < 400; i++) c.set(180 + r() * 252, 48 + r() * 188, P.p2);
    c.line(180, 140, 434, 136, P.p2).line(306, 46, 304, 238, P.p2);
    // pezzo di plastica del dormitorio al posto del badge
    const b = rot(rectPts(54, 56, 108, 156), 108, 134, -.03); shadow(c, b, 3); c.poly(b, '#5a5f60'); c.poly(rot(rectPts(60, 62, 96, 144), 108, 134, -.03), '#6e7476');
    c.ell(64, 66, 2, 2, '#333').ell(152, 64, 2, 2, '#333').ell(64, 204, 2, 2, '#333');
  } else {
    // cartellina
    const back = rot(rectPts(30, 30, 420, 224), 240, 140, kind === 'sogno' ? .012 : -.006); shadow(c, back, 6); c.poly(back, P.fd);
    c.poly(rectPts(34, 36, 412, 216), P.f);
    for (let i = 0; i < 2600; i++) { const x = 34 + r() * 412, y = 36 + r() * 216; c.set(x, y, mul(P.f, .95 + r() * .1)); }
    c.rect(34, 250, 412, 2, P.fd).rect(168, 38, 1, 212, mul(P.f, .85)).rect(169, 38, 1, 212, mul(P.f, 1.1));
    if (kind === 'cartone') for (let x = 36; x < 444; x += 4) c.line(x, 37, x, 249, mul(P.f, .93));
    // fogli
    const s2 = rot(rectPts(182, 46, 252, 196), 308, 144, .022); shadow(c, s2, 3); c.poly(s2, P.p2);
    const s1 = rectPts(178, 44, 256, 196); shadow(c, s1, 2); c.poly(s1, P.p);
    for (let i = 0; i < 700; i++) c.set(180 + r() * 252, 46 + r() * 192, mul(P.p, .97));
    for (let y = 64; y < 236; y += 15) c.line(184, y, 428, y, P.ln); c.line(200, 46, 200, 238, mix(P.accent, P.p, .55));
    for (const y of [70, 140, 210]) c.ell(189, y, 3, 3, P.f);
    // graffetta
    const cl = kind === 'cartone' ? '#8a6a48' : '#8a90a0'; c.arc(404, 44, 5, 9, 3.1, 6.4, cl, 1.6).line(399, 44, 399, 62, cl, 1.6).line(409, 44, 409, 58, cl, 1.6).arc(404, 58, 5, 5, 0, 3.1, cl, 1.6).line(402, 50, 402, 58, cl);
    // anello di caffè (non sa di niente, ma macchia)
    if (kind === 'veglia') for (let a = 0; a < 6.2; a += .02) if (r() < .72) c.set(392 + Math.cos(a) * 24, 206 + Math.sin(a) * 24, '#d3c19a').set(392 + Math.cos(a) * 23, 206 + Math.sin(a) * 23, '#dccca8');
    // badge
    c.poly([[92, 30], [124, 30], [112, 58], [104, 58]], kind === 'sogno' ? '#8f7fff' : '#7a5fd0').poly([[98, 30], [118, 30], [110, 56], [106, 56]], mul(kind === 'sogno' ? '#8f7fff' : '#7a5fd0', .8));
    const b = rectPts(54, 54, 108, 160); shadow(c, b, 3); c.poly(b, P.card); c.rect(54, 54, 108, 16, P.accent); c.rect(98, 57, 20, 4, P.f); c.frame(54, 54, 108, 160, mul(P.card, .78));
    c.rect(78, 78, 60, 60, mul(P.card, .82)).rect(80, 80, 56, 56, mix(P.accent, P.card, .75));
    for (let x = 64, i = 0; x < 152; i++) { const w = [1, 2, 1, 3, 1, 1, 2][i % 7]; c.rect(x, 198, w, 10, P.ink); x += w + [1, 1, 2][i % 3]; }
  }
  c.save(OUT + `fascicolo_${kind}.png`);
}
console.log('ui ok');
