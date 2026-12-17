// La stanza sette della clinica (prologo, trentun anni prima) e le cifre delle sveglie digitali.
// Stesso stile di tutto il resto: gen_art.mjs li fa passare da C.finish() come gli altri oggetti.

// cifre 3x5 delle sveglie digitali (anche nello spot)
export const DIG = {
  '0': ['111', '101', '101', '101', '111'], '1': ['010', '110', '010', '010', '111'], '2': ['111', '001', '111', '100', '111'],
  '3': ['111', '001', '111', '001', '111'], '4': ['101', '101', '111', '001', '001'], '5': ['111', '100', '111', '001', '111'],
  '6': ['111', '100', '111', '101', '111'], '7': ['111', '001', '010', '010', '010'], '8': ['111', '101', '111', '101', '111'], '9': ['111', '101', '111', '001', '111'],
};
// "4:16" su un display che parte da (x, y): 13 pixel di larghezza, 5 di altezza
export function ora(c, x, y, s, col) {
  for (const ch of s) {
    if (ch === ':') { c.set(x + 1, y + 1, col).set(x + 1, y + 3, col); x += 3; continue; }
    DIG[ch].forEach((r, j) => [...r].forEach((b, i) => { if (b === '1') c.set(x + i, y + j, col); }));
    x += 4;
  }
}

