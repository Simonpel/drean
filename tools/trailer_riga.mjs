// Mette tools/trailer_monta.lua in una riga sola, da incollare nella console di DaVinci Resolve (che non legge file).
// Uso: node tools/trailer_riga.mjs [esporta]    -> scrive build/trailer/monta_riga.lua e lo copia negli appunti
import fs from 'node:fs';
import { execSync } from 'node:child_process';
const ROOT = new URL('../', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1').replaceAll('%20', ' ');
let s = fs.readFileSync(ROOT + 'tools/trailer_monta.lua', 'utf8');
if (process.argv[2] === 'esporta') s = s.replace('local ESPORTA = false', 'local ESPORTA = true');
const righe = [];
for (let r of s.split(/\r?\n/)) {
  // toglie i commenti «--» fuori dalle stringhe
  let fuori = '', q = null;
  for (let i = 0; i < r.length; i++) {
    const c = r[i];
    if (q) { fuori += c; if (q === ']]' ? r.startsWith(']]', i) && (fuori += ']', i++, true) : c === q) q = null; continue; }
    if (c === '"' || c === "'") { q = c; fuori += c; continue; }
    if (r.startsWith('[[', i)) { q = ']]'; fuori += '[['; i++; continue; }
    if (r.startsWith('--', i)) break;
    fuori += c;
  }
  fuori = fuori.trim();
  if (fuori) righe.push(fuori);
}
const una = righe.join(' ');
fs.writeFileSync(ROOT + 'build/trailer/monta_riga.lua', una);
execSync('clip', { input: una });
console.log(una.length, 'caratteri, negli appunti');
