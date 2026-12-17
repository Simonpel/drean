// (12/12, chiesto da pt 17) Il carretto a mano del Mercato delle Ore, visto di lato: due ruote di legno, le stanghe
// che sporgono a sinistra, carico di orologi e sveglie. Corre sulle strade di mer_vie (lo specchio lo fa world.gd).
// Uso da solo: node tools/art_carretto.mjs <file.png>   (gen_art.mjs lo disegna in assets/props/carretto.png)
import { C } from './canvas.mjs';
const OL = '#12101c';
export function carretto() {
  const c = new C(34, 24), L = '#8a5a3a', LD = '#5a3a24', LL = '#a87448', Q = '#f5f0e0', QD = '#c8c0a8', OT = '#d9a93f', N = '#3a3028';
  c.line(9, 15, 0, 12, LD, 2).line(9, 17, 1, 15, L, 2).rect(0, 11, 2, 2, LL);   // le stanghe, con l'impugnatura
  c.rect(8, 12, 25, 7, L).rect(8, 12, 25, 1, LL).rect(8, 18, 25, 1, LD);   // il pianale
  for (const x of [14, 21, 27]) c.rect(x, 13, 1, 5, LD);   // le assi
  // il carico: quadranti tondi di misure diverse, una sveglia con le campane
  const quad = (x, y, r) => { c.ell(x, y, r + 1, r + 1, N).ell(x, y, r, r, Q).ell(x + .5, y + .5, r - 1, r - 1, QD).ell(x - .5, y - .5, r - 1, r - 1, Q); c.line(x, y, x, y - r + 1, N).line(x, y, x + r - 2, y, N); };
  quad(13, 8, 3.5); quad(28, 8, 3); quad(21, 6, 4.5);
  c.ell(17, 1.5, 1.5, 1.2, OT).ell(25, 1.5, 1.5, 1.2, OT);   // le campane della sveglia
  c.rect(10, 10, 3, 2, OT).rect(31, 9, 2, 3, '#7a5a9a');   // un cassettino d'ottone, una sveglia viola di traverso
  // le ruote, di legno coi raggi
  for (const x of [13, 27]) { c.ell(x, 19, 4.5, 4.5, LD).ell(x, 19, 3.5, 3.5, L); c.line(x - 3, 19, x + 3, 19, LD).line(x, 16, x, 22, LD).ell(x, 19, 1, 1, N).set(x - 2, 17, LL); }
  return c.finish(OL, true);
}
if (process.argv[1] && process.argv[1].endsWith('art_carretto.mjs') && process.argv[2]) carretto().save(process.argv[2]);
