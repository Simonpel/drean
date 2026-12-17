// Oggetti aggiunti per rendere vivi gli ambienti: nome: [larghezza, altezza, disegno]
import { mul, mix, rng, bayer } from './canvas.mjs';
const O = '#12101c';
export const props2 = {
  // ---- tetto
  casotto: [52, 46, c => { c.rect(2, 8, 48, 37, '#4b4a56').rect(2, 8, 48, 4, '#5c5b69'); for (let y = 14; y < 44; y += 4) for (let x = 2 + (y % 8 ? 0 : 4); x < 50; x += 8) c.rect(x, y, 1, 3, '#403f4a'); for (let y = 16; y < 44; y += 4) c.rect(2, y + 1, 48, 1, '#403f4a'); c.rect(0, 3, 52, 6, '#33323c').rect(17, 18, 18, 27, '#23222b').rect(19, 20, 14, 25, '#5d4a3c').rect(30, 32, 2, 3, '#c9a14a').rect(20, 12, 12, 5, '#ffe9a3').rect(22, 13, 8, 3, '#ffffff'); }],
  condizionatore: [34, 28, c => { c.rect(1, 6, 32, 20, '#8a8f9c').rect(1, 6, 32, 3, '#a9aebb').rect(20, 11, 11, 12, '#6a6f7c'); for (let y = 12; y < 23; y += 2) c.rect(20, y, 11, 1, '#555a66'); c.ell(11, 17, 8, 8, '#4d525e').ell(11, 17, 7, 7, '#2b2e38').rect(3, 26, 4, 2, '#4d525e').rect(27, 26, 4, 2, '#4d525e'); }],
  ventola: [26, 26, c => { c.rect(2, 12, 22, 13, '#6a6f7c').rect(2, 12, 22, 3, '#8a8f9c').ell(13, 11, 11, 7, '#4d525e').ell(13, 11, 9, 5.5, '#1d1f27'); }],
  antenna: [22, 62, c => { c.rect(10, 6, 2, 54, '#9aa0b4').line(4, 14, 18, 14, '#9aa0b4').line(2, 22, 20, 22, '#9aa0b4').line(5, 30, 17, 30, '#9aa0b4').line(11, 40, 3, 60, '#6a6f80').line(11, 40, 19, 60, '#6a6f80').ell(11, 4, 2, 2, '#c8303a'); }],
  serbatoio: [44, 58, c => { c.line(6, 34, 3, 56, '#4a3628', 3).line(38, 34, 41, 56, '#4a3628', 3).line(16, 36, 15, 54, '#3a2a20', 2).line(28, 36, 29, 54, '#3a2a20', 2).line(6, 46, 38, 46, '#4a3628', 2); c.rect(5, 12, 34, 26, '#7a563a'); for (let x = 5; x < 39; x += 4) c.rect(x, 12, 1, 26, '#5f4029'); c.rect(5, 17, 34, 1, '#3a2a20').rect(5, 31, 34, 1, '#3a2a20').poly([[2, 13], [22, 1], [42, 13]], '#4d525e'); }],
  ringhiera: [18, 16, c => { c.rect(0, 2, 18, 2, '#8a8f9c').rect(0, 8, 18, 1, '#6a6f7c').rect(1, 2, 2, 13, '#8a8f9c').rect(10, 2, 2, 13, '#6a6f7c'); }],
  lucernario: [50, 30, c => { c.poly([[4, 26], [10, 6], [40, 6], [46, 26]], '#33323c').poly([[7, 24], [12, 8], [38, 8], [43, 24]], '#ffe2a0').poly([[7, 24], [9, 18], [41, 18], [43, 24]], '#f0c878'); for (const x of [17, 25, 33]) c.line(x, 8, x - 4 + (x - 25) * .4 + 4, 24, '#33323c'); c.line(9, 16, 41, 16, '#33323c'); }],
  tubo: [34, 14, c => { c.rect(0, 5, 34, 6, '#6a6f7c').rect(0, 5, 34, 2, '#8a8f9c').rect(6, 3, 4, 10, '#555a66').rect(24, 3, 4, 10, '#555a66'); }],
  comignolo: [18, 30, c => { c.rect(3, 6, 12, 23, '#5d4a42').rect(12, 6, 3, 23, '#463731').rect(1, 3, 16, 5, '#463731').rect(5, 1, 8, 3, '#2b2320'); }],
  // (12/12) bordo irregolare, il cielo riflesso in una striscia chiara, due cerchi di pioggia
  pozzanghera: [40, 14, c => { c.poly([[2, 8], [6, 4], [14, 3], [20, 5], [27, 3], [35, 5], [38, 9], [33, 12], [22, 11], [12, 12], [4, 11]], '#2e3852'); c.poly([[7, 6], [14, 5], [20, 7], [27, 5], [33, 7], [30, 9], [20, 9], [10, 9]], '#45537a'); c.line(10, 6, 16, 6, '#8a9ac0').line(22, 7, 25, 7, '#8a9ac0'); c.arc(14, 9, 3, 1.4, 0, 6.28, '#6a7aa0').arc(29, 8, 2, 1, 0, 6.28, '#6a7aa0'); }],
  tombino: [18, 10, c => { c.ell(9, 5, 8, 4, '#2b2d36').ell(9, 5, 6, 3, '#3a3d48').line(5, 4, 13, 4, '#1c1d24').line(5, 6, 13, 6, '#1c1d24'); }],
  // ---- città
  panchina: [34, 20, c => { c.rect(1, 3, 32, 3, '#7a563a').rect(1, 7, 32, 2, '#6b4a30').rect(1, 11, 32, 4, '#8f6a48').rect(3, 15, 3, 4, '#33364a').rect(28, 15, 3, 4, '#33364a'); }],
  cassetta: [14, 24, c => { c.rect(2, 2, 10, 12, '#b03a3a').ell(7, 3, 5, 2.5, '#c84a4a').rect(4, 6, 6, 1, O).rect(5, 14, 4, 9, '#4d525e'); }],
  bici: [34, 22, c => { c.ring(7, 15, 6, 6, 1.4, '#2b2d36').ring(26, 15, 6, 6, 1.4, '#2b2d36').line(7, 15, 14, 7, '#c84a4a').line(14, 7, 23, 7, '#c84a4a').line(23, 7, 26, 15, '#c84a4a').line(14, 7, 16, 15, '#c84a4a').line(16, 15, 23, 7, '#c84a4a').line(22, 4, 26, 4, '#2b2d36').rect(11, 4, 6, 2, '#2b2d36'); }],
  fioriera: [34, 22, (c, r) => { c.rect(1, 12, 32, 9, '#9a5a3c').rect(1, 12, 32, 2, '#b5704e'); for (let i = 0; i < 12; i++) { const x = 4 + r() * 26; c.line(x, 13, x, 6 + r() * 4, '#4f8a45'); c.ell(x, 6 + r() * 4, 2, 2, ['#f08fa8', '#f5e35c', '#ffffff', '#c88af0'][i % 4]); } }],
  dondolo: [40, 38, c => { c.line(4, 36, 10, 2, '#8a5a3c', 2).line(16, 36, 10, 2, '#8a5a3c', 2).line(24, 36, 30, 2, '#8a5a3c', 2).line(36, 36, 30, 2, '#8a5a3c', 2).line(10, 2, 30, 2, '#8a5a3c', 2); }],
  barbecue: [20, 28, c => { c.ell(10, 10, 9, 5, '#33323c').rect(1, 8, 18, 4, '#33323c').ell(10, 7, 8, 3, '#c84a2a').line(5, 14, 3, 27, '#555a66', 2).line(15, 14, 17, 27, '#555a66', 2); }],
  staccionata: [18, 18, c => { c.rect(0, 7, 18, 2, '#f0e6d2').rect(0, 12, 18, 2, '#e0d4bc'); for (const x of [1, 7, 13]) c.rect(x, 3, 4, 14, '#f7f0e0').poly([[x, 4], [x + 2, 0], [x + 4, 4]], '#f7f0e0'); }],
  // ---- mare
  conchiglia: [12, 10, c => { c.ell(6, 5, 5, 4, '#f0c8b0').line(6, 1, 6, 9, '#d8a088').line(6, 9, 2, 3, '#d8a088').line(6, 9, 10, 3, '#d8a088'); }],
  rete: [34, 22, c => { for (let i = 0; i < 8; i++) { c.line(2 + i * 4, 4, 6 + i * 3, 20, '#8a8f78').line(6 + i * 4, 4, 2 + i * 4, 20, '#8a8f78'); } for (let i = 0; i < 5; i++) c.ell(5 + i * 6, 5, 2, 2, '#d85f5f'); }],
  barile: [18, 24, c => { c.ell(9, 4, 7, 3, '#9a7645').rect(2, 4, 14, 16, '#8a6540').ell(9, 20, 7, 3, '#8a6540').rect(2, 8, 14, 2, '#4d525e').rect(2, 16, 14, 2, '#4d525e'); }],
  bitta: [14, 18, c => { c.rect(4, 5, 6, 12, '#33364a').ell(7, 5, 6, 3, '#4d5270').rect(2, 15, 10, 3, '#33364a'); }],
  sdraio: [30, 24, c => { c.poly([[2, 8], [10, 2], [16, 14], [8, 18]], '#4fa3c8').poly([[8, 18], [16, 14], [28, 18], [22, 22]], '#f5efe0').line(4, 20, 14, 8, '#8a6540', 1.6).line(26, 23, 18, 12, '#8a6540', 1.6); }],
  ancora: [26, 30, c => { c.ring(13, 5, 4, 4, 1.6, '#6a6f7c').rect(12, 8, 3, 18, '#6a6f7c').rect(6, 12, 15, 3, '#6a6f7c').arc(13, 17, 10, 9, .2, 2.9, '#6a6f7c', 3); }],
  // ---- mercato
  lanterna: [16, 26, c => { c.rect(7, 0, 2, 5, '#4a3628').ell(8, 13, 7, 8, '#e0523a').ell(6, 11, 3, 5, '#ff8a5c').rect(5, 4, 6, 2, '#c9a14a').rect(5, 20, 6, 2, '#c9a14a').rect(7, 22, 2, 4, '#c9a14a'); }],
  sacchi: [28, 20, c => { c.ell(8, 13, 7, 6, '#c8a878').ell(19, 13, 8, 6, '#b5946a').ell(13, 9, 6, 5, '#d8bc90').rect(11, 4, 4, 3, '#8a6540').line(5, 9, 8, 7, '#8a6540'); }],
  tappeti: [34, 18, c => { c.rect(2, 4, 30, 5, '#a83a4a').rect(2, 9, 30, 4, '#3a5a8a').rect(2, 13, 30, 4, '#c9a14a'); for (let x = 4; x < 32; x += 5) c.rect(x, 6, 2, 1, '#f0d08a').rect(x, 11, 2, 1, '#f0d08a'); }],
  insegna: [34, 26, c => { c.rect(16, 0, 2, 5, '#4a3628').rect(1, 5, 32, 16, '#3a1f2c').frame(1, 5, 32, 16, '#c9a14a').ell(17, 13, 9, 5, '#f5f0e8').ell(17, 13, 4, 4, '#c8404f').ell(17, 13, 1.6, 1.6, O); }],
  clessidra: [16, 26, c => { c.rect(1, 1, 14, 3, '#8f6a20').rect(1, 22, 14, 3, '#8f6a20').poly([[3, 4], [13, 4], [8, 13]], '#d8e8f0').poly([[8, 13], [13, 22], [3, 22]], '#d8e8f0').poly([[5, 6], [11, 6], [8, 12]], '#e8c86a').poly([[8, 17], [12, 22], [4, 22]], '#e8c86a'); }],
  tavoloverde: [50, 30, c => { c.ell(25, 12, 24, 10, '#5b3a28').ell(25, 11, 22, 8.5, '#2f7a4a').rect(6, 16, 4, 12, '#4a2f20').rect(40, 16, 4, 12, '#4a2f20').ell(18, 9, 2, 1.4, '#e8c86a').ell(21, 11, 2, 1.4, '#c8404f').rect(29, 8, 5, 4, '#ffffff').rect(33, 10, 5, 4, '#f0e0e0'); }],
  // ---- archivio e scuola
  candela: [12, 24, c => { c.rect(4, 10, 4, 12, '#f0e8d0').ell(6, 22, 5, 2, '#8f6a20').poly([[6, 2], [9, 8], [6, 11], [3, 8]], '#ffb45c').poly([[6, 5], [7, 8], [6, 10], [5, 8]], '#fff0b0'); }],
  libri: [24, 16, c => { c.rect(2, 11, 18, 4, '#8a3a4a').rect(4, 7, 16, 4, '#3a5a7a').rect(3, 3, 15, 4, '#7a6a3a').poly([[18, 2], [23, 6], [20, 10]], '#f0e8d0'); }],
  scala: [20, 44, c => { c.line(3, 43, 6, 1, '#8a6540', 2).line(17, 43, 14, 1, '#8a6540', 2); for (let y = 6; y < 42; y += 6) c.line(5, y, 15, y, '#a07a50'); }],
  schedario: [20, 34, c => { c.rect(1, 1, 18, 32, '#6a6f7c'); for (let y = 3; y < 30; y += 10) c.rect(3, y, 14, 8, '#858a98').rect(8, y + 3, 4, 2, '#2b2d36'); }],
  // (12/12) raggi dritti dall'angolo e giri a segmenti che si incurvano tra un raggio e l'altro; senza contorno (vedi CRUDI in gen_art)
  ragnatela: [22, 20, c => { const A = [0, .3, .62, .95, 1.25, 1.57], col = '#a8a4bc'; for (const a of A) c.line(0, 0, Math.cos(a) * 24, Math.sin(a) * 22, col); for (const R of [5, 10, 15]) for (let i = 0; i < A.length - 1; i++) { const p = [Math.cos(A[i]) * R, Math.sin(A[i]) * R], q = [Math.cos(A[i + 1]) * R, Math.sin(A[i + 1]) * R], m = [(p[0] + q[0]) / 2 - .8, (p[1] + q[1]) / 2 - .8]; c.line(p[0], p[1], m[0], m[1], col).line(m[0], m[1], q[0], q[1], col); } c.set(9, 9, '#d8d4e8'); }],
  sipario: [34, 34, c => { for (let x = 0; x < 34; x++) c.rect(x, 0, 1, 30 + Math.round(Math.sin(x * .7) * 2), ['#8c1f2a', '#a82f3a', '#b83a45', '#a82f3a', '#8c1f2a', '#701822'][x % 6]); c.rect(0, 0, 34, 3, '#c9a14a'); }],
  faretto: [16, 22, c => { c.rect(7, 12, 2, 9, '#33323c').poly([[3, 12], [13, 12], [11, 4], [5, 4]], '#33323c').rect(4, 2, 8, 3, '#ffe9a3'); }],
  cattedra: [50, 28, c => { c.rect(1, 6, 48, 10, '#8a6540').rect(1, 16, 48, 11, '#6b4a30').rect(1, 16, 48, 2, '#4a3220').rect(30, 8, 10, 5, '#f5f2e8').rect(8, 3, 4, 6, '#c8404f').rect(15, 9, 8, 4, '#3a5a7a'); }],
  // ---- bianco
  lettino: [34, 34, c => { c.rect(1, 1, 32, 6, '#b4bfc8').rect(2, 6, 30, 26, '#ffffff').rect(5, 8, 24, 7, '#e8eef2').rect(2, 18, 30, 14, '#dfe8ee').rect(2, 18, 30, 2, '#c8d4dc').rect(2, 32, 3, 2, '#8a98a4').rect(29, 32, 3, 2, '#8a98a4'); }],
  flebo: [14, 40, c => { c.rect(6, 4, 2, 32, '#a9b4bd').rect(2, 4, 10, 2, '#a9b4bd').rect(2, 6, 5, 9, '#bcd6de').line(4, 15, 5, 30, '#d8e4ea').rect(2, 36, 10, 2, '#8a98a4'); }],
  lavatrice: [24, 28, c => { c.rect(1, 1, 22, 26, '#e6edf1').rect(1, 1, 22, 5, '#cfd9e0').ell(12, 16, 8, 8, '#a9b4bd').ell(12, 16, 6, 6, '#dfeaf0').rect(4, 3, 3, 2, '#8fd8e8').ell(18, 3.5, 1.6, 1.6, '#8a98a4'); }],
  panni: [50, 30, c => { c.line(0, 4, 50, 4, '#a9b4bd').rect(3, 4, 12, 18, '#ffffff').rect(18, 4, 8, 14, '#e6edf1').rect(30, 4, 14, 20, '#f5f8fa').rect(3, 4, 12, 1, '#c8d4dc').rect(30, 4, 14, 1, '#c8d4dc').rect(4, 0, 1, 30, '#a9b4bd').rect(46, 0, 1, 30, '#a9b4bd'); }],
  carrello: [26, 24, c => { c.rect(2, 4, 22, 3, '#cfd9e0').rect(2, 13, 22, 3, '#cfd9e0').rect(3, 4, 1, 17, '#a9b4bd').rect(22, 4, 1, 17, '#a9b4bd').rect(5, 0, 4, 4, '#c84a4a').rect(11, 1, 3, 3, '#8fd8e8').rect(16, 10, 5, 3, '#ffffff').ell(5, 22, 2, 2, '#555a66').ell(21, 22, 2, 2, '#555a66'); }],
  // ---- ufficio
  boccione: [16, 36, c => { c.rect(3, 14, 10, 21, '#dfe2e8').rect(3, 14, 10, 3, '#b4b8c4').ell(8, 8, 6, 7, '#8fc8e8').rect(3, 6, 10, 7, '#8fc8e8').rect(5, 3, 2, 8, '#d8f0ff').rect(5, 20, 2, 2, '#c84a4a').rect(9, 20, 2, 2, '#4a6aa8'); }],
  bacheca: [34, 22, c => { c.rect(0, 0, 34, 22, '#6b4a30').rect(2, 2, 30, 18, '#b58a5c').rect(4, 4, 8, 6, '#f5f2e8').rect(14, 5, 7, 8, '#f5e07a').rect(23, 4, 7, 5, '#ffffff').rect(6, 12, 6, 5, '#c8e0f0').rect(22, 11, 8, 7, '#f5f2e8'); }],
  orologiomuro: [16, 16, c => { c.ell(8, 8, 7.5, 7.5, '#33364a').ell(8, 8, 6, 6, '#f5f2e8').line(8, 8, 11, 10, O).line(8, 8, 12, 8, O); }],
  cestino: [14, 16, c => { c.poly([[1, 3], [13, 3], [11, 15], [3, 15]], '#555a66').ell(7, 3, 6, 2, '#6a6f7c').rect(4, 1, 4, 3, '#f5f2e8'); }],
  scatoloni: [34, 34, c => { c.rect(2, 16, 16, 17, '#b5926a').rect(18, 18, 14, 15, '#a5835c').rect(6, 3, 18, 14, '#c8a67c').rect(6, 8, 18, 1, '#8a6a48').rect(2, 22, 16, 1, '#8a6a48').rect(13, 3, 3, 14, '#d8c29a'); }],
  tende: [30, 24, c => { c.rect(0, 0, 30, 2, '#6b4a30'); for (let x = 0; x < 9; x++) c.rect(x, 2, 1, 20, x % 3 ? '#a84a5c' : '#8c3a4a').rect(29 - x, 2, 1, 20, x % 3 ? '#a84a5c' : '#8c3a4a'); }],
  fornello: [34, 30, c => { c.rect(1, 6, 32, 23, '#dfe2e8').rect(1, 6, 32, 5, '#4d525e').ell(9, 8, 5, 2, '#2b2d36').ell(25, 8, 5, 2, '#2b2d36').rect(5, 14, 24, 11, '#2b2d36').rect(7, 16, 20, 7, '#e0803c').rect(20, 1, 10, 7, '#8a8f9c').rect(5, 12, 24, 1, '#8a8f9c'); }],
  // ---- realtà
  falo: [20, 28, c => { c.rect(3, 10, 14, 17, '#5a4a42').rect(3, 14, 14, 2, '#43372f').rect(3, 21, 14, 2, '#43372f').ell(10, 10, 7, 3, '#1c1512'); }],
  // (12/12) blocchi di cemento con la faccia di sopra in luce, un ferro arrugginito che spunta, calcinacci
  macerie: [34, 20, (c, r) => { const bl = (x, y, w, h, t) => { c.rect(x, y + t, w, h - t, '#5f625c').rect(x + w - 2, y + t, 2, h - t, '#4a4d48').poly([[x, y + t], [x + 2, y], [x + w, y], [x + w, y + t]], '#8a8d86'); }; c.line(18, 8, 22, 1, '#8a5a3a').line(19, 8, 15, 2, '#6a4430'); bl(14, 7, 10, 10, 3); bl(3, 10, 11, 8, 3); bl(23, 12, 9, 6, 2); bl(10, 16, 5, 3, 1); bl(28, 8, 4, 4, 1); for (let i = 0; i < 9; i++) c.set(2 + Math.floor(r() * 30), 17 + Math.floor(r() * 2), '#4a4d48'); }],
  auto: [56, 30, c => { c.rect(4, 12, 48, 12, '#5a6a72').poly([[12, 13], [18, 4], [38, 4], [46, 13]], '#4a5860').poly([[15, 12], [20, 6], [27, 6], [27, 12]], '#23282c').poly([[30, 12], [30, 6], [37, 6], [42, 12]], '#23282c').ell(14, 25, 5, 4, '#1c1d1c').ell(42, 25, 5, 4, '#1c1d1c').rect(4, 14, 4, 3, '#8a8f78').rect(4, 9, 30, 3, '#e6edf1').rect(18, 2, 20, 2, '#e6edf1'); }],
  tendone: [44, 34, c => { c.poly([[2, 33], [22, 3], [42, 33]], '#5c6a5a').poly([[22, 3], [42, 33], [30, 33]], '#47533f').poly([[16, 33], [22, 12], [28, 33]], '#1c211b'); }],
  orto: [34, 18, (c, r) => { c.rect(1, 6, 32, 11, '#5c4636').rect(1, 6, 32, 2, '#7a563a'); for (let i = 0; i < 7; i++) { c.line(5 + i * 4, 9, 4 + i * 4, 3, '#5f9a50').line(5 + i * 4, 9, 7 + i * 4, 4, '#6aae5c'); } }],
  // foglio piegato in quattro, a pastelli (i disegni di Andrea)
  disegno: [16, 14, c => { c.rect(1, 3, 14, 10, '#f2ede0').rect(1, 3, 14, 1, '#ffffff').rect(8, 3, 1, 10, '#d8d0bc').line(3, 11, 5, 6, '#e05a3a').line(5, 6, 7, 11, '#e05a3a').ell(11, 7, 2, 2, '#f0c040').rect(10, 11, 4, 1, '#4a7ac8'); }],
  // ---- casa di Ivo: la credenza e le cose che ci finiscono sopra, una per Distretto (appoggiate con su=20)
  credenza: [96, 26, c => { c.rect(1, 2, 94, 6, '#8a6a4c').rect(1, 2, 94, 1, '#a5825e').rect(1, 8, 94, 15, '#6b4f38').rect(1, 8, 94, 1, '#4a3626'); for (const x of [2, 33, 64]) { c.rect(x + 1, 10, 28, 11, '#765840').frame(x + 1, 10, 28, 11, '#4f3a29').rect(x + 13, 14, 4, 2, '#c9a14a'); } c.rect(3, 23, 3, 3, '#3a2a1e').rect(90, 23, 3, 3, '#3a2a1e'); for (let i = 0; i < 9; i++) c.set(6 + i * 10, 4 + (i % 2), '#9a7a58'); }],
  tovagliolo: [14, 9, c => { c.poly([[1, 7], [4, 2], [13, 2], [11, 7]], '#f5f0e6'); for (let x = 4; x < 13; x += 3) for (let y = 2; y < 8; y += 3) c.rect(x - Math.floor((y - 2) / 2), y, 2, 2, '#c8403f'); c.rect(1, 7, 11, 1, '#b8b0a0'); }],
  fetta: [14, 10, c => { c.poly([[1, 8], [12, 3], [12, 8]], '#f2e2b8').rect(1, 8, 12, 1, '#c9a070').poly([[3, 7], [11, 4], [11, 6]], '#e8c4c8').poly([[0, 9], [3, 5], [13, 1], [13, 9]], '#e8e4da'); c.poly([[2, 8], [11, 4], [11, 8]], '#f2e2b8').line(3, 7, 11, 5, '#d87a8a'); }],
  pila: [16, 8, c => { c.rect(1, 2, 10, 4, '#2c4a73').rect(1, 2, 10, 1, '#3d5f8f').rect(11, 1, 4, 6, '#8a8f9c').rect(14, 2, 1, 4, '#ffe9a3').rect(4, 3, 2, 1, '#c9a14a'); }],
  conchigliasecca: [13, 10, c => { c.ell(6.5, 5.5, 5.5, 4, '#d8d0c4').ell(6.5, 4.5, 4, 2.6, '#e8e2d8').line(6, 1, 6, 9, '#b0a698').line(6, 9, 2, 3, '#b0a698').line(6, 9, 11, 3, '#b0a698'); }],
  cappellozeno: [16, 11, c => { c.rect(4, 1, 8, 6, '#7a4a9c').rect(4, 1, 8, 1, '#9a68bc').rect(4, 5, 8, 1, '#4a2a62').rect(1, 7, 14, 2, '#7a4a9c').rect(1, 7, 14, 1, '#8f5ab0'); }],
  fiammifero: [14, 6, c => { c.rect(2, 3, 9, 1, '#d8c08a').rect(10, 2, 2, 3, '#1c1814').rect(1, 1, 7, 1, '#d8c08a').rect(7, 0, 2, 3, '#2a2420').set(12, 4, '#4a4440'); }],
  tazza: [12, 11, c => { c.rect(2, 2, 7, 8, '#f2efe8').rect(2, 2, 7, 1, '#ffffff').rect(3, 3, 5, 1, '#f8f4e8').rect(9, 4, 2, 4, '#e0dcd2').rect(8, 5, 2, 2, '#f2efe8').rect(1, 9, 9, 1, '#c8c2b8').set(5, 0, '#e8e4f4').set(6, 1, '#e8e4f4'); }],
  spago: [14, 8, c => { c.ell(6, 4.5, 5, 3, '#b89a6a').ell(6, 4.5, 3, 1.6, '#a07e50').ell(6, 4.5, 1.4, .8, '#c8ac7a').line(10, 5, 13, 7, '#b89a6a'); }],
  braccialetto: [14, 8, c => { c.ell(7, 4, 6, 3, '#f2f6f8').ell(7, 4, 4, 1.5, '#3a4048').rect(5, 5, 5, 3, '#ffffff').rect(6, 6, 3, 1, '#7a8a98'); }],
  barattolo: [10, 13, c => { c.rect(1, 3, 8, 9, '#b8d4dc').rect(2, 4, 2, 6, '#e0f0f4').rect(1, 1, 8, 3, '#8a6a4c').rect(1, 1, 8, 1, '#a5825e').rect(4, 7, 3, 3, '#e8c86a'); }],
  // ---- 12/12: la Veglia che si svuota e la notte di Dario (scatola, vetro del livello -4, cuccetta vuota, muro di occhi)
  scatola: [18, 16, c => { c.rect(1, 5, 16, 10, '#b5926a').rect(1, 5, 16, 2, '#c8a67c').rect(12, 7, 5, 8, '#a07e58').rect(1, 3, 7, 3, '#c8a67c').rect(10, 3, 7, 3, '#bf9c72').rect(8, 3, 2, 12, '#d8c29a').rect(3, 10, 4, 1, '#3a2a20').rect(3, 12, 3, 1, '#3a2a20'); }],
  vetro: [16, 30, c => { c.rect(0, 25, 16, 5, '#6a6f7c').rect(0, 25, 16, 1, '#9aa0b4').rect(0, 0, 2, 25, '#5a5f6c').rect(0, 0, 16, 2, '#5a5f6c').line(5, 20, 11, 8, '#c8d8e8').line(9, 22, 13, 14, '#c8d8e8').rect(13, 4, 1, 3, '#e8f0f8'); }],
  cuccettavuota: [34, 34, c => { c.rect(1, 2, 32, 30, '#3a3f42').rect(3, 4, 28, 12, '#1a1d1e').rect(3, 18, 28, 12, '#1a1d1e').rect(5, 9, 22, 6, '#8f8f86').ell(8, 9, 3, 3, '#cdb3a5').rect(6, 8, 5, 2, '#6a5fd0').rect(5, 25, 22, 4, '#6e6e66').ell(8, 24, 3, 2, '#c8c4b8').ell(8, 24, 1.5, 1, '#9a978c').rect(28, 6, 2, 2, '#4ac88a').rect(28, 20, 2, 2, '#4a4a4a'); }],
  occhimuro: [64, 22, (c, r) => { c.rect(0, 0, 64, 22, '#bdb8c8'); for (let y = 3; y < 20; y += 5) for (let x = 3 + (y % 2) * 2; x < 61; x += 6) { const dx = Math.round(r() * 2 - 1); c.ell(x + dx, y, 2.4, 1.3, '#e8e4dc').rect(x + dx, y, 1, 1, '#2a2a3a').line(x + dx - 2, y, x + dx + 2, y - 1, '#8a8fa8'); } }],
  gabbia: [26, 22, c => { c.rect(1, 2, 24, 18, '#8a6540').rect(3, 4, 20, 13, '#2b231c').ell(9, 13, 4, 3, '#b8a898').ell(6, 11, 2, 2, '#b8a898').rect(5, 7, 1, 3, '#b8a898'); for (let x = 5; x < 23; x += 4) c.rect(x, 4, 1, 13, '#b0a89a'); }],
};
// Panorama di città (per il tetto): palazzi ripetuti, finestre accese. Se si guarda bene sono sempre gli stessi quattro.
export function skyline(C, far) {
  const c = new C(480, 170), r = rng(far ? 3 : 8);
  const tipi = [[46, 120], [34, 84], [58, 100], [28, 140]].map(([w, h]) => [w, far ? h * .72 : h * .8]);
  let x = -10, i = 0;
  while (x < 490) {
    const [w, h] = tipi[i % 4], y = 170 - h, base = far ? '#191d33' : '#10121f';
    c.rect(x, y, w, h, base).rect(x, y, w, 2, mul(base, 1.35));
    if (i % 4 === 3) c.rect(x + w / 2 - 1, y - 14, 2, 14, base);
    if (i % 4 === 0) c.rect(x + 6, y - 6, 12, 6, base);
    const q = rng(100 + i % 4);
    for (let yy = y + 7; yy < 166; yy += far ? 6 : 8) for (let xx = x + 4; xx < x + w - 5; xx += far ? 5 : 7) if (q() < (far ? .2 : .26)) c.rect(xx, yy, far ? 2 : 3, far ? 2 : 4, far ? '#4a4f78' : (q() < .8 ? '#ffd98a' : '#8fd0f0'));
    x += w + (far ? 3 : 6); i++;
  }
  return c;
}
