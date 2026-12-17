// Anteprima dei boss a pezzi: compone il primo fotogramma di ogni parte (e una riga con gli altri), ingrandito.
// node tools/anteprima_boss.mjs <cartella di uscita> [id] [scala]
import fs from 'node:fs';
import zlib from 'node:zlib';
import { C } from './canvas.mjs';
import { bosses } from './art_boss.mjs';
const out = process.argv[2].split(String.fromCharCode(92)).join('/') + '/', only = process.argv[3], S = +(process.argv[4] || 3);
bosses(out, only);
function load(p) { // PNG RGBA 8 bit senza interlacciamento (quelli scritti da canvas.mjs)
  const b = fs.readFileSync(p); let i = 8, w, h, dat = [];
  while (i < b.length) { const n = b.readUInt32BE(i), t = b.toString('latin1', i + 4, i + 8); if (t === 'IHDR') { w = b.readUInt32BE(i + 8); h = b.readUInt32BE(i + 12); } if (t === 'IDAT') dat.push(b.subarray(i + 8, i + 8 + n)); i += 12 + n; }
  const raw = zlib.inflateSync(Buffer.concat(dat)), c = new C(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w * 4; x++) c.d[y * w * 4 + x] = raw[y * (w * 4 + 1) + 1 + x];
  return c;
}
for (const f of fs.readdirSync(out + 'boss').filter(f => f.endsWith('.json'))) {
  const id = f.slice(0, -5); if (only && id !== only) continue;
  const J = JSON.parse(fs.readFileSync(out + 'boss/' + f));
  let extra = 0; for (const p of J.parts) extra = Math.max(extra, p.f.length);
  const W = J.w * 2 + 20, H = J.h + 10, c = new C(W, H, '#1a1430');
  for (const p of J.parts) { if (p.vis) continue; const s = load(out + 'boss/' + p.f[0] + '.png'); c.blit(s, 5 + p.x, 5 + p.y); }
  // a destra: i fotogrammi alternativi di ogni parte, al loro posto
  for (const p of J.parts) { const s = load(out + 'boss/' + p.f[p.f.length - 1] + '.png'); c.blit(s, J.w + 15 + p.x, 5 + p.y); }
  const big = new C(W * S, H * S);
  for (let y = 0; y < H * S; y++) for (let x = 0; x < W * S; x++) big.d.set(c.get(Math.floor(x / S), Math.floor(y / S)), (y * W * S + x) * 4);
  big.save(out + 'ante_' + id + '.png');
  console.log(id, J.w, 'x', J.h, J.parts.map(p => p.n + ':' + p.f.length).join(' '));
}
