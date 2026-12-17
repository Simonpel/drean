// Genera TUTTA la grafica di DREAN in assets/. Uso: node tools/gen_art.mjs
import fs from 'node:fs';
import { C, mul, mix, rng, bayer } from './canvas.mjs';
import { enemies } from './art_enemies.mjs';
import { props } from './art_props.mjs';
import { props2, skyline } from './art_props2.mjs';
import { clinica } from './art_clinica.mjs';
import { spot } from './art_spot.mjs';
import { bosses } from './art_boss.mjs';

const OUT = new URL('../assets/', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1').replaceAll('%20', ' ');
for (const d of ['chars', 'faces', 'enemies', 'props', 'tiles']) fs.mkdirSync(OUT + d, { recursive: true });
const OL = '#12101c';

// ------------------------------------------------------------------ FONT 5x7
const F = `0000000000 00005F0000 0007000700 147F147F14 242A7F2A12 2313086462 3649562050 0008070300 001C224100 0041221C00 2A1C7F1C2A 08083E0808 0080703000 0808080808 0000606000 2010080402
3E5149453E 00427F4000 7249494946 2141494D33 1814127F10 2745454539 3C4A494931 4121110907 3649494936 464949291E 0000140000 0040340000 0008142241 1414141414 0041221408 0201590906
3E415D594E 7C1211127C 7F49494936 3E41414122 7F4141413E 7F49494941 7F09090901 3E41415173 7F0808087F 00417F4100 2040413F01 7F08142241 7F40404040 7F021C027F 7F0408107F 3E4141413E
7F09090906 3E4151215E 7F09192946 2649494932 03017F0103 3F4040403F 1F2040201F 3F4038403F 6314081463 0304780403 6159494D43 007F414141 0204081020 004141417F 0402010204 4040404040
0003070800 2054547840 7F28444438 3844444428 384444287F 3854545418 00087E0902 18A4A49C78 7F08040478 00447D4000 2040403D00 7F10284400 00417F4000 7C04780478 7C08040478 3844444438
FC18242418 18242418FC 7C08040408 4854545424 04043F4424 3C4040207C 1C2040201C 3C4030403C 4428102844 4C9090907C 4464544C44 0008364100 0000770000 0041360800 0201020402`.split(/\s+/);
{
  const extra = 'àèéìòùÀÈÉÌÒÙ’“”…—·♥►▼◄«»°▲■○●';
  const img = new C(16 * 8, 12 * 8);
  const chars = []; for (let i = 32; i < 127; i++) chars.push(String.fromCharCode(i)); chars.push(...extra);
  const W = '#ffffff', widths = [];
  const base = { à: 'a', è: 'e', é: 'e', ì: 'ı', ò: 'o', ù: 'u', À: 'A', È: 'E', É: 'E', Ì: 'I', Ò: 'O', Ù: 'U' };
  const draw = (i, hex) => { const x = (i % 16) * 8, y = Math.floor(i / 16) * 12 + 3; for (let c = 0; c < 5; c++) { const b = parseInt(hex.slice(c * 2, c * 2 + 2), 16); for (let r = 0; r < 8; r++) if (b >> r & 1) img.set(x + c, y + r, W); } };
  chars.forEach((ch, i) => {
    const x = (i % 16) * 8, y = Math.floor(i / 16) * 12;
    if (i < 95) draw(i, F[i]);
    else if (base[ch]) {
      draw(i, base[ch] === 'ı' ? '00447C4000' : F[base[ch].charCodeAt(0) - 32]);
      const up = ch === ch.toUpperCase(), yy = y + (up ? 0 : 2);
      const ac = 'é É'.includes(ch) ? [[3, 0], [2, 1]] : [[1, 0], [2, 1]];
      ac.forEach(([a, b]) => img.set(x + a, yy + b, W));
    } else {
      const P = {
        '’': [[2, 3], [2, 4], [1, 5]], '“': [[0, 4], [0, 3], [1, 3], [3, 4], [3, 3], [4, 3]], '”': [[1, 3], [1, 4], [0, 4], [4, 3], [4, 4], [3, 4]], '…': [[0, 9], [2, 9], [4, 9]], '·': [[2, 6]],
      }[ch];
      if (P) P.forEach(([a, b]) => img.set(x + a, y + b, W));
      else if (ch === '—') img.rect(x, y + 6, 7, 1, W);
      else if (ch === '♥') img.poly([[x, y + 4], [x + 1, y + 3], [x + 3, y + 5], [x + 5, y + 3], [x + 7, y + 5], [x + 3.5, y + 10]], W);
      else if (ch === '►') img.poly([[x, y + 2], [x + 5, y + 6.5], [x, y + 11]], W);
      else if (ch === '◄') img.poly([[x + 5, y + 2], [x, y + 6.5], [x + 5, y + 11]], W);
      else if (ch === '▼') img.poly([[x, y + 5], [x + 7, y + 5], [x + 3.5, y + 9]], W);
      else if (ch === '▲') img.poly([[x, y + 9], [x + 7, y + 9], [x + 3.5, y + 4]], W);
      else if (ch === '«') img.line(x + 2, y + 4, x, y + 6, W).line(x, y + 6, x + 2, y + 8, W).line(x + 5, y + 4, x + 3, y + 6, W).line(x + 3, y + 6, x + 5, y + 8, W);
      else if (ch === '»') img.line(x, y + 4, x + 2, y + 6, W).line(x + 2, y + 6, x, y + 8, W).line(x + 3, y + 4, x + 5, y + 6, W).line(x + 5, y + 6, x + 3, y + 8, W);
      else if (ch === '°') img.frame(x, y + 3, 3, 3, W);
      else if (ch === '■') img.rect(x, y + 4, 6, 6, W);
      else if (ch === '○') img.ring(x + 3.5, y + 6.5, 3.5, 3.5, 1.2, W);
      else if (ch === '●') img.ell(x + 3.5, y + 6.5, 3.5, 3.5, W);
    }
  });
  // spaziatura proporzionale: sposta ogni glifo a sinistra e ne misura la larghezza
  chars.forEach((ch, i) => {
    const x = (i % 16) * 8, y = Math.floor(i / 16) * 12; let a = 8, b = -1;
    for (let j = 0; j < 12; j++) for (let k = 0; k < 8; k++) if (img.get(x + k, y + j)[3]) { a = Math.min(a, k); b = Math.max(b, k); }
    if (b < 0) { widths.push(4); return; }
    if (ch >= '0' && ch <= '9') { widths.push(6); return; }
    const g = new C(8, 12); for (let j = 0; j < 12; j++) for (let k = a; k <= b; k++) g.set(k - a, j, img.get(x + k, y + j));
    for (let j = 0; j < 12; j++) for (let k = 0; k < 8; k++) img.d.set(g.get(k, j), ((y + j) * img.w + x + k) * 4);
    widths.push(b - a + 2);
  });
  img.save(OUT + 'font.png');
  fs.writeFileSync(OUT + 'font.json', JSON.stringify({ chars: chars.join(''), widths }));
}

// ------------------------------------------------------------------ PERSONAGGI
const P = {
  ivo: { tratti: { head: 'lunga', giro: 2, naso: 'lungo', bocca: 6, angoli: -1, neo: false, sp: 0, oh: 0 }, skin: '#d9b9a4', hair: '#23202c', hs: 'messy', coat: '#5b6070', shirt: '#cfd2d8', tie: '#8c2f45', pants: '#474b59', eyes: 'tired', mouth: 'flat' },
  brace: { tratti: { head: 'squadra', giro: 2, naso: 'dritto', bocca: 6, angoli: 1, collo: 'tondo' }, skin: '#b9805e', hair: '#e8e2d6', hs: 'under', coat: '#d8622b', long: 1, shirt: '#2a2430', pants: '#2f2b3a', shoes: '#b9805e', hands: '#e6dcc8', eyes: 'sharp', mouth: 'smirk' },
  quiete: { corpo: ['alto'], tratti: { head: 'ovale', giro: 0, naso: 'punta', bocca: 6, collo: 'dolcevita', neo: false }, skin: '#e8d3c6', hair: '#b9bfcf', hs: 'bob', coat: '#cfc3e6', shirt: '#f2eefa', pants: '#b4a6d2', eyes: 'calm', mouth: 'smile', brooch: '#7a5fd0' },
  dario: { corpo: ['magro'], tratti: { head: 'tonda', giro: -2, naso: 'largo', bocca: 7 }, skin: '#d8a98a', hair: '#6a4630', hs: 'short', coat: '#6f8d63', shirt: '#d9d2b5', tie: '#b98b34', pants: '#5a4e40', eyes: 'worried', mouth: 'flat', glasses: 1 },
  nives: { corpo: ['basso', 'largo'], skin: '#c99c7e', hair: '#d6d6dc', hs: 'bun', coat: '#3d6fa0', shirt: '#86a7c8', pants: '#2f537a', eyes: 'old', mouth: 'smile' },
  lucilla: { corpo: ['magro'], skin: '#f0c9b0', hair: '#e7c766', hs: 'bob', coat: '#2fa39b', shirt: '#ffffff', pants: '#23736e', eyes: 'wide', mouth: 'grin' },
  fermo: { corpo: ['magro', 'alto'], tratti: { head: 'squadra', giro: 0, naso: 'dritto', bocca: 6, angoli: -1 }, skin: '#cba48d', hair: '#151419', hs: 'slick', coat: '#22212b', shirt: '#e9e9ee', tie: '#111118', pants: '#1b1a22', eyes: 'sharp', mouth: 'flat', mustache: 1 },
  olmo: { corpo: ['largo', 'basso'], tratti: { head: 'tonda', giro: 1, naso: 'largo', angoli: -1, collo: 'tondo' }, skin: '#d9ae92', hair: '#c9c4bb', hs: 'bald', coat: '#8c6a3f', shirt: '#e0d6bb', pants: '#5c5548', eyes: 'old', mouth: 'flat', beard: 1 },
  clara: { corpo: ['largo'], skin: '#f0cfb8', hair: '#7a3b2a', hs: 'bun', coat: '#c8403f', shirt: '#ffffff', pants: '#c8403f', skirt: 1, eyes: 'wide', mouth: 'grin', apron: 1 },
  bruna: { corpo: ['largo'], tratti: { head: 'squadra', giro: -1, naso: 'largo', bocca: 7, angoli: 0, collo: 'dolcevita' }, skin: '#a9775a', hair: '#8f8b92', hs: 'cap', hat: '#1f3352', coat: '#2c4a73', shirt: '#d8cfc0', pants: '#26344d', long: 1, eyes: 'tired', mouth: 'flat' },
  zeno: { corpo: ['largo'], skin: '#cf9d7d', hair: '#3a2620', hs: 'hat', hat: '#7a4a9c', coat: '#b5893a', shirt: '#f1e6cf', tie: '#7a4a9c', pants: '#5b3f6b', eyes: 'sharp', mouth: 'smirk', mustache: 1, plaid: '#8f6a28' },
  usura: { corpo: ['basso'], skin: '#d7b7b0', hair: '#4a1f3d', hs: 'bun', coat: '#5d2a52', shirt: '#d8b25e', pants: '#5d2a52', skirt: 1, eyes: 'calm', mouth: 'smirk', glasses: 1 },
  tullia: { corpo: ['magro'], tratti: { head: 'lunga', giro: 1, naso: 'dritto', bocca: 5, collo: 'tondo' }, skin: '#8f5f4a', hair: '#2a1e1c', hs: 'shaved', coat: '#e6ebef', shirt: '#cfd7de', pants: '#d5dce2', shoes: '#8f5f4a', eyes: 'sharp', mouth: 'flat', long: 1 },
  norden: { fili: 1, corpo: ['magro', 'basso'], tratti: { head: 'lunga', giro: -1, naso: 'lungo', bocca: 6, angoli: -1, collo: 'camicia' }, skin: '#dcc9ba', hair: '#efeeea', hs: 'wisps', coat: '#6b2430', shirt: '#efe5d2', pants: '#3c3640', long: 1, eyes: 'hollow', mouth: 'flat' },
  andrea: { tratti: { head: 'tonda', giro: 0, naso: 'punta', bocca: 4, angoli: 0, neo: false, sp: 1, oh: 1 }, skin: '#f3d8c8', hair: '#c88a4a', hs: 'longh', coat: '#f1eede', shirt: '#f1eede', pants: '#f1eede', skirt: 1, shoes: '#f3d8c8', eyes: 'wide', mouth: 'flat', small: 1 },
  ivo2: { tratti: { head: 'lunga', giro: 2, naso: 'lungo', bocca: 6, angoli: -1, neo: false, sp: 0, oh: 0 }, skin: '#cdb3a5', hair: '#3a3540', hs: 'longh', coat: '#8f8f86', shirt: '#8f8f86', pants: '#7e7e78', shoes: '#cdb3a5', eyes: 'tired', mouth: 'flat', beard: 1, beardc: '#3a3540' },
  dario2: { skin: '#cfa48a', hair: '#6a4630', hs: 'short', coat: '#8f8f86', shirt: '#8f8f86', pants: '#7e7e78', shoes: '#cfa48a', eyes: 'worried', mouth: 'smile', beard: 1, beardc: '#6a4630' },
  milo: { skin: '#e3b797', hair: '#6a4630', hs: 'short', coat: '#e0b040', shirt: '#e0b040', pants: '#3f5f8a', eyes: 'wide', mouth: 'smile', small: 1 },
  uomo: { skin: '#d8ac8c', hair: '#4b3a30', hs: 'short', coat: '#7c8fa8', shirt: '#e6e6df', pants: '#4f5a6b', eyes: 'calm', mouth: 'smile' },
  donna: { skin: '#c58f70', hair: '#2c1f22', hs: 'longh', coat: '#d48aa0', shirt: '#fff3ee', pants: '#86566a', skirt: 1, eyes: 'calm', mouth: 'smile' },
  bimbo: { skin: '#efc9ac', hair: '#a8552f', hs: 'spiky', coat: '#4fa3c8', shirt: '#ffffff', pants: '#c26a3a', eyes: 'wide', mouth: 'grin', small: 1 },
  vecchia: { corpo: ['basso'], skin: '#dcb9a4', hair: '#e6e2ea', hs: 'bun', coat: '#8a74a8', shirt: '#e8dff2', pants: '#6b5a86', skirt: 1, eyes: 'old', mouth: 'smile', glasses: 1 },
  vecchio: { corpo: ['basso'], skin: '#caa088', hair: '#bdbab2', hs: 'cap', hat: '#6a6355', coat: '#6f7358', shirt: '#d6cfae', pants: '#4d4a3f', eyes: 'old', mouth: 'flat', mustache: 1 },
  impiegato: { skin: '#e0bda4', hair: '#8a6238', hs: 'slick', coat: '#767b8c', shirt: '#dfe2e8', tie: '#4d6db0', pants: '#555a69', eyes: 'calm', mouth: 'flat' },
  impiegata: { corpo: ['largo'], skin: '#a87254', hair: '#1d1a20', hs: 'bun', coat: '#767b8c', shirt: '#f0e8e0', pants: '#555a69', skirt: 1, eyes: 'tired', mouth: 'flat' },
  guardia: { corpo: ['largo', 'alto'], skin: '#c79a80', hair: '#1a1a1f', hs: 'cap', hat: '#2a2d38', coat: '#343846', shirt: '#59607a', pants: '#23252f', eyes: 'hollow', mouth: 'flat' },
  infermiera: { skin: '#e8d6cc', hair: '#dfe6ea', hs: 'cap', hat: '#ffffff', coat: '#f3f6f8', shirt: '#bcd6de', pants: '#e3eaee', eyes: 'hollow', mouth: 'smile' },
  mercante: { corpo: ['largo'], skin: '#a8744f', hair: '#33221a', hs: 'hood', hat: '#8a3f3f', coat: '#8a3f3f', shirt: '#d0a24f', pants: '#4b3229', long: 1, eyes: 'sharp', mouth: 'smirk', beard: 1, beardc: '#33221a' },
  bagnante: { skin: '#e2b592', hair: '#c9a04f', hs: 'short', coat: '#d85f5f', shirt: '#ffffff', pants: '#e2b592', shoes: '#e2b592', eyes: 'calm', mouth: 'smile' },
  dormiente: { skin: '#cdb3a5', hair: '#57505a', hs: 'longh', coat: '#8f8f86', shirt: '#8f8f86', pants: '#7e7e78', shoes: '#cdb3a5', eyes: 'closed', mouth: 'flat' },
  ricca: { corpo: ['magro', 'alto'], skin: '#f0d6c6', hair: '#f4f0e6', hs: 'bun', coat: '#1e1b26', shirt: '#e8c86a', pants: '#1e1b26', skirt: 1, eyes: 'calm', mouth: 'flat', brooch: '#e8c86a' },
  // il papà della stanza sette (prologo), trentun anni prima: nessuno lo chiama per nome
  papa: { tratti: { head: 'squadra', giro: -2, naso: 'lungo', bocca: 7, angoli: -1 }, skin: '#e0c2aa', hair: '#3a2a24', hs: 'slick', coat: '#2e3148', shirt: '#e8e4dc', tie: '#6b2430', loose: 1, pants: '#262838', eyes: 'tired', mouth: 'flat', stubble: 1 },
};

function body(p, dir, fr, raw = false) {
  const c = new C(16, 24), dk = mul(p.coat, .72), sh = p.shoes || '#1d1a22', hand = p.hands || p.skin, hy = p.small ? 4 : 0, hb = p.small ? 0 : 0;
  const up = fr ? 1 : 0, t0 = 11 + hy - up, bot = 23;
  const legTop = p.small ? 19 : 18;
  // gambe
  if (dir === 'side') {
    if (fr === 0) { c.rect(6, legTop, 4, bot - legTop, p.pants); c.rect(6, bot - 1, 5, 1, sh); }
    else if (fr === 1) { c.rect(4, legTop, 3, bot - legTop, mul(p.pants, .75)); c.rect(9, legTop, 3, bot - legTop - 1, p.pants); c.rect(4, bot - 1, 3, 1, sh); c.rect(9, bot - 2, 4, 1, sh); }
    else { c.rect(5, legTop, 3, bot - legTop - 1, mul(p.pants, .75)); c.rect(8, legTop, 3, bot - legTop, p.pants); c.rect(4, bot - 2, 3, 1, sh); c.rect(8, bot - 1, 4, 1, sh); }
  } else {
    const l = fr === 1 ? 1 : 0, r = fr === 2 ? 1 : 0;
    c.rect(5, legTop, 3, bot - legTop - l, p.pants); c.rect(8, legTop, 3, bot - legTop - r, mul(p.pants, .86));
    c.rect(5, bot - 1 - l, 3, 1, sh); c.rect(8, bot - 1 - r, 3, 1, sh);
  }
  if (p.skirt) c.poly([[5, 15 + hy / 2], [11, 15 + hy / 2], [13, 21], [3, 21]], p.pants);
  // busto
  const h = 18 - 11 - (p.small ? 2 : 0), th = p.long ? h + 3 : h;
  if (dir === 'side') {
    c.rect(5, t0, 6, th + up, p.coat); c.rect(9, t0, 2, th + up, dk);
    const ax = fr === 1 ? 8 : fr === 2 ? 6 : 7; c.rect(ax, t0 + 1, 2, h - 2, mul(p.coat, .84)); c.rect(ax, t0 + h - 1, 2, 1, hand);
    if (p.bandage) c.rect(ax, t0 + h - 2, 2, 1, hand);
    if (p.untucked) c.rect(5, t0 + th + up, 3, 1, mul(p.shirt, .9));
  } else {
    c.rect(4, t0, 8, th + up, p.coat); c.rect(10, t0, 2, th + up, dk);
    if (p.plaid) for (let y = t0; y < t0 + th; y += 3) c.rect(4, y, 8, 1, p.plaid);
    c.rect(3, t0 + 1, 2, h - 2, p.coat); c.rect(11, t0 + 1, 2, h - 2, dk);
    c.rect(3, t0 + h - 1 - (fr === 1 ? 1 : 0), 2, 1, hand); c.rect(11, t0 + h - 1 - (fr === 2 ? 1 : 0), 2, 1, hand);
    if (dir === 'down') {
      if (p.loose) { c.poly([[5, t0], [11, t0], [8, t0 + 5]], p.shirt); c.set(5, t0, mul(p.shirt, .82)).set(10, t0, mul(p.shirt, .82)); }
      else { c.poly([[6, t0], [10, t0], [8, t0 + 4]], p.shirt); c.set(7, t0, p.shirt).set(8, t0, p.shirt); }
      if (p.tie && p.loose) c.rect(8, t0 + 2, 2, 1, p.tie).rect(8, t0 + 3, 1, 3, p.tie).rect(9, t0 + 3, 1, 2, mul(p.tie, .8));
      else if (p.tie) c.rect(7, t0 + 1, 2, 1, p.tie).rect(7, t0 + 2, 1, 3, p.tie).rect(8, t0 + 2, 1, 4, mul(p.tie, .8));
      if (p.untucked) c.rect(6, t0 + th + up, 4, 1, mul(p.shirt, .9));
      if (p.bandage) c.rect(3, t0 + h - 2, 2, 1, hand).rect(11, t0 + h - 2, 2, 1, hand);
      if (p.apron) c.rect(6, t0 + 3, 4, th, '#ffffff');
      if (p.brooch) c.set(10, t0 + 2, p.brooch);
      if (p.long) c.rect(8, t0 + 4, 1, th - 4, dk);
    }
  }
  // testa
  const y = 3 + hy - up + (p.small ? 0 : 0);
  c.rect(4, y, 8, 8, p.skin); for (const [a, b] of [[4, y], [11, y], [4, y + 7], [11, y + 7]]) c.set(a, b, '#00000000');
  const H = p.hair, hd = mul(H, .72), sk = mul(p.skin, .82);
  if (dir === 'down') {
    const ey = y + 4;
    if (p.eyes === 'closed') { c.rect(5, ey + 1, 2, 1, OL).rect(9, ey + 1, 2, 1, OL); }
    else { c.rect(6, ey, 1, 2, OL).rect(9, ey, 1, 2, OL); if (p.eyes === 'tired' || p.eyes === 'hollow') c.rect(6, ey + 2, 1, 1, mul(p.skin, .62)).rect(9, ey + 2, 1, 1, mul(p.skin, .62)); }
    if (p.glasses) c.rect(5, ey, 1, 2, '#e8f0ff').rect(10, ey, 1, 2, '#e8f0ff').rect(7, ey, 2, 1, '#333344');
    c.rect(11, y + 2, 1, 4, sk);
    if (p.mustache) c.rect(6, y + 6, 4, 1, hd);
    if (p.beard) c.rect(5, y + 6, 6, 2, p.beardc || H).rect(4, y + 5, 1, 2, p.beardc || H).rect(11, y + 5, 1, 2, p.beardc || H);
    if (p.stubble) { const sb = mix(p.skin, H, .42); c.set(5, y + 6, sb).set(7, y + 7, sb).set(8, y + 7, sb).set(10, y + 6, sb).set(4, y + 5, sb).set(11, y + 5, sb); }
  } else if (dir === 'side') {
    if (p.stubble) { const sb = mix(p.skin, H, .42); c.set(9, y + 6, sb).set(10, y + 7, sb).set(8, y + 7, sb); }
    c.rect(10, y + 4, 1, 2, OL); if (p.eyes === 'tired') c.set(10, y + 6, mul(p.skin, .62)); c.set(12, y + 5, p.skin);
    if (p.glasses) c.frame(9, y + 3, 3, 3, '#e8f0ff');
    if (p.mustache) c.rect(10, y + 6, 2, 1, hd);
    if (p.beard) c.rect(8, y + 6, 4, 2, p.beardc || H);
  }
  const back = dir === 'up', side = dir === 'side';
  const cap = (yy, hh) => c.rect(5, yy - 1, 6, 1, H).rect(4, yy, 8, hh, H);
  switch (p.hs) {
    case 'bald': if (back) c.rect(4, y + 4, 8, 3, H); else if (side) c.rect(4, y + 3, 3, 3, H); else c.rect(3, y + 3, 1, 3, H).rect(12, y + 3, 1, 3, H); break;
    // rasata a zero (Tullia): si vede la pelle, i capelli sono solo un'ombra
    case 'shaved': { const rz = mix(p.skin, H, .3); c.rect(5, y - 1, 6, 1, rz).rect(4, y, 8, back ? 5 : 2, rz); if (!back) c.set(6, y, mix(p.skin, '#ffffff', .25)); break; }
    case 'wisps': if (back) c.rect(4, y + 2, 8, 4, H); else c.rect(3, y + 2, 2, 4, H).rect(11, y + 2, 2, 4, H); c.set(6, y - 1, H).set(9, y - 1, H); break;
    case 'cap': c.rect(4, y - 1, 8, 4, p.hat).rect(5, y - 2, 6, 1, p.hat); if (!back) c.rect(side ? 8 : 4, y + 2, side ? 6 : 8, 1, mul(p.hat, .6)); if (back) c.rect(4, y + 3, 8, 3, H); break;
    case 'hat': c.rect(5, y - 3, 6, 4, p.hat).rect(5, y - 1, 6, 1, mul(p.hat, .5)).rect(2, y + 1, 12, 1, p.hat); if (back) c.rect(4, y + 2, 8, 4, H); else if (side) c.rect(4, y + 2, 3, 4, H); break;
    case 'hood': c.rect(4, y - 1, 8, 2, p.hat).rect(3, y, 2, 8, p.hat); if (!side) c.rect(11, y, 2, 8, p.hat); if (back) c.rect(3, y - 1, 10, 9, p.hat); break;
    default:
      if (back) { cap(y, 6); c.rect(4, y + 4, 8, 2, hd); }
      else if (side) { cap(y, 2); c.rect(4, y, 4, 6, H); c.rect(4, y + 4, 2, 2, hd); }
      else { cap(y, 2); c.set(4, y + 2, H).set(11, y + 2, hd).set(4, y + 3, H); }
      if (p.hs === 'messy') { c.set(5, y - 2, H).set(8, y - 2, H).set(10, y - 2, H).set(12, y, H).set(3, y + 1, H); if (dir === 'down') c.set(6, y + 2, H).set(7, y + 2, H).set(9, y + 2, H); }
      if (p.hs === 'spiky') { for (const x of [4, 6, 8, 10]) c.set(x, y - 2, H).set(x + 1, y - 3, H); }
      if (p.hs === 'bun') c.ell(side ? 4.5 : 8, y - 2 + (side ? 3 : 0), 2.5, 2, H);
      if (p.hs === 'bob') { if (back) c.rect(3, y + 1, 10, 7, H); else if (side) c.rect(3, y + 1, 5, 7, H); else c.rect(3, y + 1, 2, 7, H).rect(11, y + 1, 2, 7, hd).rect(5, y + 2, 4, 1, H); }
      if (p.hs === 'longh') { if (back) c.rect(3, y + 1, 10, 11, H).rect(9, y + 2, 2, 9, hd); else if (side) c.rect(3, y + 1, 4, 11, H); else c.rect(3, y + 1, 2, 10, H).rect(11, y + 1, 2, 10, hd); }
      if (p.hs === 'under') { c.rect(6, y - 2, 6, 2, H).rect(10, y, 3, 3, H); if (!back && !side) c.rect(8, y + 2, 4, 1, H); }
      if (p.hs === 'slick') c.rect(5, y, 5, 1, mul(H, 1.9));
  }
  corpo(c, p, dir, t0, legTop);
  return raw ? c : c.finish(OL);
}
// (12/12) Corporatura: prima tutti i corpi avevano la stessa sagoma (cambiavano solo i colori).
// Si lavora sui pixel già disegnati, prima del contorno: 'largo' allarga il busto di 2 (di 1 di profilo), 'magro' lo stringe di 1,
// 'basso' abbassa testa e busto di 1 (i vecchi), 'alto' allunga le gambe di 1.
function corpo(c, p, dir, t0, legTop) {
  const k = p.corpo || [], W = c.w, d = c.d, riga = y => d.slice(y * W * 4, (y + 1) * W * 4), metti = (y, rr) => d.set(rr, y * W * 4);
  const px = (rr, x) => x < 0 || x >= W ? [0, 0, 0, 0] : rr.slice(x * 4, x * 4 + 4);
  const rifai = (y, fn) => { const o = riga(y), n = new Uint8Array(W * 4); for (let x = 0; x < W; x++) n.set(px(o, fn(x)), x * 4); metti(y, n); };
  if (k.includes('largo')) for (let y = t0; y < legTop; y++) rifai(y, dir === 'side' ? x => (x <= 6 ? x + 1 : x) : x => (x <= 6 ? x + 1 : x >= 9 ? x - 1 : x));
  if (k.includes('magro') && dir !== 'side') for (let y = t0; y < legTop; y++) rifai(y, x => (x <= 7 ? x - 1 : x));
  if (k.includes('basso') && !p.small) { for (let y = legTop - 1; y >= 1; y--) metti(y, riga(y - 1)); metti(0, new Uint8Array(W * 4)); }
  if (k.includes('alto') && p.hs !== 'hat') for (let y = 1; y <= legTop; y++) metti(y - 1, riga(y));
}
function sheet(p) {
  const s = new C(48, 72);
  ['down', 'side', 'up'].forEach((d, j) => [0, 1, 2].forEach(f => s.blit(body(p, d, f), f * 16, j * 24)));
  return s;
}

// (12/12) Ogni volto ha caratteri suoi, presi dal nome (sempre uguali) o fissati a mano in p.tratti:
// testa ovale / tonda / lunga / squadrata, viso girato di 1-2 pixel, naso, bocca larga 4-8 con gli angoli in giù o storta,
// colletto (V, camicia, girocollo, dolcevita), un neo. Prima erano tutti lo stesso modello con capelli e colori diversi.
function tratti(k, p) {
  let h = 7; for (const ch of k) h = (h * 131 + ch.charCodeAt(0)) >>> 0;
  const pick = (a, sh) => a[(h >>> sh) % a.length];
  return { head: pick(['ovale', 'tonda', 'lunga', 'squadra'], 0), giro: pick([0, 2, -2, 1, -1], 3), naso: pick(['dritto', 'largo', 'lungo', 'punta'], 7),
    bocca: pick([8, 6, 7, 5], 11), angoli: pick([0, 0, 1, -1], 14), collo: p.tie ? 'camicia' : pick(['v', 'tondo', 'camicia', 'dolcevita'], 17), neo: (h >>> 20) % 5 === 0, sp: pick([0, 1, 0, -1], 23), oh: pick([0, 0, 1, -1], 26), ...(p.tratti || {}) };
}
function face(p, k = '') {
  const c = new C(56, 56), sk = p.skin, sd = mul(sk, .8), H = p.hair, hd = mul(H, .7), hl = mul(H, 1.3), cx = 28, sm = p.small ? 2 : 0;
  const tr = tratti(k, p), g = tr.giro, hc = cx + Math.trunc(g / 2);
  const [rx, ry] = { ovale: [13.5, 16], tonda: [14.5, 15], lunga: [12.5, 17], squadra: [13.5, 16] }[tr.head];
  const cd = mul(p.coat, .75);
  if (p.hs === 'longh' || p.hs === 'bob') c.ell(cx, 27, 18, 18, hd).rect(11, 26, 34, p.hs === 'bob' ? 14 : 30, hd);
  if (p.hs === 'bun') c.ell(cx, 5, 8, 6, hd);
  c.poly([[6, 56], [9, 47], [20, 42], [36, 42], [47, 47], [50, 56]], p.coat); c.poly([[36, 42], [47, 47], [50, 56], [40, 56]], cd);
  if (p.plaid) for (let y = 44; y < 56; y += 4) for (let x = 8; x < 48; x++) if (c.get(x, y)[3]) c.set(x, y, p.plaid);
  if (p.loose) { c.poly([[18, 42], [38, 42], [29, 56]], p.shirt); c.poly([[18, 42], [23, 42], [21, 47]], mul(p.shirt, .85)).poly([[33, 42], [38, 42], [36, 47]], mul(p.shirt, .85)); }
  else if (tr.collo === 'tondo') c.ell(28, 43, 7, 2.5, mix(p.coat, '#ffffff', .18));
  else if (tr.collo === 'dolcevita') c.rect(21, 39, 14, 8, mix(p.coat, '#ffffff', .12)).line(22, 42, 33, 42, mul(p.coat, .85)).line(22, 45, 33, 45, mul(p.coat, .85));
  else c.poly([[21, 42], [35, 42], [28, 55]], p.shirt);
  if (tr.collo === 'dolcevita' && !p.loose) c.rect(23, 37, 10, 2, sd);
  else if (tr.collo === 'tondo' && !p.loose) c.rect(23, 37, 10, 6, sd);
  else c.rect(23, 37, 10, 7, sd).poly([[23, 43], [33, 43], [28, 48]], sd);
  if (tr.collo === 'camicia' && !p.loose) { const ls = mul(p.shirt, .78); c.poly([[20, 42], [27, 42], [24, 47]], p.shirt).poly([[29, 42], [36, 42], [32, 47]], p.shirt).line(20, 42, 24, 47, ls).line(36, 42, 32, 47, ls); }
  if (p.tie && p.loose) c.poly([[28, 50], [32, 49], [34, 56], [28, 56]], p.tie).poly([[28, 50], [32, 49], [31, 52], [29, 52]], mul(p.tie, .75));
  else if (p.tie) c.poly([[26, 47], [30, 47], [31, 56], [25, 56]], p.tie);
  if (p.brooch) c.ell(41, 50, 2.5, 2.5, p.brooch);
  // l'orecchio dalla parte verso cui si gira il viso si vede meno
  c.ell(hc - rx + 1 + sm, 27, g < 0 ? 2 : 3, 4, sd).ell(hc + rx - 1 - sm, 27, g > 0 ? 2 : 3, 4, sd);
  c.ell(hc, 25, rx - sm, ry - sm, sk);
  if (tr.head === 'squadra') c.rect(hc - rx + 3 + sm, 31, 2 * rx - 6 - 2 * sm, 8 - sm, sk);
  // ombra a due toni con una sola fila a scacchi sul bordo (il retino su tutta la guancia sembrava sporco)
  const skR = parseInt(sk.slice(1, 3), 16);
  for (let y = 6; y < 45; y++) for (let x = 12; x < 45; x++) { const t = ((x - hc) / rx) * .7 + ((y - 25) / ry) * .5; if (c.get(x, y)[0] === skR && (t > .5 || (t > .44 && (x + y) % 2 === 0))) c.set(x, y, sd); }
  // occhi
  const ey = 26 + sm + tr.oh, ex = [21 + g - tr.sp, 33 + g + tr.sp], dark = mul(sk, .55), W = '#f5f2ee', I = p.iris || mix(H, '#203040', .5);
  ex.forEach((x, k) => {
    const m = k ? 1 : -1;
    if (p.eyes === 'closed') c.arc(x + .5, ey - 1, 3, 2, 0, Math.PI, OL);
    else if (p.eyes === 'hollow') { c.ell(x + .5, ey, 4, 3.5, dark); c.rect(x - 1, ey - 1, 4, 2, W).rect(x, ey - 1, 2, 2, OL); }
    else if (p.eyes === 'tired') { c.rect(x - 2, ey - 1, 6, 3, W).rect(x, ey - 1, 3, 3, I).set(x + 1, ey, OL); c.rect(x - 2, ey - 2, 6, 2, OL).rect(x - 2, ey - 3, 6, 1, sd); c.rect(x - 2, ey + 3, 5, 1, dark).rect(x - 1, ey + 4, 4, 1, sd); }
    else if (p.eyes === 'sharp') { c.poly([[x - 3, ey], [x + 3, ey - 2], [x + 4, ey + 1], [x - 1, ey + 3]], W); c.rect(x, ey - 1, 2, 3, I).set(x + 1, ey, OL); c.line(x - 3, ey - 1 + (k ? -2 : 0) + 1, x + 4, ey - 2 + (k ? 0 : 0), OL); c.line(x - 3 * m * -1 - 3, ey - 5, x + 3, ey - 5, hd); }
    else if (p.eyes === 'wide') { c.ell(x + .5, ey, 3.5, 4, W); c.ell(x + .5, ey, 2, 2.6, I).rect(x, ey - 1, 2, 2, OL).set(x, ey - 2, W); c.arc(x + .5, ey, 3.5, 4, Math.PI, 2 * Math.PI, OL); }
    else if (p.eyes === 'old') { c.rect(x - 2, ey, 5, 2, W).rect(x, ey, 2, 2, I); c.line(x - 3, ey - 1, x + 3, ey - 1, OL); c.line(x - 2, ey + 3, x + 2, ey + 3, sd).set(x + 4 * m, ey - 1, dark).set(x + 5 * m, ey + 1, dark); }
    else if (p.eyes === 'worried') { c.ell(x + .5, ey, 3, 2.6, W); c.rect(x, ey - 1, 2, 3, I).set(x, ey, OL); c.line(x - 3, ey - 5 + (k ? 0 : 2), x + 3, ey - 5 + (k ? 2 : 0), hd); }
    else { c.rect(x - 2, ey, 6, 2, W).rect(x, ey, 2, 2, I); c.line(x - 3, ey - 1, x + 3, ey - 1, OL); c.line(x - 3, ey - 5, x + 3, ey - 5, hd); }
    if (['tired', 'old', 'wide', 'hollow'].includes(p.eyes)) c.line(x - 2, ey - 6, x + 3, ey - 6 + (k ? 1 : 0), hd);
  });
  const nx = 29 + g;
  if (tr.naso === 'largo') c.line(nx, ey + 3, nx, ey + 5, sd).line(nx - 3, ey + 6, nx + 2, ey + 6, dark).set(nx - 3, ey + 5, sd).set(nx + 2, ey + 5, sd);
  else if (tr.naso === 'lungo') c.line(nx, ey + 1, nx + 1, ey + 7, sd).line(nx - 1, ey + 7, nx + 1, ey + 7, dark);
  else if (tr.naso === 'punta') c.set(nx, ey + 5, sd).line(nx - 1, ey + 6, nx + 1, ey + 6, dark);
  else c.line(nx, ey + 2, nx + 1, ey + 6, sd).line(nx - 2, ey + 6, nx + 1, ey + 6, dark);
  if (p.stubble) { const sb = mix(sk, H, .38); for (let y = 31; y < 42; y++) for (let x = 16; x < 41; x++) { const ins = ((x - hc) / rx) ** 2 + ((y - 25) / ry) ** 2 < .97; if (ins && (y > 35 || Math.abs(x - hc) > 8) && (x * 7 + y * 13) % 5 < 2 && !(y >= 36 && y <= 38 && Math.abs(x - cx - g) < 6)) c.set(x, y, sb); } }
  const my = 37;
  const hx = hc - cx, mx = cx + g;
  if (p.beard) { const b = p.beardc || H; c.poly([[15, 28], [18, 33], [24, 35], [32, 35], [38, 33], [41, 28], [40, 38], [34, 45], [22, 45], [16, 38]].map(([x, y]) => [x + hx, y]), b); c.ell(mx, 37, 4, 2, mul(b, .6)); }
  if (p.mustache) c.poly([[20, 36], [28, 33], [36, 36], [35, 37], [28, 36], [21, 37]].map(([x, y]) => [x + g, y]), hd);
  const M = mul(sk, .45);
  if (p.mouth === 'smile') c.arc(mx, my - 1, tr.bocca / 2 + 1, 2, .2, Math.PI - .2, M); else if (p.mouth === 'grin') { c.poly([[22 + g, my - 1], [34 + g, my - 1], [31 + g, my + 3], [25 + g, my + 3]], M); c.rect(23 + g, my - 1, 10, 2, '#ffffff'); }
  else if (p.mouth === 'smirk') c.line(24 + g, my + 1, 29 + g, my + 1, M).line(29 + g, my + 1, 33 + g, my - 1, M);
  else { const x0 = mx - Math.floor(tr.bocca / 2), x1 = mx + Math.ceil(tr.bocca / 2);
    if (tr.angoli < 0) c.line(x0 + 1, my, x1 - 1, my, M).set(x0, my + 1, M).set(x1, my + 1, M);
    else if (tr.angoli > 0) c.line(x0, my, x1 - 1, my, M).set(x1, my - 1, M);
    else c.line(x0, my, x1, my, M); }
  if (tr.neo) c.set(mx + 8, my - 4, dark);
  // capelli
  switch (p.hs) {
    case 'bald': c.ell(14, 24, 3, 6, H).ell(42, 24, 3, 6, H); c.ell(24, 13, 4, 2, mul(sk, 1.1)); break;
    // rasata a zero (Tullia): pelle con l'ombra della ricrescita e un riflesso in cima
    case 'shaved': { const rz = mix(sk, H, .3); c.poly([[15, 22], [16, 13], [22, 8], [34, 8], [40, 13], [41, 22], [38, 16], [28, 13], [18, 16]], rz); c.ell(24, 12, 4, 2, mix(sk, '#ffffff', .2)); for (let x = 17; x < 40; x += 2) c.set(x, 15 + (x % 4 === 1 ? 1 : 0), mix(sk, H, .45)); break; }
    case 'wisps': c.ell(14, 22, 3, 8, H).ell(42, 22, 3, 8, H); if (!p.fili) for (let i = 0; i < 6; i++) c.line(20 + i * 3, 9, 17 + i * 4, 5 + (i % 2), H); break;
    case 'cap': c.poly([[12, 18], [14, 8], [22, 3], [34, 3], [42, 8], [44, 18]], p.hat); c.poly([[12, 16], [44, 16], [46, 20], [10, 20]], mul(p.hat, .6)); c.rect(13, 20, 3, 8, H).rect(40, 20, 3, 8, H); break;
    case 'hat': c.rect(14, 0, 28, 14, p.hat).rect(14, 10, 28, 4, mul(p.hat, .5)); c.ell(cx, 16, 23, 4, p.hat); c.rect(13, 18, 3, 8, H).rect(40, 18, 3, 8, H); break;
    case 'hood': c.ring(cx, 27, 20, 26, 6, p.hat); c.poly([[10, 40], [8, 56], [20, 56], [17, 42]], mul(p.hat, .8)); break;
    default: {
      c.poly([[13, 25], [13, 14], [19, 7], [28, 5], [37, 7], [43, 14], [43, 25], [40, 18], [34, 14], [26, 15], [18, 17]], H);
      c.arc(26, 16, 11, 8, 3.6, 4.9, hl);
      if (p.hs === 'messy') for (const [a, b, d, e] of [[14, 15, 10, 9], [19, 9, 17, 3], [26, 7, 27, 1], [33, 8, 37, 3], [40, 13, 45, 10]]) c.poly([[a - 3, b + 4], [d, e], [a + 4, b + 2]], H);
      if (p.hs === 'messy') c.poly([[20, 14], [23, 22], [26, 14]], H).poly([[27, 14], [31, 20], [34, 14]], H).poly([[14, 16], [15, 24], [19, 16]], H);
      if (p.hs === 'spiky') for (let i = 0; i < 6; i++) c.poly([[13 + i * 5, 14], [13 + i * 6, 1 + Math.abs(i - 2.5) * 2], [19 + i * 5, 12]], H);
      if (p.hs === 'bob') { c.rect(11, 16, 5, 24, H).rect(40, 16, 5, 24, H); c.poly([[15, 20], [16, 10], [40, 10], [41, 20], [30, 18]], H); }
      if (p.hs === 'longh') { c.rect(11, 18, 4, 38, H).rect(41, 18, 4, 38, H); }
      if (p.hs === 'under') c.poly([[20, 12], [24, 2], [38, 2], [46, 10], [44, 24], [38, 20], [34, 13]], H);
      if (p.hs === 'slick') { c.poly([[14, 22], [13, 12], [20, 5], [36, 5], [43, 12], [42, 22], [39, 14], [28, 11], [17, 14]], H); c.arc(28, 14, 10, 6, 3.6, 5.2, hl); }
      if (p.hs === 'bun') c.poly([[14, 22], [14, 13], [22, 7], [34, 7], [42, 13], [42, 22], [38, 15], [28, 11], [18, 15]], H);
    }
  }
  if (p.glasses) { c.ring(21.5 + g, ey, 6, 5, 1.4, '#2b2a38').ring(34.5 + g, ey, 6, 5, 1.4, '#2b2a38').line(27 + g, ey - 1, 29 + g, ey - 1, '#2b2a38').line(18 + g, ey - 2, 20 + g, ey - 4, '#ffffff').line(31 + g, ey - 2, 33 + g, ey - 4, '#ffffff'); }
  c.outline(OL);
  // (12/12) Norden: i due fili che gli tengono su le palpebre, sopra il contorno perché restino sottili
  if (p.fili) ex.forEach((x, k) => { const s = k ? 1 : -1; c.line(x + .5, ey - 3, x + .5 + s * 3, 0, '#e8e4f0').line(x + 1.5, ey - 3, x + 1.5 + s * 3, 0, '#8e8a9c'); });
  return c;
}
// Ivo nei sogni si sciupa piano piano: cap. 2-3 cravatta allentata, cap. 4-6 barba di qualche giorno e camicia fuori;
// con più nemici abbattuti che svegliati, le mani fasciate (_m). Lo sceglie G.ivo_spr().
P.ivo_b = { ...P.ivo, loose: 1 };
P.ivo_c = { ...P.ivo, loose: 1, stubble: 1, untucked: 1 };
for (const k of ['ivo', 'ivo_b', 'ivo_c']) P[k + (k === 'ivo' ? '_m' : 'm')] = { ...P[k], hands: '#e9e2d0', bandage: 1, noface: 1 };
for (const [k, p] of Object.entries(P)) { sheet(p).save(OUT + `chars/${k}.png`); if (!p.noface) face(p, k).save(OUT + `faces/${k}.png`); }

// Com'era prima (si vedono solo a occhi chiusi, tipo "eco" nelle mappe): persone di un'altra volta, stesso contorno di tutti.
function eco(name, w, h, p, ox, oy, extra) { const c = new C(w, h); if (p) c.blit(body(p, 'down', 0, true), ox, oy); if (extra) extra(c); c.finish(OL, true).save(OUT + `props/eco_${name}.png`); }
// la moglie vera del signor Pace, al telefono con la sorella; il filo arriva da fuori
eco('moglie', 24, 26, { skin: '#e0bca4', hair: '#7a5a48', hs: 'bun', coat: '#8a5a6a', shirt: '#f0e6d8', pants: '#6a4a52', skirt: 1, eyes: 'calm', mouth: 'smile', apron: 1 }, 4, 1, c => { c.rect(15, 5, 2, 6, '#2b2d36').rect(14, 4, 2, 2, '#3a3d48').rect(14, 10, 2, 2, '#3a3d48'); c.line(16, 11, 18, 14, '#2b2d36').line(18, 14, 16, 17, '#2b2d36').line(16, 17, 18, 20, '#2b2d36').line(18, 20, 17, 24, '#2b2d36'); });
// Ada da piccola, per terra, che fa i segnali con la pila sotto la porta
eco('ada', 30, 16, null, 0, 0, c => { c.rect(4, 8, 12, 5, '#d8cfe8').rect(4, 12, 12, 1, '#b0a6c4').ell(19, 9, 3.5, 3.5, '#e8c4a8').rect(16, 5, 6, 2, '#3a2a24').rect(15, 6, 2, 5, '#3a2a24').rect(20, 9, 1, 1, '#12101c').rect(2, 9, 3, 3, '#e8c4a8').rect(19, 13, 3, 2, '#e8c4a8'); c.rect(22, 12, 4, 2, '#2c4a73').rect(26, 12, 1, 2, '#ffe9a3').rect(27, 11, 2, 4, '#ffe9a3'); });
// Madama Usura da giovane, con la sua spiaggia in un barattolo
eco('usura', 24, 26, { skin: '#e6c4b8', hair: '#4a1f3d', hs: 'longh', coat: '#c86a5a', shirt: '#f0d8b0', pants: '#a04a42', skirt: 1, eyes: 'wide', mouth: 'smile' }, 4, 1, c => { c.rect(15, 11, 6, 7, '#b8d4dc').rect(15, 15, 6, 3, '#e8d4a0').rect(15, 13, 6, 2, '#4a8ac8').rect(15, 10, 6, 2, '#8a6a4c'); });
// Elio da bambino, sotto il letto, col dinosauro di plastica
eco('elio', 26, 22, { skin: '#efc9ac', hair: '#6a4630', hs: 'spiky', coat: '#6a8fc8', shirt: '#dfe8f4', pants: '#6a8fc8', eyes: 'wide', mouth: 'grin', small: 1 }, 2, -1, c => { c.rect(16, 13, 7, 3, '#5aa05a').rect(21, 9, 2, 5, '#5aa05a').rect(21, 8, 4, 2, '#5aa05a').rect(16, 16, 1, 2, '#3f7a40').rect(21, 16, 1, 2, '#3f7a40').rect(14, 14, 2, 1, '#5aa05a'); });
// Tullia coi capelli lunghi, quando era una di noi
eco('tullia', 18, 26, { skin: '#8f5f4a', hair: '#2a1e1c', hs: 'longh', coat: '#767b8c', shirt: '#dfe2e8', tie: '#4d6db0', pants: '#555a69', eyes: 'calm', mouth: 'flat' }, 1, 1, null);
// Nives giovane, con lo straccio, nella stanza sette della clinica che c'era sotto
eco('nives', 26, 26, { skin: '#d0a484', hair: '#5a4a40', hs: 'bun', coat: '#3d6fa0', shirt: '#86a7c8', pants: '#2f537a', eyes: 'calm', mouth: 'flat' }, 2, 1, c => { c.rect(1, 14, 3, 5, '#e8e2d0').rect(17, 17, 8, 7, '#8a8f9c').rect(17, 17, 8, 1, '#a9aebb').rect(18, 18, 6, 2, '#5a8ab0'); });
// qualcuno che dorme nel letto di Ivo, col Velo sugli occhi
eco('dorme', 32, 28, null, 0, 0, c => { c.ell(16, 8, 5, 5, '#cdb3a5').rect(12, 3, 8, 2, '#3a3540').rect(11, 4, 2, 3, '#3a3540').rect(19, 4, 2, 3, '#3a3540').rect(11, 6, 10, 2, '#6a5fd0').rect(11, 6, 10, 1, '#8f7fff').rect(15, 10, 2, 1, '#9a7e72'); c.poly([[3, 27], [6, 15], [12, 13], [22, 13], [28, 16], [30, 27]], '#5a7ab8').poly([[6, 15], [12, 13], [22, 13], [28, 16], [26, 17], [8, 17]], '#7a9ad8').line(16, 18, 18, 26, '#4a6aa8'); });

// Personaggi nati nel sogno
function single(name, w, h, fn) { const c = new C(w, h); fn(c); c.finish(OL).save(OUT + `chars/${name}.png`); }
single('pim', 18, 26, c => { c.rect(6, 14, 6, 8, '#3b4a78').rect(5, 21, 3, 3, '#24304f').rect(10, 21, 3, 3, '#24304f').rect(3, 15, 3, 5, '#3b4a78').rect(12, 15, 3, 5, '#3b4a78'); c.rect(5, 3, 8, 10, '#ffe9a3').rect(4, 2, 10, 2, '#6a5a3a').rect(4, 12, 10, 2, '#6a5a3a').rect(7, 0, 4, 2, '#6a5a3a'); c.rect(7, 6, 1, 3, '#7a4a20').rect(10, 6, 1, 3, '#7a4a20').rect(8, 10, 2, 1, '#c87a30'); });
single('gregorio', 30, 26, c => { c.ell(15, 15, 13, 10, '#4b3a6b').rect(2, 15, 26, 8, '#4b3a6b'); for (let i = 0; i < 5; i++) c.ell(4.5 + i * 5.2, 23, 2.6, 2, '#4b3a6b'); c.poly([[5, 9], [3, 1], [10, 6]], '#6a5490').poly([[25, 9], [27, 1], [20, 6]], '#6a5490'); c.ell(11, 13, 3.5, 4, '#ffffff').ell(20, 13, 3.5, 4, '#ffffff').rect(11, 13, 2, 3, OL).rect(19, 13, 2, 3, OL); c.arc(15, 18, 4, 2, 3.3, 6.1, OL); c.rect(12, 18, 1, 2, '#fff').rect(17, 18, 1, 2, '#fff'); });
single('usciere', 16, 26, c => { c.rect(4, 8, 8, 15, '#59405f').rect(3, 4, 10, 6, '#8a6a92').ell(8, 4, 4, 4, '#e0d4b0').rect(7, 2, 1, 3, OL).rect(8, 4, 2, 1, OL).rect(4, 22, 3, 2, OL).rect(9, 22, 3, 2, OL); });
single('dente', 16, 18, c => { c.rect(3, 3, 10, 9, '#f2efe0').rect(4, 12, 3, 4, '#f2efe0').rect(9, 12, 3, 4, '#f2efe0').rect(5, 6, 1, 2, OL).rect(10, 6, 1, 2, OL).rect(7, 9, 2, 1, OL); });
single('nessuno', 16, 24, c => { c.rect(4, 11, 8, 10, '#15131d').rect(4, 3, 8, 8, '#15131d').rect(5, 20, 2, 3, '#15131d').rect(9, 20, 2, 3, '#15131d'); c.rect(6, 6, 1, 2, '#8a7fb0').rect(9, 6, 1, 2, '#8a7fb0'); });
function singleFace(name, fn) { const c = new C(56, 56); fn(c); c.outline(OL).save(OUT + `faces/${name}.png`); }
singleFace('pim', c => { c.rect(18, 0, 20, 5, '#6a5a3a').rect(10, 5, 36, 5, '#7d6b45').rect(12, 10, 32, 34, '#ffe9a3').rect(10, 44, 36, 6, '#7d6b45').rect(14, 50, 28, 6, '#3b4a78'); c.ell(28, 27, 12, 14, '#fff8dc'); c.rect(20, 22, 3, 8, '#7a4a20').rect(33, 22, 3, 8, '#7a4a20').arc(28, 33, 6, 3, .2, 2.94, '#c87a30', 2); c.rect(12, 10, 2, 34, '#b89a5a').rect(42, 10, 2, 34, '#b89a5a'); });
singleFace('gregorio', c => { c.ell(28, 34, 25, 24, '#4b3a6b').poly([[8, 20], [4, 2], [20, 12]], '#6a5490').poly([[48, 20], [52, 2], [36, 12]], '#6a5490'); c.shade(.75, .5, .4); c.ell(19, 28, 8, 9, '#fff').ell(37, 28, 8, 9, '#fff').ell(21, 30, 3, 4, OL).ell(35, 30, 3, 4, OL).arc(28, 47, 8, 4, 3.4, 6, OL, 2).rect(22, 43, 3, 4, '#fff').rect(31, 43, 3, 4, '#fff').line(10, 17, 22, 14, OL, 2).line(34, 14, 46, 17, OL, 2); });
singleFace('usciere', c => { c.ell(28, 24, 18, 18, '#e0d4b0').ring(28, 24, 18, 18, 3, '#8a6a92').line(28, 24, 28, 12, OL, 2).line(28, 24, 36, 28, OL, 2).poly([[10, 56], [16, 42], [40, 42], [46, 56]], '#59405f'); });
singleFace('dente', c => { c.ell(20, 18, 12, 14, '#f2efe0').ell(36, 18, 12, 14, '#f2efe0').rect(9, 18, 38, 18, '#f2efe0').poly([[9, 34], [14, 54], [24, 36]], '#e4dfc8').poly([[47, 34], [42, 54], [32, 36]], '#e4dfc8'); c.rect(19, 20, 4, 6, OL).rect(33, 20, 4, 6, OL).arc(28, 32, 5, 3, 3.4, 6, OL, 1.5); });
singleFace('nessuno', c => { c.ell(28, 24, 14, 17, '#15131d').poly([[4, 56], [12, 44], [44, 44], [52, 56]], '#15131d'); c.ell(21, 25, 3, 4, '#8a7fb0').ell(35, 25, 3, 4, '#8a7fb0'); });
singleFace('voce', c => { c.rect(12, 8, 32, 40, '#2a2d3c').frame(14, 10, 28, 36, '#4d5270'); for (let y = 15; y < 42; y += 4) for (let x = 18; x < 40; x += 4) c.rect(x, y, 2, 2, '#8fe0d8'); });
singleFace('sonno', c => { c.ell(28, 28, 24, 24, '#1a1830'); c.ell(28, 28, 20, 9, '#e8e4f4').ell(28, 28, 8, 8, '#6a5fd0').ell(28, 28, 4, 4, '#0a0814').ell(25, 25, 1.6, 1.6, '#fff'); });

// Scheda del giocatore e icone di mondo
{
  const z = new C(16, 20); z.ell(8, 12, 6, 6, '#d9a93f').ell(8, 12, 4.2, 4.2, '#fbf4da').line(8, 12, 8, 9, OL).line(8, 12, 10, 13, OL).ell(4, 5, 2.6, 2, '#d9a93f').ell(12, 5, 2.6, 2, '#d9a93f').rect(3, 17, 2, 2, '#8f6a20').rect(11, 17, 2, 2, '#8f6a20'); z.finish(OL).save(OUT + 'props/sveglia.png');
  const v = new C(18, 16); v.rect(1, 5, 16, 10, '#7a4f30').rect(1, 8, 16, 2, '#5a3820').rect(6, 2, 6, 3, '#4a2f1c').rect(7, 3, 4, 2, '#00000000').rect(8, 8, 2, 3, '#e8c86a'); v.finish(OL).save(OUT + 'props/valigetta.png');
  const v2 = new C(18, 16); v2.rect(1, 9, 16, 6, '#7a4f30').rect(2, 2, 14, 7, '#4a2f1c').rect(3, 3, 12, 5, '#2a1a10'); v2.finish(OL).save(OUT + 'props/valigetta2.png');
  const l = new C(14, 22); l.rect(2, 12, 10, 8, '#4a4d5c').rect(6, 3, 2, 10, '#9aa0b4').ell(7, 3, 3, 3, '#c84a4a'); l.finish(OL).save(OUT + 'props/leva.png');
  const l2 = new C(14, 22); l2.rect(2, 12, 10, 8, '#4a4d5c').line(7, 12, 12, 6, '#9aa0b4', 2).ell(12, 6, 2, 2, '#4ac88a'); l2.finish(OL).save(OUT + 'props/leva2.png');
  const cr = new C(24, 40); cr.line(12, 0, 9, 10, '#ff8a3c', 2).line(9, 10, 15, 18, '#ffb45c', 2).line(15, 18, 8, 28, '#ff8a3c', 2).line(8, 28, 12, 39, '#ffb45c', 2).line(9, 10, 2, 14, '#ff8a3c').line(15, 18, 22, 22, '#ff8a3c').line(8, 28, 3, 33, '#ff8a3c'); cr.save(OUT + 'props/crepa.png');
  const gl = new C(64, 64); for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) { const r = Math.hypot(x - 31.5, y - 31.5) / 32; if (r < 1) gl.d.set([255, 255, 255, Math.round(255 * (1 - r) ** 2)], (y * 64 + x) * 4); } gl.save(OUT + 'glow.png');
  const ic = new C(64, 64, '#0b0a16'); ic.ell(32, 32, 28, 16, '#e8e4f4').ell(32, 32, 13, 13, '#d8622b').ell(32, 32, 6, 6, '#0b0a16').ell(28, 28, 2.5, 2.5, '#fff'); const big = new C(256, 256); for (let y = 0; y < 256; y++) for (let x = 0; x < 256; x++) big.d.set(ic.get(x >> 2, y >> 2), (y * 256 + x) * 4); big.save(OUT + 'icon.png');
}

