// La presentazione in PDF (in inglese, 16:9). Uso: node tools/presentazione.mjs
// Schermate in build/presentazione/schermate (480x270); esce build/presentazione/DREAN_presentation.pdf (stampato con Chrome senza finestra).
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..'), DIR = path.join(ROOT, 'build', 'presentazione'), IMG = path.join(DIR, 'img');
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
fs.mkdirSync(IMG, { recursive: true });
const ff = (...a) => execFileSync('ffmpeg', ['-y', '-loglevel', 'error', ...a], { maxBuffer: 1e9 });
// ogni schermata ingrandita 4 volte a pixel netti (nei PDF l'ingrandimento lo farebbe il lettore, sfumando); crop = w:h:x:y
const img = (n, crop, src = path.join(DIR, 'schermate', n + '.png')) => {
  const o = `${n}${crop ? '_' + crop.replaceAll(':', '_') : ''}.png`;
  ff('-i', src, '-vf', (crop ? `crop=${crop},` : '') + 'scale=iw*4:ih*4:flags=neighbor', path.join(IMG, o));
  return 'img/' + o;
};
const esc = s => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
// ---------------------------------------------------------------- titoli col font del gioco (assets/font.png, celle 8x12)
const F = JSON.parse(fs.readFileSync(path.join(ROOT, 'assets/font.json'))), FP = ff('-i', path.join(ROOT, 'assets/font.png'), '-f', 'rawvideo', '-pix_fmt', 'rgba', '-');
function px(t, s = 6, cls = '') {
  let x = 0, d = '';
  for (const c of t) {
    const i = F.chars.indexOf(c); if (i < 0) throw new Error('manca nel font: ' + c);
    for (let v = 0; v < 12; v++) for (let u = 0; u < 8; u++) if (FP[(((i >> 4) * 12 + v) * 128 + (i & 15) * 8 + u) * 4 + 3] > 127) d += `M${x + u} ${v}h1v1h-1z`;
    x += F.widths[i];
  }
  return `<svg class="px ${cls}" role="img" aria-label="${esc(t)}" width="${x * s}" height="${12 * s}" viewBox="0 0 ${x} 12" shape-rendering="crispEdges"><path d="${d}"/></svg>`;
}
const H = (...r) => `<h1>${r.map(t => px(t, 5)).join('')}</h1>`;
// ---------------------------------------------------------------- un livello: a sinistra il testo, a destra quello che si vede
const mt = fs.readFileSync(path.join(ROOT, 'data/maps/1_domenica.txt'), 'utf8').replaceAll('\r', '').split('---\n')[1].trimEnd().split('\n');
const TC = { '#': '#8d83bf', '=': '#a3701f', '.': '#3f8a4c', '%': '#b23a2e', w: '#2f7296' };
const mappa = () => {
  let o = '';
  for (let y = 0; y < 17; y++) for (let x = 0; x < 24; x++) { const c = mt[y][x]; o += `<text x="${x * 32 + 16}" y="${y * 32 + 24}" fill="${TC[c] ?? '#221c44'}" ${TC[c] ? '' : 'font-weight="700"'}>${esc(c)}</text>`; }
  return `<svg class="testo" width="768" height="544">${o}</svg>`;
};
// ---------------------------------------------------------------- un tema come rullo di pianoforte
const N = { c: 0, d: 2, e: 4, f: 5, g: 7, a: 9, b: 11 }, midi = s => { const m = /^([a-g])([#b]?)(\d)$/.exec(s); return 12 * +m[3] + N[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0); };
function rullo(str, col, w = 1480, h = 96) {
  const t = str.split(/[\s|]+/).filter(Boolean), ev = []; t.forEach((k, i) => { if (k === '-') ev.at(-1).d++; else if (k !== '.') ev.push({ m: midi(k), i, d: 1 }); });
  const lo = Math.min(...ev.map(e => e.m)), hi = Math.max(...ev.map(e => e.m)), q = w / t.length, r = h / (hi - lo + 1);
  return `<svg width="${w}" height="${h}" class="rullo">${ev.map(e => `<rect x="${e.i * q}" y="${(hi - e.m) * r}" width="${e.d * q - 4}" height="${Math.max(r - 1, 6)}" fill="${col}"/>`).join('')}</svg>`;
}
const audio = fs.readFileSync(path.join(ROOT, 'tools/gen_audio.mjs'), 'utf8'), brace = /const BRACE = '([^']+)'/.exec(audio)[1], ninna = /const ANDREA_M = '([^']+)'/.exec(audio)[1];
const cuce = (a, b, c) => `${a} ${a} ${a} ${a} ${a} ${a} ${b} - ${c} - - - . . . .`;
// ---------------------------------------------------------------- Clara a pezzi
const CL = JSON.parse(fs.readFileSync(path.join(ROOT, 'assets/boss/clara.json')));
const pezzo = n => img('clara_' + n, '', path.join(ROOT, 'assets/boss', `clara_${n}.png`));
const intera = s => `<div class="clara" style="width:${CL.w * s}px;height:${CL.h * s}px">${CL.parts.filter(p => p.n !== 'copia').map(p => { const b = fs.readFileSync(path.join(ROOT, 'assets/boss', p.f[0] + '.png')); return `<img src="${pezzo(p.f[0].slice(6))}" style="left:${p.x * s}px;top:${p.y * s}px;width:${b.readUInt32BE(16) * s}px">`; }).join('')}</div>`;
const codice = `function clara() {
  const R = new Rig('clara', 168, 126), cx = 84;
  ...
  R.part('braccio_s', [0, 1].map(f => c => {
    limb(c, cx - 22, 64, cx - 40, 78, 9, ABITO);
    limb(c, cx - 40, 78, cx - 56, 70, 7, PELLE);
    vol(c, m => m.ell(cx - 64, 63, 15, 8, '#fff'),
      R4('#5a2a14', '#8a4a22', '#b86a34', '#e09050'),
      { sw: 3, lw: 2 });
    for (let i = 0; i < 4; i++)
      c.line(cx - 72 + i * 5, 58, cx - 74 + i * 5, 68, '#5a2a14');
    ...
  }), { a: 'dondola', amp: 1, sp: 1.5, fa: 'ciclo', fps: 3 });`;

const fetta = (n, crop, t) => `<figure><div style="background-image:url(${img(n, crop)})"></div><figcaption>${px(t, 3)}</figcaption></figure>`;
const boss = (n, t, d) => `<figure><img src="${img(n, '480:244:0:0')}"><figcaption><b>${t}</b> ${d}</figcaption></figure>`;
const P = [];
P.push(`<section class="notte cop"><img src="${img('titolo', '480:200:0:0')}"><p class="grande">A narrative RPG about the company that owns everyone's sleep.</p><p class="firma">A game by Simone Pellegrini<span>Godot 4.5. Playable in English and Italian.</span></p></section>`);
P.push(`<section class="notte strada"><img src="${img('strada', '480:204:0:38')}"><div class="due"><p>Thirty-one years ago DREAN invented the Veil, a band of cloth that keeps you conscious while you dream. Now almost eleven billion people live down there, with their bodies in numbered bunks. Staying awake is a subscription, and about four hundred people can afford it.</p><p>You play Ivo Lenti, Auditor, third level. He goes into the dreams of people who ask questions and calms them down. He does the job badly on purpose, because he wants to bring the company down from the inside.</p></div></section>`);
P.push(`<section class="notte luoghi">${fetta('domenica', '116:240:196:24', 'Sunday')}${fetta('mareferma', '116:240:168:24', 'Stillsea')}${fetta('mercato_a', '116:240:208:24', 'Hour Market')}${fetta('scuola_a', '116:240:160:24', 'Archive')}${fetta('bianco', '116:240:20:24', 'White Ward')}<p>Each chapter is somebody's dream, with its own people, its own enemies and its own rule. Two more chapters come after these five. They are left out of this document on purpose.</p></section>`);
P.push(`<section class="notte scelta">${H('One job, five times')}<div class="lato"><img src="${img('scelta')}"><div><p>Olmo has been living in a Sunday for eleven years, with a copy of his dead wife. He asks Ivo what day it is.</p><p>The game doesn't mark one answer as the kind one. You find out later what you did to him, when you go back to visit.</p></div></div><ol><li><b>The order.</b> The Director gives you a name.</li><li><b>The descent.</b> You put the Veil on and go looking for them.</li><li><b>The person.</b> You talk, you fight if you have to, and you decide.</li><li><b>The report.</b> You write down what happened. You can lie, and the company keeps count.</li></ol></section>`);
P.push(`<section class="notte occhi">${H('Press X to close your eyes')}<div class="tre">${[['mare', 'Stillsea', 'The boat only moves while you aren’t looking. Bridges appear.'], ['mercato', 'Hour Market', 'Time stops, carts included. Cross the street blind.'], ['bianco', 'White Ward', 'Open, there is only fog. Closed, you can see the walls.']].map(([n, t, d]) => `<figure><img src="${img(n + '_a')}"><img src="${img(n + '_c')}"><figcaption><b>${t}.</b> ${d}</figcaption></figure>`).join('')}</div><p>They stay shut for about three seconds. The same key works in fights.</p></section>`);
P.push(`<section class="notte lotta">${H('Fights happen inside an eye')}<div class="coppia"><figure><img src="${img('scontro')}"><figcaption>On your turn you read what the enemy is doing and pick how to behave. Say the right thing at the right moment and their Lucidity goes up. When it is full, you can wake them.</figcaption></figure><figure><img src="${img('b_clara', '480:244:0:0')}"><figcaption>On their turn you are the iris. Move out of the way, or blink and let the shot go through you. The eyelids need time to recover, so you can't blink at everything.</figcaption></figure></div><p>You never have to kill anyone. Whoever you wake is still there when you return, and some of them come to help at the end.</p></section>`);
P.push(`<section class="notte boss">${H('Every boss changes one rule')}<div class="griglia">${boss('b_guardamare', 'Seawatch', 'hunts you with a lighthouse beam. With your eyes shut it can’t see you.')}${boss('b_banco', 'The House', 'is a slot machine. Each blink stops a reel, and it cheats.')}${boss('b_prof', 'The Teacher', 'calls the register. Blink when she says your name and you get the chalk.')}${boss('b_clara', 'Clara', 'throws dinner at you. Some of the plates are worth catching.')}${boss('b_fermo', 'Fermo', 'sends a second iris that retraces your steps and mines them.')}<p>There are nine bosses. The other four are in the part of the story that stays out of this document.</p></div></section>`);
// ------------------------------------------------------------ come e' fatto
P.push(`<section class="foglio chi">${H('Who did what')}<div class="colonne"><div><h2>Simone Pellegrini</h2><ul><li>The original idea: the company, the Veil, a man working against his employer, and the choice at the end.</li><li>Direction: which proposals go in, which get thrown out, and when something isn't good enough.</li><li>The rules for the writing: people talk like people, nobody explains the plot, nobody repeats a line.</li><li>Playing it, sending screenshots of what was wrong, and asking for the same mistake to be found everywhere else.</li></ul></div><div><h2>Claude, through Claude Code</h2><ul><li>All the code: the game, the tools and the tests.</li><li>The programs that draw the pixel art and the ones that synthesise the music and the sounds.</li><li>The dialogue, the maps and the plot details, written to that brief and rewritten after feedback.</li><li>The English version, puns included.</li><li>The trailer edit and this document.</li></ul></div></div><p class="nota">No image or music generator was used. The typeface in the game is the open 5×7 font from Adafruit GFX.</p></section>`);
P.push(`<section class="foglio disegno">${H('The pictures are programs')}<div class="lato"><div><pre>${esc(codice)}</pre><p class="did">From tools/art_boss.mjs, shortened. This is the arm with the roast.</p></div><div class="ris">${intera(4)}</div></div><div class="due"><p>Claude can't paint, but it can write code that puts down one pixel at a time. A small drawing library holds the shapes, and every sprite goes through the same last step, which adds a one-pixel outline and light from the top left.</p><p>Bosses are drawn in separate parts, so the game can make them breathe, blink and move their mouths when they speak. Running the script again gives the same files, so a fix to one face doesn't disturb the others.</p></div></section>`);
P.push(`<section class="foglio livello">${H('The levels are text')}<div class="mezzo">${mappa()}<div style="background-image:url(${img('mappa', '384:272:384:0')})"></div></div><div class="due"><p>This is one map, Bell Avenue. The left half is the file, the right half is what the game makes of it. One character is one tile, and a list under the grid says who stands where and what they say.</p><p>The story is text as well, in a small scripting language with conditions, choices and lines that change on each visit. Plain files are easy for an AI to write and easy for a person to check.</p></div></section>`);
P.push(`<section class="foglio suono">${H('The music is written as notes')}<div class="temi"><div><h2>Brace, a barefoot woman on the roof</h2>${rullo(brace, '#c4501c')}</div><div><h2>Norden, who runs the company: a sewing machine</h2>${rullo(cuce('b4', 'a4', 'g4') + ' ' + cuce('c#5', 'b4', 'a4') + ' ' + cuce('b4', 'a4', 'g4') + ' ' + cuce('c#5', 'b4', 'a4'), '#8a2436', 1480, 60)}</div><div><h2>A lullaby you hear in pieces all through the game</h2>${rullo(ninna, '#5a4cc0')}</div></div><div class="due"><p>One script synthesises the soundtrack from scores like these: 18 tracks, the ambiences and the effects. Three letters of DREAN are also notes, D, E and A, and the main theme is built on them.</p><p>The first version kept time like a computer. Now every note lands up to four milliseconds early or late and a little louder or softer, and the whole mix goes through a reverb.</p></div></section>`);
P.push(`<section class="foglio costruito">${H('How it is built')}<table><tr><th>Written as text</th><td>54 maps, the dialogue, 33 enemies (9 of them bosses). The English version is a dictionary of 3,927 lines laid over the Italian, so both languages share the same logic and the same saves.</td></tr><tr><th>Made by scripts</th><td>Sprites, portraits, bosses in parts, interface, music, ambiences, effects. Node.js, no libraries.</td></tr><tr><th>The game</th><td>Godot 4.5.1 and about 7,000 lines of GDScript: world, dialogue, fights, boss rules, saves. It renders at 480×270 and scales up in whole steps to keep the pixels even. Six shaders handle the eyelids, the light and the fall into sleep.</td></tr><tr><th>The result</th><td>One Windows .exe of about 135 MB that runs offline.</td></tr></table></section>`);
P.push(`<section class="foglio prove">${H('Checking the work')}<div class="colonne"><div><h2>What the machine checks</h2><ul><li>A bot plays the whole story, from the first room to both endings.</li><li>Another one presses random keys on every map and reports crashes and places where the game gets stuck.</li><li>One talks to every character nine times and fails if anybody repeats a line.</li><li>A simulated player measures how much each fight hurts, chapter by chapter.</li></ul></div><div><h2>What it missed</h2><ul><li>The tests passed while the introduction was invisible, hidden behind a closed eyelid.</li><li>Two Claude sessions worked on the same file and one erased the other's work.</li><li>Several of the common enemies had the same little face.</li><li>The clock tower could only be seen from inside the tower.</li></ul></div></div><p class="nota">After that, every change is also looked at on screen. One document records the rules, the decisions and the mistakes, and each new session has to read it before touching anything.</p></section>`);
P.push(`<section class="notte fine"><img src="${img('tetto', '480:200:0:60')}">${H('Where it stands')}<div class="due"><p>DREAN can be played from the beginning to either ending, in English or Italian, with a short part after the credits. It is meant to last three to four hours.</p><p>What it needs now is people: players who have never seen it, to find out if the difficulty is right, and a native speaker to read the English.</p></div></section>`);

const css = `@page{size:1600px 900px;margin:0}*{box-sizing:border-box;margin:0;padding:0}body{font:400 27px/1.42 Bahnschrift,'Segoe UI',sans-serif;-webkit-print-color-adjust:exact;print-color-adjust:exact}
section{width:1600px;height:900px;position:relative;overflow:hidden;page-break-after:always;break-after:page;padding:56px 60px}section:last-child{page-break-after:auto;break-after:auto}
.notte{background:#06050f;color:#e6e1f4}.foglio{background:#e3def6;color:#221c44}
img{display:block;image-rendering:pixelated}h1{margin:0 0 30px;line-height:0}.px{display:block}.px path{fill:currentColor}.notte h1{color:#ffb45c}.foglio h1{color:#4a3cb0}
h2{font-weight:600;font-size:30px;line-height:1.25;margin-bottom:18px}.due{display:grid;grid-template-columns:1fr 1fr;gap:64px}p,li,figcaption,td{text-wrap:pretty}b{font-weight:600}.notte b{color:#ffb45c}
.cop{padding:0}.cop img{width:1440px;margin:48px auto 0}.cop .grande{font-size:40px;line-height:1.2;margin:34px 80px 0}.cop .firma{margin:26px 80px 0;display:flex;justify-content:space-between;color:#ffb45c}.cop span{color:#a79fc6}
.strada{padding:0}.strada img{width:1600px}.strada .due{padding:32px 60px 0;font-size:25px;line-height:1.38}.strada img{height:660px;object-fit:cover;object-position:50% 40%}
.luoghi{padding:0;display:grid;grid-template-columns:repeat(5,1fr);gap:0 6px;align-content:start}.luoghi figure div{height:662px;background-size:cover;background-position:center;image-rendering:pixelated}.luoghi figcaption{padding:20px 0 0 22px;color:#ffb45c}.luoghi p{grid-column:1/-1;padding:24px 60px 0 22px}
.lato{display:grid;grid-template-columns:960px 1fr;gap:48px}.scelta .lato img{width:960px;height:540px}.scelta .lato p+p{margin-top:24px}.scelta h1{margin-bottom:22px}.scelta section{}.scelta ol{list-style:none;display:grid;grid-template-columns:repeat(4,1fr);gap:40px;margin-top:30px;font-size:23px;line-height:1.35}.scelta ol b{display:block}
.tre{display:grid;grid-template-columns:repeat(3,480px);justify-content:space-between}.tre img{width:480px;height:270px}.tre img+img{margin-top:8px}.tre figcaption{margin-top:16px;font-size:24px;line-height:1.35}.occhi>p{margin-top:18px;color:#a79fc6;font-size:24px}.occhi h1{margin-bottom:22px}.occhi{padding-top:40px}
.coppia{display:grid;grid-template-columns:720px 720px;justify-content:space-between}.coppia img{width:720px;height:405px;object-fit:cover;object-position:top}.coppia figcaption{margin-top:20px;font-size:25px}.lotta>p{margin-top:34px;color:#ffb45c}
.griglia{display:grid;grid-template-columns:repeat(3,480px);justify-content:space-between;row-gap:24px}.griglia img{width:480px;height:244px}.griglia figcaption{margin-top:10px;font-size:22px;line-height:1.32}.griglia p{align-self:center;padding:0 30px 80px;color:#a79fc6}.boss h1{margin-bottom:22px}.boss{padding-top:40px}
ul{list-style:none}.colonne{display:grid;grid-template-columns:1fr 1fr;gap:72px}.colonne li{padding:14px 0;border-top:2px solid #b9b0e2;font-size:28px;line-height:1.36}.nota{position:absolute;left:60px;right:60px;bottom:48px;color:#4a3cb0}
.disegno .lato{grid-template-columns:780px 1fr;gap:20px}.disegno pre{font:400 19px/1.45 Consolas,monospace;background:#1a1533;color:#dcd5f6;padding:26px 28px;overflow:hidden}.did{font-size:21px;margin-top:12px;color:#4a3cb0}.clara{position:relative;margin:0 auto}.clara img{position:absolute}.disegno .due{margin-top:26px;font-size:24px;line-height:1.38}.disegno h1{margin-bottom:24px}.disegno{padding-top:44px}
.mezzo{display:flex}.mezzo div{width:768px;height:544px;background-size:100% 100%;image-rendering:pixelated}.testo{background:#f3f0fc}.testo text{font:20px Consolas,monospace;text-anchor:middle}.livello .due{margin-top:30px;font-size:24px;line-height:1.38}.livello h1{margin-bottom:22px}.livello{padding:40px 32px}
.temi>div{margin-bottom:26px}.temi h2{font-size:25px;margin-bottom:12px}.rullo{display:block;border-left:3px solid #221c44}.suono .due{margin-top:34px;font-size:25px}
table{border-collapse:collapse;width:100%}th,td{text-align:left;vertical-align:top;padding:32px 0;font-size:31px;border-top:2px solid #b9b0e2}th{width:360px;font-weight:600;color:#4a3cb0}
.fine{padding:0}.fine img{width:1600px;height:540px;object-fit:cover;object-position:50% 60%}.fine h1{margin:38px 60px 20px}.fine .due{padding:0 60px}`;
fs.writeFileSync(path.join(DIR, 'index.html'), `<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>DREAN - Presentation</title><style>${css}</style></head><body>${P.join('\n')}</body></html>`);
execFileSync(CHROME, ['--headless=new', '--disable-gpu', '--no-pdf-header-footer', '--allow-file-access-from-files', '--user-data-dir=' + path.join(process.env.TEMP, 'drean_chrome'), '--print-to-pdf=' + path.join(DIR, 'DREAN_presentation.pdf'), pathToFileURL(path.join(DIR, 'index.html')).href], { stdio: 'ignore', timeout: 120000 });
console.log('pagine', P.length, 'MB', (fs.statSync(path.join(DIR, 'DREAN_presentation.pdf')).size / 1048576).toFixed(1));
