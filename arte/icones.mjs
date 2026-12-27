// SPDX-License-Identifier: GPL-3.0-only
// Desenha os icones Lucide (contorno, traco unico) e a marca do Rydeme DRIVER em PNG.
import sharp from "sharp";
import { mkdirSync } from "node:fs";
const saida = process.argv[2];
mkdirSync(saida, { recursive: true });
const nomes = ["power", "wallet", "star", "user", "route", "map-pin", "flag", "car", "motorbike", "circle-check", "x", "clock",
  "message-square", "triangle-alert", "arrow-left", "arrow-up", "arrow-down", "timer", "leaf", "crown", "badge-check",
  "camera", "siren", "trophy", "target", "sliders-horizontal", "store", "landmark", "banknote", "gamepad-2",
  "utensils", "shopping-bag", "scissors", "dumbbell", "bed-double", "ticket", "plane"];
const xml = (nos) => nos.map(([t, a]) => `<${t} ${Object.entries(a).filter(([k]) => k !== "key")
  .map(([k, v]) => `${k}="${v}"`).join(" ")}/>`).join("");
for (const n of nomes) {
  const { __iconNode } = await import(`lucide-react/dist/esm/icons/${n}.js`);
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">${xml(__iconNode)}</svg>`;
  await sharp(Buffer.from(svg), { density: 72 }).resize(48, 48).png().toFile(`${saida}/${n}.png`);
}
// Botoes do rodape: Xbox, PlayStation e teclado, no mesmo traco dos icones.
const no = "M9.5 3h5v6.5H21v5h-6.5V21h-5v-6.5H3v-5h6.5z";
const aro = `<circle cx="12" cy="12" r="9.5"/>`, tc = `<rect x="2.5" y="2.5" width="19" height="19" rx="4"/>`;
const botoes = {
  bt_direcional: `<path d="${no}"/><path d="M12 5.2v2.6M12 16.2v2.6"/>`,
  bt_a: `${aro}<path d="M8.4 16.4 12 7.4l3.6 9M9.7 13.4h4.6"/>`,
  bt_b: `${aro}<path d="M9.3 7.6v8.8h3.3a2.3 2.3 0 0 0 0-4.6H9.3h2.9a2.1 2.1 0 0 0 0-4.2z"/>`,
  bt_cruz: `${aro}<path d="m8.4 8.4 7.2 7.2M15.6 8.4l-7.2 7.2"/>`,
  bt_circulo: `${aro}<circle cx="12" cy="12" r="4.6"/>`,
  tc_cima: `${tc}<path d="m8.5 11.5 3.5-3.5 3.5 3.5M12 8v8"/>`,
  tc_baixo: `${tc}<path d="m8.5 12.5 3.5 3.5 3.5-3.5M12 16V8"/>`,
  tc_enter: `${tc}<path d="M16.5 7.5v5h-9M10 10l-2.5 2.5L10 15"/>`,
  tc_voltar: `${tc}<path d="M16.5 12h-9M10.5 9l-3 3 3 3"/>`,
};
for (const [n, p] of Object.entries(botoes))
  await sharp(Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">${p}</svg>`), { density: 72 }).png().toFile(`${saida}/${n}.png`);
const marca = `<path d="M94 146V118c0-26 16-42 42-42h22" fill="none" stroke="#fff" stroke-width="27" stroke-linecap="round" stroke-linejoin="round"/><circle cx="94" cy="150" r="17" fill="#f36fa8"/>`;
const circulo = `<circle cx="128" cy="128" r="124" fill="#2b2b45"/><circle cx="128" cy="128" r="118" fill="none" stroke="#fff" stroke-width="5"/>`;
await sharp(Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256">${circulo}${marca}</svg>`)).png().toFile(`${saida}/marca.png`);