// ------------------------------------------------------------------ TESSERE
// Colonne: 0-3 pavimento, 4-5 variante ',', 6-7 sentiero '=', 8-9 cima muro, 10-11 faccia muro, 12-13 vuoto '~', 14 ponte 'b', 15 muro 'x'
const TS = {
  casa: { f: ['plank', '#6b4f43', '#5c4238'], a: ['tile', '#7c8590', '#6d757f'], p: ['carpet', '#7a3b46', '#6b323c'], w: '#2f2a38', wf: ['paper', '#7d7a6a', '#6f6c5c'], v: ['dark', '#0c0a12', '#131020'] },
  ufficio: { f: ['tile', '#8b91a0', '#7f8594'], a: ['carpet', '#5f6b86', '#556079'], p: ['carpet', '#6c5b8c', '#5f507c'], w: '#2b2d3a', wf: ['panel', '#a9adba', '#989cab'], v: ['dark', '#07070d', '#0e0e18'] },
  citta: { f: ['stone', '#474b58', '#3f434f'], a: ['stone', '#575b68', '#4d515d'], p: ['asphalt', '#2c2e38', '#272932'], w: '#1c1d26', wf: ['brick', '#4b4a56', '#403f4a'], v: ['dark', '#0a0b12', '#11131c'] },
  domenica: { f: ['grass', '#7fb05a', '#73a450'], a: ['flower', '#7fb05a', '#73a450'], p: ['stone', '#d9c49a', '#cdb78b'], w: '#b5654a', wf: ['plank', '#f0e2c4', '#e2d2b0'], v: ['sky', '#f5c98a', '#f0b878'] },
  domcasa: { f: ['plank', '#b98d5c', '#ab8050'], a: ['tile', '#f0e6d2', '#dfd3ba'], p: ['carpet', '#c8604f', '#b85545'], w: '#6b4632', wf: ['paper', '#e8c98f', '#dfbd80'], v: ['sky', '#f5c98a', '#f0b878'] },
  mare: { f: ['sand', '#e0cfa2', '#d6c496'], a: ['sand', '#cdb98a', '#c2ae80'], p: ['plank', '#8a6f55', '#7d634a'], w: '#4d5f6e', wf: ['stone', '#6f8494', '#647887'], v: ['water', '#2f6f8f', '#3a7d9c'] },
  grotta: { f: ['stone', '#3f4f63', '#384759'], a: ['sand', '#54657a', '#4b5b6f'], p: ['plank', '#6b5a4d', '#5f4f43'], w: '#1a2231', wf: ['stone', '#2d3b50', '#263347'], v: ['water', '#123a52', '#174660'] },
  mercato: { f: ['stone', '#6b4a52', '#614249'], a: ['tile', '#7d5a4a', '#714f41'], p: ['carpet', '#8c2f45', '#7d283c'], w: '#2e1a2c', wf: ['brick', '#7a4a3c', '#6c4034'], v: ['dark', '#170c1a', '#221226'] },
  casino: { f: ['carpet', '#4a1f4d', '#421a45'], a: ['tile', '#c9a14a', '#b8913f'], p: ['carpet', '#8c2f45', '#7d283c'], w: '#1f0f26', wf: ['panel', '#a87a35', '#96692a'], v: ['dark', '#12071a', '#1c0d26'] },
  archivio: { f: ['plank', '#453b55', '#3d344c'], a: ['tile', '#504868', '#473f5d'], p: ['carpet', '#3a4a5c', '#334151'], w: '#14101f', wf: ['book', '#3a2f4b', '#55405c'], v: ['dark', '#05040a', '#0b0914'] },
  bianco: { f: ['white', '#e6ebef', '#dde3e8'], a: ['tile', '#d3dbe1', '#c8d1d8'], p: ['white', '#f5f8fa', '#eef2f5'], w: '#c2ccd4', wf: ['panel', '#f7fafc', '#e6edf1'], v: ['fog', '#ffffff', '#f2f5f8'] },
  torre: { f: ['tile', '#5a5666', '#524e5e'], a: ['carpet', '#4a3f5c', '#423752'], p: ['carpet', '#7a3b2a', '#6b3224'], w: '#1a1722', wf: ['cardboard', '#b5926a', '#a5835c'], v: ['static', '#15131d', '#2a2735'] },
  reale: { f: ['concrete', '#4a4d4a', '#434643'], a: ['metal', '#555a5c', '#4b5052'], p: ['concrete', '#5b5e58', '#53564f'], w: '#171817', wf: ['concrete', '#33362f', '#2c2f29'], v: ['dark', '#050605', '#0a0b0a'] },
  attico: { f: ['marble', '#d8cfc2', '#ccc2b3'], a: ['carpet', '#6b2430', '#5f1f2a'], p: ['plank', '#5c3a2a', '#513223'], w: '#1d1714', wf: ['panel', '#4a3026', '#3f281f'], v: ['dark', '#0a0c14', '#10131f'] },
  nucleo: { f: ['cloud', '#2b2750', '#322d5c'], a: ['cloud', '#3a3468', '#423b75'], p: ['cloud', '#6a5fa8', '#7569b4'], w: '#0e0c1f', wf: ['cloud', '#1b1838', '#221e45'], v: ['star', '#080714', '#0c0a1c'] },
  // la stanza sette della clinica: linoleum, e sui muri il mare dipinto (in fondo apposta: le altre righe dell'atlante restano uguali)
  clinica: { f: ['tile', '#5f7a76', '#56706c'], a: ['tile', '#6a8480', '#5f7975'], p: ['white', '#c8d4d8', '#bccad0'], w: '#1e2a36', wf: ['murale', '#6fa8cc', '#9ccbe4'], v: ['dark', '#06080e', '#0c1018'] },
};
function tex(c, ox, oy, [st, A, B], r, face = false) {
  const S = 16, put = (x, y, q) => c.set(ox + x, oy + y, q);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) put(x, y, A);
  const D = mul(A, .85), L = mul(A, 1.08);
  const spk = (n, q) => { for (let i = 0; i < n; i++) put(Math.floor(r() * S), Math.floor(r() * S), q); };
  switch (st) {
    case 'plank': for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { if (y % 4 === 3) put(x, y, D); else if ((Math.floor(y / 4) * 7 + x) % 16 === 5) put(x, y, D); } spk(6, B); break;
    case 'tile': for (let i = 0; i < S; i++) { put(i, 15, D); put(15, i, D); put(i, 0, L); put(0, i, L); } for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { } spk(3, B); break;
    case 'carpet': for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) if ((x + y) % 4 === 0 || (x - y + 16) % 8 === 0) put(x, y, B); spk(4, L); break;
    case 'grass': spk(20, B); for (let i = 0; i < 4; i++) { const x = Math.floor(r() * 14), y = 2 + Math.floor(r() * 12); put(x, y, L); put(x + 1, y - 1, L); put(x + 2, y, L); } break;
    case 'flower': spk(20, B); for (let i = 0; i < 3; i++) { const x = 2 + Math.floor(r() * 11), y = 2 + Math.floor(r() * 11), q = ['#f5e35c', '#f08fa8', '#ffffff'][Math.floor(r() * 3)]; put(x, y - 1, q); put(x - 1, y, q); put(x + 1, y, q); put(x, y + 1, q); put(x, y, '#e8a030'); } break;
    case 'stone': for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const row = Math.floor(y / 8), sx = (x + row * 8) % 16; if (y % 8 === 7 || sx === 15) put(x, y, D); else if (y % 8 === 0) put(x, y, L); } spk(8, B); break;
    case 'asphalt': spk(26, B); spk(10, L); break;
    case 'sand': spk(18, B); spk(8, L); for (let x = 0; x < 6; x++) put(4 + x, 8 + (x % 3 === 1 ? 1 : 0), D); break;
    case 'white': spk(6, B); break;
    case 'concrete': spk(30, B); spk(10, D); if (r() < .5) { let x = Math.floor(r() * 12), y = 2; for (let i = 0; i < 8; i++) { put(x, y, mul(A, .7)); y++; x += r() < .5 ? 1 : 0; } } break;
    case 'metal': for (let y = 2; y < S; y += 4) for (let x = 2; x < S; x += 4) { put(x, y, L); put(x + 1, y + 1, D); } for (let i = 0; i < S; i++) put(i, 15, D); break;
    case 'marble': { let x = Math.floor(r() * 16); for (let y = 0; y < S; y++) { put(x & 15, y, B); x += Math.floor(r() * 3) - 1; } for (let i = 0; i < S; i++) { put(i, 15, D); put(15, i, D); } break; }
    case 'cloud': for (let i = 0; i < 4; i++) c.ell(ox + 3 + r() * 10, oy + 3 + r() * 10, 3, 2, B); break;
    case 'star': spk(3, '#c8c0ff'); spk(6, B); spk(1, '#ffffff'); break;
    case 'dark': spk(12, B); break;
    case 'sky': for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) if (bayer(x, y) > .7) put(x, y, B); break;
    case 'fog': spk(10, B); break;
    case 'static': for (let i = 0; i < 60; i++) put(Math.floor(r() * S), Math.floor(r() * S), r() < .5 ? B : '#3d394c'); break;
    case 'water': for (let i = 0; i < 4; i++) { const x = Math.floor(r() * 10), y = 1 + Math.floor(r() * 14); for (let k = 0; k < 5; k++) put(x + k, y, B); put(x + 1, y - 1, mul(B, 1.15)); } break;
    case 'paper': for (let y = 0; y < S; y++) for (let x = 0; x < S; x += 4) put(x, y, B); for (let i = 0; i < 2; i++) put(2 + i * 8, 4 + i * 5, L); break;
    case 'panel': for (let i = 0; i < S; i++) { put(15, i, D); put(0, i, L); put(i, 1, L); } break;
    case 'brick': for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const row = Math.floor(y / 4); if (y % 4 === 3 || (x + row * 4) % 8 === 7) put(x, y, D); else if (((x + row * 4) >> 3) % 2 && row % 2) put(x, y, B); } break;
    case 'book': for (let x = 0; x < S; x += 2) { const q = mix('#5a2f3c', '#2f4a5c', r()), h = 1 + Math.floor(r() * 2); for (let y = h; y < 7; y++) { put(x, y, q); put(x + 1, y, mul(q, .7)); } const q2 = mix('#5c4a2f', '#3c2f5a', r()); for (let y = 8 + h; y < 15; y++) { put(x, y, q2); put(x + 1, y, mul(q2, .7)); } } for (let x = 0; x < S; x++) { put(x, 7, '#1c1526'); put(x, 15, '#1c1526'); } break;
    case 'cardboard': for (let y = 0; y < S; y++) if (y % 3 === 0) for (let x = 0; x < S; x++) put(x, y, B); for (let i = 0; i < S; i++) put(15, i, D); break;
    case 'murale': // il mare dipinto a pennello: creste chiare ferme, qualche gabbiano
      for (let i = 0; i < 4; i++) { const x = Math.floor(r() * 12), y = 2 + i * 3 + Math.floor(r() * 2); put(x, y + 1, B); put(x + 1, y, B); put(x + 2, y, B); put(x + 3, y + 1, B); put(x + 1, y + 1, mul(A, .86)); put(x + 2, y + 1, mul(A, .86)); }
      if (r() < .3) { const x = 3 + Math.floor(r() * 9), y = 2 + Math.floor(r() * 4); put(x, y + 1, '#f4f2ec'); put(x + 1, y, '#f4f2ec'); put(x + 2, y + 1, '#f4f2ec'); }
      break;
  }
  if (face) { for (let x = 0; x < S; x++) { put(x, 14, mul(A, .6)); put(x, 15, mul(A, .45)); put(x, 0, mul(A, .7)); } }
}
const names = Object.keys(TS), atlas = new C(256, names.length * 16);
names.forEach((n, j) => {
  const t = TS[n], r = rng(77 + j * 13), y = j * 16;
  for (let i = 0; i < 4; i++) tex(atlas, i * 16, y, t.f, r);
  for (let i = 4; i < 6; i++) tex(atlas, i * 16, y, t.a, r);
  for (let i = 6; i < 8; i++) tex(atlas, i * 16, y, t.p, r);
  for (let i = 8; i < 10; i++) { atlas.rect(i * 16, y, 16, 16, t.w); for (let k = 0; k < 10; k++) atlas.set(i * 16 + r() * 16, y + r() * 16, mul(t.w, 1.18)); }
  for (let i = 10; i < 12; i++) tex(atlas, i * 16, y, t.wf, r, true);
  for (let i = 12; i < 14; i++) tex(atlas, i * 16, y, t.v, r);
  const b = new C(16, 16); b.rect(0, 1, 16, 14, '#4a3fa0'); for (let i = 0; i < 16; i++) for (let k = 1; k < 15; k++) if ((i + k) % 5 === 0) b.set(i, k, '#8f7fff'); b.frame(0, 1, 16, 14, '#b8acff'); atlas.blit(b, 14 * 16, y);
  const x = new C(16, 16); x.rect(0, 0, 16, 16, mul(t.wf[1], .8)); x.frame(0, 0, 16, 16, mul(t.wf[1], .5)); x.line(3, 3, 12, 12, mul(t.wf[1], 1.2), 2).line(12, 3, 3, 12, mul(t.wf[1], 1.2), 2); atlas.blit(x, 15 * 16, y);
});
atlas.save(OUT + 'tiles/atlas.png');
fs.writeFileSync(OUT + 'tiles/atlas.json', JSON.stringify(names));

