// Lo spot delle Andrelline (prologo): fotogrammi 160x90 di una vecchia pubblicità; il gioco li ingrandisce tre volte
// e ci scrive sopra le frasi (src/spot.gd). Sono immagini intere, non sprite: le persone dentro hanno il contorno di tutti.
import fs from 'node:fs';
import { ora } from './art_clinica.mjs';

export function spot(C, body, P, bayer, OL, OUT) {
  fs.mkdirSync(OUT + 'spot', { recursive: true });
  const W = 160, H = 90, VELO = '#6a5fd0', VELO2 = '#8f7fff';
  // sfumatura retinata a due colori, come sui televisori di allora
  const grad = (c, a, b, y0 = 0, y1 = H) => { for (let y = y0; y < y1; y++) for (let x = 0; x < W; x++) c.set(x, y, (y - y0) / (y1 - y0) > bayer(x, y) ? b : a); };
  const up = (s, k) => { const o = new C(s.w * k, s.h * k); for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const p = s.get(Math.floor(x / k), Math.floor(y / k)); if (p[3]) o.d.set(p, (y * o.w + x) * 4); } return o; };
  // una persona ingrandita due volte, con la fascia sugli occhi se serve; rows = quante righe tenere (seduti dietro a qualcosa)
  const fig = (c, p, x, y, fascia, rows = 99) => {
    const b = body(p, 'down', 0, true);
    if (fascia) { const ey = (p.small ? 7 : 3) + 4; b.rect(4, ey, 8, 2, VELO).rect(4, ey, 8, 1, VELO2); }
    const u = up(b.finish(OL), 2);
    for (let yy = 0; yy < Math.min(u.h, rows); yy++) for (let xx = 0; xx < u.w; xx++) { const q = u.get(xx, yy); if (q[3]) c.set(x + xx, y + yy, q); }
  };
  // stelline, ma non dove il gioco scrive (se no una sembra un punto dopo DREAN)
  const stelle = (c, n, seed) => { for (let i = 0; i < n; i++) { const x = (i * 53 + seed * 17) % W, y = (i * 29 + i * i * 7 + seed) % H; if (y > 48 && y < 76 && x > 36 && x < 124) continue; c.set(x, y, i % 5 ? '#6a5fd0' : '#ffffff'); } };
  const occhio = (c, cx, cy, rx, ry, aperto) => {
    if (aperto) {
      c.ell(cx, cy, rx + 1, ry + 1, '#3a2f8a').ell(cx, cy, rx, ry, '#f2eefa');
      c.ell(cx, cy, ry - 2, ry - 2, VELO).ell(cx, cy, ry - 5, ry - 5, '#4a3fa0').ell(cx, cy, ry * .35, ry * .35, '#0b0a16').ell(cx - ry * .3, cy - ry * .3, 1.6, 1.6, '#ffffff');
      for (let i = 0; i < 7; i++) { const a = Math.PI * (1.15 + i * .117); c.line(cx + Math.cos(a) * (rx + 1), cy + Math.sin(a) * (ry + 1), cx + Math.cos(a) * (rx + 5), cy + Math.sin(a) * (ry + 6), '#f2eefa'); }
    } else {
      c.arc(cx, cy - ry * .4, rx, ry * .8, .12, Math.PI - .12, '#f2eefa', 2);
      for (let i = 0; i < 7; i++) { const a = Math.PI * (.2 + i * .1); c.line(cx + Math.cos(a) * rx, cy - ry * .4 + Math.sin(a) * ry * .8, cx + Math.cos(a) * (rx + 3), cy - ry * .4 + Math.sin(a) * (ry * .8 + 4), '#f2eefa'); }
    }
  };
  const save = (c, n) => c.save(OUT + `spot/${n}.png`);

  // 1. il marchio: l'occhio chiuso, poi aperto
  for (const aperto of [false, true]) { const c = new C(W, H); grad(c, '#100c30', '#2a1f6e'); stelle(c, 46, 3); occhio(c, 80, 36, 30, 13, aperto); save(c, aperto ? 's1b' : 's1a'); }
  // 6. la frase finale: l'occhio aperto più piccolo, in alto
  { const c = new C(W, H); grad(c, '#100c30', '#2a1f6e'); stelle(c, 46, 9); occhio(c, 80, 28, 22, 10, true); save(c, 's6'); }

  // la camera da letto di notte (2 e 3)
  const camera = (c) => {
    grad(c, '#262d50', '#151a32', 0, 70); grad(c, '#3a2f3a', '#2a222c', 70, 90);
    for (let x = 0; x < W; x += 12) c.rect(x, 70, 1, 20, '#221a24');
    c.rect(12, 8, 32, 28, '#3a3f55').rect(14, 10, 28, 24, '#0e1630');
    c.ell(34, 17, 4, 4, '#f0ecd8').ell(36, 15.5, 3.5, 3.5, '#0e1630');
    c.rect(27, 10, 2, 24, '#3a3f55').rect(14, 21, 28, 2, '#3a3f55');
    c.rect(118, 52, 24, 20, '#6a5040').rect(118, 52, 24, 2, '#8a6a52').rect(120, 60, 20, 1, '#4a3428').rect(129, 63, 2, 1, '#c8a050');
    c.rect(122, 44, 17, 9, '#2a2a32').rect(123, 45, 15, 7, '#140808'); ora(c, 124, 46, '4:17', '#ff4a3a');
  };
  const pigiama = { ...P.uomo, coat: '#7f9ac8', shirt: '#a8bce0', pants: '#7f9ac8', shoes: '#d8ac8c', eyes: 'tired' };
  // 2. lui non dorme: seduto sul letto, alle quattro e diciassette
  {
    const c = new C(W, H); camera(c);
    c.rect(52, 40, 62, 16, '#5a4a6a').rect(52, 40, 62, 2, '#6e5c80');
    c.rect(48, 52, 70, 6, '#d8dce8').ell(60, 50, 9, 4, '#f2f2f8');
    fig(c, pigiama, 66, 22, false, 36);   // seduto nel letto, sveglio
    c.rect(48, 56, 70, 10, '#4a5a8a').rect(48, 66, 3, 6, '#3a2c24').rect(115, 66, 3, 6, '#3a2c24');
    c.poly([[48, 56], [66, 53], [82, 57], [98, 54], [118, 56], [118, 60], [48, 60]], '#5a6a9a');
    save(c, 's2');
  }
  // 3. lui che dorme con la fascia, e sopra il sogno: un mare calmo con una barca
  {
    const c = new C(W, H); camera(c);
    c.rect(52, 40, 62, 16, '#5a4a6a').rect(52, 40, 62, 2, '#6e5c80');
    c.rect(48, 54, 70, 10, '#d8dce8').rect(48, 66, 3, 6, '#3a2c24').rect(115, 66, 3, 6, '#3a2c24');
    c.ell(66, 53, 11, 5, '#f2f2f8');
    c.ell(68, 50, 6, 6, '#d8ac8c').rect(62, 44, 12, 3, '#4b3a30').rect(62, 47, 2, 3, '#4b3a30');
    c.rect(62, 48, 12, 3, VELO).rect(62, 48, 12, 1, VELO2).arc(68, 53, 2.5, 1.5, .3, Math.PI - .3, '#8a5a48');
    c.poly([[72, 54], [86, 51], [100, 53], [114, 52], [118, 56], [118, 66], [72, 66], [70, 58]], '#4a5a8a').line(84, 56, 96, 60, '#3e4c78').line(100, 55, 108, 62, '#3e4c78');
    c.ell(76, 38, 1.6, 1.6, '#f2f2f8').ell(82, 32, 2.6, 2.4, '#f2f2f8');
    for (const [x, y, rx, ry] of [[100, 18, 18, 10], [82, 20, 12, 8], [118, 20, 12, 8], [96, 10, 14, 8], [110, 12, 10, 7]]) c.ell(x, y, rx, ry, '#f2f2f8');
    for (let y = 16; y < 26; y++) for (let x = 76; x < 128; x++) { const p = c.get(x, y); if (p[0] === 242 && p[1] === 242) c.set(x, y, y < 18 ? '#8ac0e0' : '#4a8ac8'); }
    c.poly([[96, 19], [106, 19], [104, 22], [98, 22]], '#8a5a3c').rect(100, 13, 1, 6, '#5a4030').poly([[101, 13], [101, 18], [105, 18]], '#ffffff');
    c.ell(114, 9, 2.2, 2.2, '#ffe9a3');
    save(c, 's3');
  }
  // 4. tutta la famiglia sul divano, con la fascia, e anche il gatto
  {
    const c = new C(W, H); grad(c, '#3e2c3c', '#241a28', 0, 74); grad(c, '#5a3f36', '#4a332c', 74, 90);
    c.rect(8, 12, 14, 18, '#e8c86a').rect(10, 30, 10, 2, '#b89a4a').rect(14, 32, 2, 30, '#6a5040');
    c.rect(124, 10, 22, 16, '#6a5040').rect(126, 12, 18, 12, '#8ac0a0').rect(126, 20, 18, 4, '#5a8a6a');
    c.rect(24, 40, 112, 20, '#a8504a').rect(24, 40, 112, 2, '#c06258');
    fig(c, { ...P.uomo, coat: '#7c8fa8' }, 36, 24, true, 34);
    fig(c, P.donna, 64, 24, true, 34);
    fig(c, { ...P.bimbo, hs: 'short', coat: '#4fa3c8' }, 92, 24, true, 36);
    c.rect(20, 58, 120, 14, '#c8604f').rect(20, 58, 120, 2, '#d8735f').rect(14, 46, 12, 26, '#b05548').rect(134, 46, 12, 26, '#b05548').rect(14, 46, 12, 2, '#c8665a').rect(134, 46, 12, 2, '#c8665a');
    c.rect(22, 72, 3, 4, '#3a2620').rect(135, 72, 3, 4, '#3a2620');
    c.ell(140, 42, 6, 4, '#d0904a').ell(145, 37, 3.5, 3, '#d0904a').set(143, 34, '#d0904a').set(147, 34, '#d0904a').rect(143, 36, 5, 1, VELO).line(134, 42, 131, 37, '#d0904a');
    save(c, 's4');
  }
  // 5. la scatola: ANDRELLINE (la scritta la mette il gioco), la fascia che esce, il bollino
  {
    const c = new C(W, H);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const d = Math.hypot((x - 80) / 1.6, y - 45) / 60; c.set(x, y, d > bayer(x, y) * .8 + .3 ? '#d8743a' : '#f0c060'); }
    for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; c.line(80 + Math.cos(a) * 20, 45 + Math.sin(a) * 14, 80 + Math.cos(a) * 110, 45 + Math.sin(a) * 75, '#f6d27a'); }
    c.poly([[52, 30], [64, 22], [116, 22], [104, 30]], '#4a3fa0').poly([[104, 30], [116, 22], [116, 64], [104, 72]], '#1c1650').rect(52, 30, 52, 42, '#2c2470');
    c.frame(54, 32, 48, 38, VELO2).rect(56, 40, 44, 12, '#f2eefa');
    c.arc(78, 60, 8, 3, .2, Math.PI - .2, '#f2eefa');
    for (let i = 0; i < 5; i++) c.line(78 + Math.cos(Math.PI * (.25 + i * .125)) * 8, 60 + Math.sin(Math.PI * (.25 + i * .125)) * 3, 78 + Math.cos(Math.PI * (.25 + i * .125)) * 10, 60 + Math.sin(Math.PI * (.25 + i * .125)) * 3 + 2, '#f2eefa');
    c.line(86, 25, 90, 14, VELO, 3).line(90, 14, 102, 8, VELO, 3).line(102, 8, 116, 12, VELO, 3).line(89, 15, 101, 9, VELO2).line(103, 8, 114, 11, VELO2);
    c.ell(130, 30, 13, 13, '#e8a020').ell(130, 30, 11.5, 11.5, '#ffe14a');
    for (const [x, y] of [[40, 20], [122, 60], [30, 64], [140, 72], [60, 12]]) c.rect(x - 2, y, 5, 1, '#ffffff').rect(x, y - 2, 1, 5, '#ffffff');
    save(c, 's5');
  }
}