export function clinica(body, P) {
  const O = '#12101c', VELO = '#6a5fd0', VELO2 = '#8f7fff';
  // il comodino con la sveglia digitale (prima e dopo il clic)
  const comodino = s => [20, 22, c => {
    c.rect(3, 9, 14, 13, '#b8bec6').rect(3, 9, 14, 1, '#d4d9de').rect(15, 10, 2, 12, '#9aa1aa');
    c.rect(4, 14, 11, 1, '#8e959e').rect(9, 16, 2, 1, '#6a7078');
    c.rect(2, 2, 16, 7, '#2a2a32').rect(3, 3, 14, 5, '#160808');
    ora(c, 4, 3, s, '#ff4a3a');
  }];
  // il lettino della clinica con lei che dorme: capelli sul cuscino, la fascia sugli occhi, coperta fino al mento
  const lettino7 = [34, 34, c => {
    c.rect(1, 1, 32, 6, '#b4bfc8').rect(2, 6, 30, 26, '#ffffff').rect(5, 8, 24, 7, '#e8eef2');
    c.ell(17, 12, 7.5, 5, '#c88a4a').rect(10, 12, 3, 5, '#c88a4a').rect(22, 12, 3, 4, '#a8703a');
    c.ell(17, 13, 4.5, 4.5, '#f3d8c8');
    c.rect(12, 11, 11, 2, VELO).rect(12, 11, 11, 1, VELO2);
    c.rect(16, 16, 2, 1, '#c8a090');
    c.rect(2, 18, 30, 14, '#dfe8ee').rect(2, 18, 30, 2, '#c8d4dc').rect(8, 22, 1, 8, '#ccd8e0').rect(24, 21, 1, 9, '#ccd8e0');
    c.rect(2, 32, 3, 2, '#8a98a4').rect(29, 32, 3, 2, '#8a98a4');
  }];
  // papà alla macchina da cucire, di profilo: la stoffa viola sotto l'ago, i polsini d'oro
  const cucitrice = [38, 30, c => {
    const pa = P.papa, me = body(pa, 'side', 0, true);
    // sedia
    c.rect(3, 9, 2, 13, '#4a3a30').rect(4, 19, 9, 2, '#5a4a3e').rect(4, 21, 1, 8, '#3a2c24').rect(12, 21, 1, 8, '#3a2c24');
    // lui, dalla vita in su
    for (let y = 0; y < 18; y++) for (let x = 0; x < 16; x++) { const p = me.get(x, y); if (p[3]) c.set(x + 1, y + 1, p); }
    // gambe piegate
    c.rect(8, 18, 7, 2, pa.pants).rect(13, 20, 2, 8, pa.pants).rect(13, 28, 4, 1, '#1d1a22');
    // tavolo
    c.rect(15, 16, 23, 2, '#8a6a4c').rect(15, 18, 23, 2, '#5a4030').rect(17, 20, 2, 10, '#4a3428').rect(35, 20, 2, 10, '#4a3428');
    // macchina da cucire
    c.rect(20, 13, 14, 3, '#2a2a32').rect(30, 5, 4, 8, '#2a2a32').rect(21, 5, 13, 3, '#2a2a32').rect(20, 7, 4, 5, '#2a2a32');
    c.rect(23, 6, 7, 1, '#d8b050').rect(31, 9, 2, 1, '#d8b050').rect(21, 12, 1, 2, '#d8d8e0');
    c.ell(35, 8, 2, 2.5, '#3c3c46').rect(26, 3, 2, 2, '#e8e0d0');
    // la stoffa
    c.rect(17, 14, 8, 2, VELO).rect(17, 14, 8, 1, VELO2).rect(16, 16, 3, 4, VELO).rect(16, 16, 1, 4, VELO2);
    // braccio teso verso l'ago, polsino d'oro
    c.rect(9, 13, 7, 2, pa.coat).rect(9, 13, 7, 1, '#3e425c').set(16, 14, '#e8c86a').rect(17, 13, 2, 2, pa.skin);
  }];
  // fogli attaccati al muro con lo scotch: una torre con l'orologio, un faro, una bilancia, uno bianco
  const disegni7 = [32, 16, c => {
    const foglio = (x, y) => c.rect(x, y, 7, 11, '#f2eee2').rect(x + 2, y - 1, 3, 2, '#e8d890');
    foglio(0, 3); c.rect(2, 6, 3, 7, '#b5654a').rect(3, 5, 1, 1, '#b5654a').ell(3.5, 7.5, 1.5, 1.5, '#f5f2e8').set(3, 7, O);
    foglio(8, 4); c.rect(10, 7, 3, 7, '#e8e8e8').rect(10, 9, 3, 1, '#c84a4a').rect(10, 12, 3, 1, '#c84a4a').rect(10, 6, 3, 1, '#2a2a30').rect(11, 5, 1, 1, '#ffd040').set(13, 5, '#ffe060').set(9, 5, '#ffe060');
    foglio(16, 2); c.rect(19, 4, 1, 7, '#5a4a40').rect(17, 5, 5, 1, '#5a4a40').rect(17, 7, 2, 1, '#c8a040').rect(20, 7, 2, 1, '#c8a040').rect(18, 11, 3, 1, '#5a4a40');
    foglio(24, 4);
  }];
  // la finestra di notte: palazzi lontani, sette finestre accese, la luna
  const finestra7 = [26, 22, c => {
    c.rect(0, 0, 26, 22, '#3e4350').rect(2, 2, 22, 18, '#18203a').rect(2, 2, 22, 7, '#22305a');
    c.ell(19, 5, 2.2, 2.2, '#e8e4d0').ell(20.2, 4.2, 1.7, 1.7, '#22305a');
    c.rect(2, 12, 5, 8, '#0c1020').rect(7, 9, 4, 11, '#0e1426').rect(11, 13, 6, 7, '#0c1020').rect(17, 10, 7, 10, '#0e1426');
    for (const [x, y] of [[3, 14], [5, 17], [8, 13], [9, 16], [15, 15], [19, 13], [22, 17]]) c.set(x, y, '#ffd98a');
    c.rect(12, 2, 2, 18, '#3e4350').rect(2, 10, 22, 2, '#3e4350');
  }];
  // un pezzo del mare dipinto sul muro: la barca vuota e un gabbiano storto (quello fatto da lei)
  const murale_barca = [22, 14, c => {
    c.poly([[3, 9], [19, 9], [16, 13], [6, 13]], '#8a5a3c').rect(4, 9, 15, 1, '#a8704a');
    c.rect(11, 2, 1, 7, '#5a4030').poly([[12, 2], [12, 8], [17, 8]], '#f2f0e8');
    c.set(2, 3, '#f2f2f2').set(3, 2, '#f2f2f2').set(4, 3, '#f2f2f2').set(5, 1, '#f2f2f2');
  }];
  // Ivo nel suo letto, a occhi aperti, dopo lo spot (prologo): prima girato verso la stanza, poi dall'altra parte
  const lettoBase = c => { c.rect(1, 1, 32, 8, '#6b4630').rect(2, 7, 30, 25, '#e8e4dc').rect(5, 9, 11, 6, '#ffffff').rect(18, 9, 11, 6, '#ffffff'); };
  const coperta = (c, x0) => { c.rect(2, 17, 30, 15, '#4a6aa8').rect(2, 17, 30, 2, '#6a8ac8').rect(2, 29, 30, 3, '#3a5590').poly([[x0, 18], [x0 + 4, 16], [x0 + 14, 16], [x0 + 18, 18], [x0 + 18, 24], [x0, 24]], '#5577b8').line(x0 + 3, 21, x0 + 15, 22, '#4462a0'); };
  const letto_ivo = [34, 34, c => {
    lettoBase(c);
    c.ell(10.5, 12.5, 4, 4, '#d9b9a4').rect(6, 8, 9, 3, '#23202c').set(6, 11, '#23202c').set(14, 11, '#23202c').set(8, 7, '#23202c').set(12, 7, '#23202c');
    c.set(9, 12, O).set(12, 12, O).set(9, 13, '#b89884').set(12, 13, '#b89884');
    coperta(c, 3);
    c.rect(15, 18, 6, 2, '#cfd2d8').rect(21, 18, 2, 2, '#d9b9a4');
  }];
  const letto_ivo2 = [34, 34, c => {
    lettoBase(c);
    c.ell(10.5, 12.5, 4, 4, '#23202c').set(8, 8, '#2e2a38').set(13, 9, '#2e2a38').set(14, 13, '#d9b9a4');
    coperta(c, 5);
  }];
  return { comodino416: comodino('4:16'), comodino417: comodino('4:17'), lettino7, cucitrice, disegni7, finestra7, murale_barca, letto_ivo, letto_ivo2 };
}