// ------------------------------------------------------------------ OGGETTI E NEMICI
Object.assign(props, props2, clinica(body, P));
spot(C, body, P, bayer, OL, OUT);
skyline(C, true).save(OUT + 'sky_lontano.png'); skyline(C, false).save(OUT + 'sky_vicino.png');
const RIPETUTI = ['sipario', 'ringhiera', 'siepe', 'staccionata'];   // si affiancano uguali: niente margine, se no si vedono le giunture
const CRUDI = ['ragnatela'];   // (12/12) fili sottili: col contorno ogni filo diventava una riga nera spessa
for (const [k, [w, h, fn]] of Object.entries(props)) { const c = new C(w, h); fn(c, rng(5)); if (CRUDI.includes(k)) { const p = new C(w + 2, h + 2); p.blit(c, 1, 1); p.save(OUT + `props/${k}.png`); continue; } c.finish(OL, !RIPETUTI.includes(k)).save(OUT + `props/${k}.png`); }
// (12/12) Varianti degli oggetti di natura, stessa misura dell'originale (così collisioni e mappe non cambiano):
// otto alberi identici in una piazza sembravano un timbro. world.gd sceglie la variante dalla posizione (VARIANTI).
const scatola3d = (c, x, y, w, h, top, front, t = 4) => { c.rect(x, y, w, t, top); c.rect(x, y + t, w, h - t, front); c.rect(x, y + t, w, 1, mul(front, .75)); };   // come box() in art_props2
function nordenSeduto(c, dorme) {
  c.rect(3, 2, 20, 18, '#6b2430').rect(3, 2, 20, 1, '#8c3a48').rect(1, 12, 5, 14, '#7a2c3a').rect(20, 12, 5, 14, '#7a2c3a').rect(6, 16, 14, 8, '#8c3a48').rect(3, 26, 3, 3, '#2c1c14').rect(20, 26, 3, 3, '#2c1c14');   // la poltrona
  c.rect(7, 13, 12, 10, '#3a1018').rect(16, 13, 3, 10, '#2a0a10').poly([[11, 13], [15, 13], [13, 17]], '#efe5d2');   // giacca e camicia
  c.rect(8, 22, 10, 4, '#3c3640').rect(8, 26, 3, 2, '#3c3640').rect(15, 26, 3, 2, '#3c3640').rect(8, 28, 4, 1, '#1d1a22').rect(14, 28, 4, 1, '#1d1a22');   // gambe e scarpe
  c.rect(5, 19, 2, 2, '#dcc9ba').rect(19, 19, 2, 2, '#dcc9ba');   // le mani sui braccioli
  const dx = dorme ? 1 : 0, dy = dorme ? 2 : 0;
  c.rect(9 + dx, 5 + dy, 8, 8, '#dcc9ba').rect(15 + dx, 6 + dy, 2, 7, '#c4ae9e').set(9 + dx, 5 + dy, '#00000000').set(16 + dx, 5 + dy, '#00000000');   // la testa, calva
  c.rect(8 + dx, 7 + dy, 2, 4, '#efeeea').rect(16 + dx, 7 + dy, 2, 4, '#efeeea');   // i capelli bianchi ai lati
  if (dorme) c.rect(11 + dx, 9 + dy, 2, 1, '#6a5a58').rect(14 + dx, 9 + dy, 2, 1, '#6a5a58').set(13 + dx, 11 + dy, '#5a3a38');
  else c.rect(11, 8, 2, 2, '#f4eee8').set(12, 9, '#3a3030').rect(14, 8, 2, 2, '#f4eee8').set(14, 9, '#3a3030').rect(12, 11, 3, 1, '#8a6a64');
}
function bancoV(a1, a2, merce, quadranti) { return [50, 38, c => { c.rect(3, 14, 2, 22, '#4b3229').rect(45, 14, 2, 22, '#4b3229'); for (let i = 0; i < 6; i++) c.poly([[1 + i * 8, 3], [9 + i * 8, 3], [9 + i * 8, 14], [5 + i * 8, 17], [1 + i * 8, 14]], i % 2 ? a1 : a2); scatola3d(c, 1, 22, 48, 15, '#a98560', '#7a563a', 5); for (let i = 0; i < 6; i++) { const x = 7 + i * 7, q = merce[i % merce.length]; c.ell(x, 22, 2.6, 2.6, q); if (quadranti && q === '#f5f0e0') c.set(x, 21, '#3a3028').set(x + 1, 22, '#3a3028'); else if (!quadranti) c.rect(x - 2, 19, 4, 1, '#6a5a4a'); } }]; }
// lettere incise 3x5 (la N è larga 4), per la targa
const GLIFI = { A: ['.#.', '#.#', '###', '#.#', '#.#'], N: ['#..#', '##.#', '#.##', '#..#', '#..#'], D: ['##.', '#.#', '#.#', '#.#', '##.'], R: ['##.', '#.#', '##.', '#.#', '#.#'], E: ['###', '#..', '##.', '#..', '###'], O: ['.#.', '#.#', '#.#', '#.#', '.#.'], ' ': ['..', '..', '..', '..', '..'] };
function targa(c, piena) {
  c.rect(0, 0, 60, 16, '#c8a04a').rect(0, 0, 60, 1, '#e8c870').rect(0, 15, 60, 1, '#8a6a2a').rect(59, 0, 1, 16, '#8a6a2a').rect(1, 1, 58, 1, '#d8b45c');
  const T = 'ANDREA NORDEN', tiene = [2, 3, 4, 5, 7], w = [...T].reduce((s, ch) => s + GLIFI[ch][0].length + 1, -1);
  let x = Math.floor((60 - w) / 2);
  [...T].forEach((ch, i) => {
    const g = GLIFI[ch], gw = g[0].length;
    if (ch !== ' ') {
      if (piena || tiene.includes(i)) g.forEach((row, y) => [...row].forEach((p, k) => { if (p === '#') { c.set(x + k, 5 + y, '#5a4418'); c.set(x + k, 6 + y, '#e0bc64'); } }));
      else { c.rect(x + Math.floor(gw / 2) - 1, 7, 2, 2, '#3a2a10').set(x + Math.floor(gw / 2) - 1, 7, '#1e1408').set(x + Math.floor(gw / 2), 9, '#e0bc64'); }   // il buco della vite
    }
    x += gw + 1;
  });
}
function ritratto(c, chiuso) {
  c.rect(0, 0, 26, 30, '#c8a04a').rect(0, 0, 26, 1, '#e8c870').rect(0, 0, 1, 30, '#e8c870').rect(25, 0, 1, 30, '#8a6a2a').rect(0, 29, 26, 1, '#8a6a2a').rect(2, 2, 22, 26, '#cfc3e6').rect(2, 2, 22, 8, '#d8cef0');
  c.poly([[5, 28], [7, 22], [13, 20], [19, 22], [21, 28]], '#f2eefa').poly([[16, 22], [19, 22], [21, 28], [17, 28]], '#ddd6ea').set(17, 24, '#7a5fd0');   // camicetta e spilla
  c.rect(11, 17, 4, 4, '#d8bfb0');
  c.ell(13, 12, 6, 7, '#b9bfcf').ell(13, 13, 4.5, 5.5, '#e8d3c6').rect(7, 10, 13, 2, '#b9bfcf').rect(7, 10, 2, 9, '#b9bfcf').rect(18, 10, 2, 9, '#a2a8ba').set(12, 6, '#dde0ea');   // caschetto argento
  if (chiuso) c.rect(10, 13, 2, 1, '#6a5a60').rect(15, 13, 2, 1, '#6a5a60');
  else c.rect(10, 13, 2, 2, '#ffffff').set(11, 13, '#3a3048').set(11, 14, '#3a3048').rect(15, 13, 2, 2, '#ffffff').set(16, 13, '#3a3048').set(16, 14, '#3a3048');
  c.rect(12, 17, 3, 1, '#b88a8a').set(13, 15, '#d0b8a8');
}
function festa(c, gente) {
  c.rect(0, 0, 24, 20, '#6b4630').rect(0, 0, 24, 1, '#8a5a3a').rect(1, 1, 22, 18, '#f0e2b8').rect(1, 13, 22, 6, '#e0cca0');
  for (let x = 2; x < 22; x += 3) c.set(x, 3, ['#c8404f', '#3a7ad8', '#e8c040', '#4ab070'][x % 4]).set(x + 1, 4, ['#c8404f', '#3a7ad8', '#e8c040', '#4ab070'][x % 4]);   // festoni
  for (const x of [4, 10, 16]) c.rect(x, 9, 3, 5, '#8a5a3a').rect(x, 9, 3, 1, '#a87448');   // sedie
  if (gente) for (const [x, col, cap] of [[5, '#e0c4a4', '#c8404f'], [11, '#c89a7a', '#3a7ad8'], [17, '#e8c8b0', '#e8c040']]) { c.ell(x + .5, 8, 1.6, 1.6, col); c.poly([[x - 1, 7], [x + 2, 7], [x + .5, 4]], cap); c.rect(x - 1, 10, 3, 3, '#7a8aa8'); }
  c.rect(2, 13, 20, 2, '#8a5a3a').rect(9, 10, 6, 3, '#ffffff').rect(9, 12, 6, 1, '#f0a0b0').set(12, 9, '#e8c040').set(12, 8, '#ff8a3c');   // tavola e torta con la candela
  c.line(23, 19, 25, 21, '#8a7a6a').rect(23, 21, 5, 4, '#f5f0e0').set(24, 22, '#5a4a40').set(25, 23, '#5a4a40');   // il cartellino del prezzo
}
const VAR = {
  albero_2: [34, 44, (c, r) => { c.rect(15, 26, 5, 16, '#6b4630').rect(18, 26, 2, 16, '#4d3120').line(16, 31, 10, 25, '#6b4630', 2); for (const [x, y, a, b] of [[18, 13, 12, 12], [10, 16, 7, 7], [26, 22, 7, 6], [10, 25, 5, 4]]) c.ell(x, y, a, b, '#4b8442'); for (const [x, y, a, b] of [[15, 9, 8, 6], [9, 14, 4, 4], [23, 18, 4, 3]]) c.ell(x, y, a, b, '#66a452'); for (let i = 0; i < 18; i++) c.ell(8 + r() * 20, 3 + r() * 22, 1.2, 1, '#3a6a35'); }],
  albero_3: [34, 44, (c, r) => { c.rect(13, 30, 7, 12, '#5f3f2b').rect(17, 30, 3, 12, '#47301f').rect(11, 40, 11, 2, '#5f3f2b').rect(18, 40, 4, 2, '#47301f'); for (const [x, y, a, b] of [[17, 18, 15, 11], [7, 23, 6, 6], [27, 23, 6, 6]]) c.ell(x, y, a, b, '#58914a'); for (const [x, y, a, b] of [[13, 14, 9, 6], [6, 21, 4, 3], [21, 12, 5, 3]]) c.ell(x, y, a, b, '#78b360'); for (let i = 0; i < 26; i++) c.ell(4 + r() * 26, 9 + r() * 18, 1.2, 1, '#41733a'); }],
  roccia_2: [24, 22, c => { c.poly([[2, 20], [3, 10], [10, 5], [19, 6], [23, 14], [22, 20]], '#6f7a86').poly([[3, 10], [10, 5], [11, 11], [4, 13]], '#95a0ab').poly([[11, 11], [19, 6], [23, 14], [22, 20], [12, 20]], '#566069'); }],
  roccia_3: [24, 22, c => { c.poly([[1, 20], [2, 14], [8, 10], [16, 11], [20, 15], [19, 20]], '#6f7a86').poly([[2, 14], [8, 10], [9, 14], [3, 16]], '#95a0ab').poly([[9, 14], [16, 11], [20, 15], [19, 20], [10, 20]], '#566069'); c.ell(21, 18, 2.5, 2, '#6f7a86').rect(21, 18, 2, 2, '#566069'); }],
  fiori_2: [20, 18, (c, r) => props.fiori[2](c, rng(11))],
  fiori_3: [20, 18, (c, r) => props.fiori[2](c, rng(23))],
  // (12/12, chiesti dalla sessione di revisione) il quadrante della torre di Domenica visto da dentro: vetro chiaro coi numeri
  // a specchio (XII si legge IIX, il III sta a sinistra, IX diventa XI, VI diventa IV), ingranaggi d'ottone e le travi che lo reggono
  quadrante: [50, 66, c => {
    const L = '#6b4630', LD = '#4d3120', OT = '#b08a3a', OD = '#7a5a24', N = '#3a3028';
    c.rect(6, 30, 5, 36, L).rect(9, 30, 2, 36, LD).rect(39, 30, 5, 36, L).rect(42, 30, 2, 36, LD).rect(4, 58, 42, 4, L).rect(4, 61, 42, 1, LD);   // travi
    c.ell(25, 26, 23, 23, '#8a7a5a').ell(25, 26, 21, 21, '#e8dcc0').ell(25, 26, 17, 17, '#efe6cf');   // il vetro, la luce da fuori
    for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; c.line(25 + Math.cos(a) * 18, 26 + Math.sin(a) * 18, 25 + Math.cos(a) * 20, 26 + Math.sin(a) * 20, '#a89870'); }
    const I = (x, y) => c.line(x, y, x, y + 4, N), X = (x, y) => c.line(x, y, x + 2, y + 4, N).line(x + 2, y, x, y + 4, N), V = (x, y) => c.line(x, y, x + 1, y + 4, N).line(x + 2, y, x + 1, y + 4, N);
    I(20, 8); I(22, 8); X(24, 8);   // IIX
    I(8, 24); I(10, 24); I(12, 24);   // III, a sinistra
    X(37, 24); I(41, 24);   // XI
    I(22, 39); V(24, 39);   // IV
    const ruota = (x, y, r, k) => { for (let i = 0; i < k; i++) { const a = i * Math.PI * 2 / k; c.ell(x + Math.cos(a) * r, y + Math.sin(a) * r, 1.6, 1.6, OD); } c.ell(x, y, r, r, OT).ell(x, y, r - 2, r - 2, OD).ell(x, y, r - 3, r - 3, OT).ell(x, y, 1.5, 1.5, N); };
    ruota(25, 26, 6, 10); ruota(17, 48, 5, 8); ruota(32, 50, 7, 12);   // ingranaggi
    c.line(25, 26, 32, 50, N).line(26, 26, 33, 50, N).line(25, 26, 31, 19, N);   // l'asse che scende all'ingranaggio grande e il retro delle lancette
  }],
  // (12/12) foto incorniciata per le case (al posto del quadro con l'occhio DREAN): una coppia, sbiadita; e un mare, per chi non ha nessuno
  foto: [20, 18, c => { c.rect(0, 0, 20, 18, '#5a3a24').rect(1, 1, 18, 16, '#7a5234').rect(2, 2, 16, 14, '#cbbb98').rect(2, 11, 16, 5, '#b8a582');
    c.ell(7, 8, 2.5, 3, '#e0c4a4').poly([[4, 6], [7, 4], [10, 6], [9, 8], [5, 8]], '#5a4a3a').poly([[3, 16], [4, 12], [10, 12], [11, 16]], '#3a3a48');   // lui
    c.ell(13, 9, 2.5, 3, '#e0c4a4').poly([[10, 8], [12, 5], [15, 5], [16, 9], [16, 12], [15, 9], [11, 9]], '#8a4a34').poly([[9, 16], [11, 12], [15, 12], [17, 16]], '#a85a4a');   // lei, i capelli rossicci
    c.set(6, 8, '#3a3028').set(8, 8, '#3a3028').set(12, 9, '#3a3028').set(14, 9, '#3a3028').rect(2, 2, 16, 1, '#ddd0b4'); }],
  // (12/12, chiesti dalla sessione di revisione al posto del quadro con l'occhio, usato per cose diverse)
  // targa d'ottone: le lettere di ANDREA NORDEN a passo fisso; in quella dell'atrio restano D R E A _ N e al posto delle altre
  // c'è il buco della vite (2 a sinistra, 5 a destra, e più spazio tra la A e la N: lo dice atr_targa). targa_piena: Torre vera.
  targa: [60, 16, c => targa(c, false)],
  targa_piena: [60, 16, c => targa(c, true)],
  // il ritratto della Direttrice (qui_quadro): occhi aperti alla prima lettura, chiusi alla seconda
  ritratto: [26, 30, c => ritratto(c, false)],
  ritratto_chiuso: [26, 30, c => ritratto(c, true)],
  // il quadretto della festa al Banco dei Pegni (mer_quadro), col cartellino del prezzo; vuota: le sedie senza nessuno
  quadrofesta: [28, 26, c => festa(c, true)],
  quadrofesta_vuota: [28, 26, c => festa(c, false)],
  // il bancone di Madama Usura, col campanello e due barattoli; e la scaffalatura dei barattoli («Ne ho una scaffalatura»)
  bancopegni: [52, 30, c => { scatola3d(c, 1, 10, 50, 19, '#5a3a24', '#3a2416', 5); for (let x = 4; x < 48; x += 12) c.rect(x, 18, 9, 9, '#2e1c12').rect(x, 18, 9, 1, '#4a2e1c'); c.rect(1, 10, 50, 1, '#7a5234');
    c.rect(6, 8, 7, 2, '#7a5a24').ell(9.5, 6, 3, 3, '#c8a04a').set(8, 4, '#f0d890').rect(9, 2, 1, 2, '#7a5a24');   // campanello
    for (const [x, q] of [[34, '#d8c8e8'], [42, '#e8d8b0']]) { c.rect(x, 1, 6, 2, '#6a5a4a').rect(x, 3, 6, 7, '#9ab4c0').rect(x + 1, 5, 4, 4, q).set(x, 4, '#e0eef2').rect(x + 1, 7, 4, 1, '#f5f0e0'); } }],
  barattoli: [36, 40, (c, r) => { c.rect(1, 1, 34, 38, '#5b4230'); for (let j = 0; j < 3; j++) { c.rect(3, 3 + j * 12, 30, 10, '#2c1f18'); for (let x = 4; x < 31; x += 6) { const h = 6 + Math.floor(r() * 3), q = ['#d8c8e8', '#e8d8b0', '#c8e0d0', '#e8c8c8', '#d0d8e8'][Math.floor(r() * 5)], y = 13 + j * 12 - h;
    c.rect(x, y, 5, 1, '#6a5a4a').rect(x, y + 1, 5, h - 1, '#9ab4c0').rect(x + 1, y + 2, 3, h - 3, q).set(x, y + 1, '#e0eef2').rect(x + 1, y + h - 3, 3, 1, '#f5f0e0'); } } }],
  // Norden seduto nella poltrona dell'attico («io non mi alzo»), coi fili sulle palpebre; e addormentato, la testa piegata, senza fili.
  // Il quarto elemento disegna dopo il contorno (i fili restano sottili).
  norden_poltrona: [26, 30, c => nordenSeduto(c, false), c => { for (const [x, d] of [[11, -2], [14, 2]]) c.line(x + 1, 9, x + 1 + d, 0, '#e8e4f0'); }],
  norden_dorme: [26, 30, c => nordenSeduto(c, true)],
  // l'interruttore accanto al letto di Tullia: un'asta d'ospedale con una scatola, e sopra un interruttore come quello di casa
  interruttore: [12, 30, c => { c.rect(2, 27, 8, 2, '#8a98a4').rect(5, 4, 2, 23, '#a9b4bd').rect(6, 4, 1, 23, '#8a98a4'); c.rect(2, 8, 8, 9, '#dfe4e8').rect(9, 8, 1, 9, '#b8c0c8').rect(2, 16, 8, 1, '#b8c0c8'); c.rect(4, 10, 4, 5, '#ffffff').rect(5, 11, 2, 3, '#c8ccd6').rect(5, 11, 2, 1, '#e8ecf0').set(8, 9, '#c8404f'); c.line(5, 17, 4, 22, '#3a3a48').line(4, 22, 8, 27, '#3a3a48'); }],
  // (13/12) bancarelle diverse: al Mercato erano sedici uguali. Stessa misura di banco; world.gd sceglie dalla posizione (VARIANTI).
  banco_2: bancoV('#f0e2c4', '#3f6b4a', ['#f5f0e0', '#c8a04a'], true),
  banco_3: bancoV('#e8c86a', '#2c4a73', ['#9ab4c0', '#d8c8e8', '#9ab4c0', '#e8d8b0'], false),
  foto_mare: [20, 18, c => { c.rect(0, 0, 20, 18, '#5a3a24').rect(1, 1, 18, 16, '#7a5234').rect(2, 2, 16, 8, '#b8c4c4').rect(2, 10, 16, 6, '#7a94a0').rect(2, 10, 16, 1, '#9ab0b8');
    c.poly([[9, 9], [12, 9], [11, 10], [10, 10]], '#4a3a30').line(10, 5, 10, 9, '#4a3a30').poly([[10, 5], [13, 8], [10, 8]], '#e8e0cf');   // una barca piccola
    c.line(4, 12, 7, 12, '#9ab0b8').line(13, 14, 16, 14, '#9ab0b8').rect(2, 2, 16, 1, '#d0d8d4'); }],
};
for (const [k, [w, h, fn, dopo]] of Object.entries(VAR)) { const c = new C(w, h); fn(c, rng(5)); const cc = c.finish(OL, true); if (dopo) { const s = new C(w, h); dopo(s); cc.blit(s, 1, 1); } cc.save(OUT + `props/${k}.png`); }
for (const [k, [w, h, fn, keep]] of Object.entries(enemies)) {
  const c = new C(w, h); fn(c, rng(9)); if (!keep) c.shade(.74, .5, .45);
  const raw = new C(w, h); raw.blit(c, 0, 0);
  c.finish(OL, true).save(OUT + `enemies/${k}.png`);
  // la versione piccola che gira sulle mappe: ridotta a colori netti, poi lo stesso contorno di tutti, centrata e appoggiata in basso
  const sw = Math.round(30 * Math.min(1, w / h)), sh = Math.round(30 * Math.min(1, h / w)), sm = raw.shrink(sw, sh);
  const s = new C(34, 34); s.blit(sm, 2 + Math.floor((30 - sw) / 2), 2 + (30 - sh)); s.finish(OL).save(OUT + `enemies/mini_${k}.png`);
  // quella che gira sulle mappe dal 27/11: alta come una persona (22 pixel più il contorno), poi esce dalla sua ombra (world.gd)
  const mw = Math.round(22 * Math.min(1, w / h)), mh = Math.round(22 * Math.min(1, h / w)), ms = raw.shrink(mw, mh);
  const mm = new C(26, 26); mm.blit(ms, 2 + Math.floor((22 - mw) / 2), 2 + (22 - mh)); mm.finish(OL).save(OUT + `enemies/mappa_${k}.png`);
}
// i boss grandi a pezzi per gli scontri (30/11): assets/boss/
bosses(OUT);
// Foglio di controllo
{
  const list = fs.readdirSync(OUT + 'enemies').filter(f => !f.startsWith('mini_') && !f.startsWith('mappa_') && f.endsWith('.png'));
  console.log(`ok: ${Object.keys(P).length} personaggi, ${Object.keys(props).length} oggetti, ${list.length} nemici, ${names.length} ambienti`);
}
export { P, TS };

// (12/12, chiesto da pt 17) il carretto del Mercato delle Ore che corre in mer_vie: disegnato in art_carretto.mjs
import { carretto } from './art_carretto.mjs';
carretto().save(OUT + 'props/carretto.png');
