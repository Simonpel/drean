// Sostituisce (o aggiunge) intere etichette negli script. Uso: node tools/sostituisci_parlate.mjs file.txt [script_per_le_nuove.txt]
import fs from 'node:fs';
const [, , patch, nuovo = '0_veglia.txt'] = process.argv, dir = new URL('../data/script/', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1').replaceAll('%20', ' ');
const parse = t => { const m = new Map(); let k = null; for (const l of t.replaceAll('\r', '').split('\n')) { if (l.startsWith('::')) { k = l.slice(2).trim(); m.set(k, []); } else if (k) m.get(k).push(l); } return m; };
const P = parse(fs.readFileSync(patch, 'utf8')); let fatte = 0;
for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.txt'))) {
  const out = []; let salta = false;
  for (const l of fs.readFileSync(dir + f, 'utf8').replaceAll('\r', '').split('\n')) {
    if (l.startsWith('::')) { const k = l.slice(2).trim(); salta = P.has(k); out.push(l); if (salta) { const b = P.get(k).join('\n').trimEnd(); out.push(b); if (!/(^|\n)(end|->.*)$/.test(b) && !/\n>[^\n]*$/.test(b)) out.push(b.includes('--') || b.includes('~~') ? (b.includes('\n==') ? 'end' : '==\nend') : 'end'); P.delete(k); fatte++; } continue; }
    if (l.startsWith('//')) salta = false;
    if (!salta) out.push(l);
  }
  fs.writeFileSync(dir + f, out.join('\n').replace(/\n{3,}/g, '\n\n'));
}
let add = ''; for (const [k, b] of P) { const t = b.join('\n').trimEnd(), fine = /(^|\n)(end|->.*)$/.test(t) || /\n>[^\n]*$/.test(t) || k.startsWith('gesti_'); add += `\n:: ${k}\n${t}\n${fine ? '' : (/^(--|~~)$/m.test(t) && !/^==$/m.test(t) ? '==\n' : '') + 'end\n'}`; }
if (add) fs.appendFileSync(dir + nuovo, add);
console.log(`sostituite ${fatte}, aggiunte ${[...P.keys()].join(', ') || 'nessuna'}`);
