// Draws the icon and the store banner: node tool/store/art.js
// (needs Playwright with Chromium). Google Play asks for an icon with an alpha
// channel: convert store/icon-512.png PNG32:store/icon-512.png adds it.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '../..');
const data = (f, type) =>
  `data:${type};base64,${fs.readFileSync(path.join(root, f)).toString('base64')}`;
const font = data('assets/fonts/LilitaOne-Regular.ttf', 'font/ttf');
const deck = data('assets/images/cards_casino.webp', 'image/webp');

const css = `
@font-face { font-family: Lilita; src: url(${font}) }
* { margin: 0; box-sizing: border-box } body { overflow: hidden; background: transparent }
.stage { position: relative; overflow: hidden; font-family: Lilita }
.cloth { background: radial-gradient(circle at 50% 42%, #2aa06c, #0e5a3a 62%, #07331f) }
.letter { position: absolute; background: #fff; border: 3.5px solid #2a1408; border-radius: 13px;
  width: 96px; height: 134px; display: flex; align-items: center; justify-content: center;
  font-size: 106px; line-height: 1; box-shadow: 0 7px 8px #0008 }
.word { position: absolute; color: #ffc93c; -webkit-text-stroke: 18px #2a1408; paint-order: stroke fill;
  filter: drop-shadow(0 8px 0 #2a1408) }
.card { position: absolute; width: 250px; height: 355px; border-radius: 14px;
  background: url(${deck}); box-shadow: 0 10px 18px #0009; transform-origin: 50% 130% }`;

// C and G on a 240 square, as in the title of the game.
const letters = (
  scale,
  x,
  y,
) => `<div style="position:absolute;left:${x}px;top:${y}px;transform-origin:0 0;transform:scale(${scale})">
  <div class="letter" style="left:28px;top:48px;color:#d8232a;transform:rotate(-9deg)">C</div>
  <div class="letter" style="left:113px;top:56px;color:#15171c;transform:rotate(8deg)">G</div></div>`;
const stage = (w, h, inner, cls = '', style = '') =>
  `<style>${css}</style><div class="stage ${cls}" style="width:${w}px;height:${h}px;${style}">${inner}</div>`;
// A card of the deck: column and row of the sheet.
const card = (col, row, style) =>
  `<div class="card" style="background-position:${-(col * 258 + 4)}px ${-(row * 363 + 4)}px;${style}"></div>`;

const res = 'android/app/src/main/res';
const shots = [
  // The corners are cut by Google Play.
  [
    'store/icon-512.png',
    512,
    512,
    stage(512, 512, letters(512 / 240, 0, 0), 'cloth'),
    true,
  ],
];
for (const [name, k] of [
  ['mdpi', 1],
  ['hdpi', 1.5],
  ['xhdpi', 2],
  ['xxhdpi', 3],
  ['xxxhdpi', 4],
]) {
  const old = 48 * k,
    full = 108 * k;
  shots.push([
    `${res}/mipmap-${name}/ic_launcher.png`,
    old,
    old,
    stage(
      old,
      old,
      letters(old / 240, 0, 0),
      'cloth',
      `border-radius:${old * 0.2}px`,
    ),
    true,
  ]);
  // Phones may keep only the middle 66 of 108.
  const s = (full * 0.66) / 240;
  shots.push([
    `${res}/mipmap-${name}/ic_launcher_foreground.png`,
    full,
    full,
    stage(full, full, letters(s, (full - 240 * s) / 2, (full - 240 * s) / 2)),
    true,
  ]);
}
const fan = [
  [9, 3],
  [10, 3],
  [11, 3],
  [12, 3],
  [0, 3],
]
  .map(([c, r], i) =>
    card(
      c,
      r,
      `left:690px;top:72px;transform:rotate(${(i - 2) * 12}deg) scale(.76)`,
    ),
  )
  .join('');
shots.push([
  'store/banner-1024x500.png',
  1024,
  500,
  stage(
    1024,
    500,
    `
  <div style="position:absolute;inset:0;background:url(${data('assets/images/scene_savanna.webp', 'image/webp')}) 50% 52%/cover"></div>
  <div class="cloth" style="position:absolute;left:-80px;right:-80px;top:345px;height:400px;border:22px solid #9a5a2a;border-radius:120px 120px 0 0;box-shadow:0 -4px 0 #3b1f0e,inset 0 0 0 5px #3b1f0e,inset 0 16px 30px #0009"></div>
  ${fan}
  <div class="word" style="left:44px;top:128px;font-size:140px">Enter</div>${letters(1.02, 362, 72)}`,
  ),
  false,
]);

(async () => {
  const browser = await chromium.launch();
  for (const [file, w, h, html, clear] of shots) {
    const page = await browser.newPage({ viewport: { width: w, height: h } });
    await page.setContent(html);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({
      path: path.join(root, file),
      omitBackground: clear,
    });
    await page.close();
  }
  await browser.close();
})();
