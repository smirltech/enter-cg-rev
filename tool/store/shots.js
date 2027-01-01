// Takes the store screenshots from a web build served on localhost:
// node tool/store/shots.js <address> <folder> <scale> [names]
// 450x800 at scale 2.4 gives 1080x1920.
const { chromium } = require('playwright');
const [, , url, out, dsf, ...only] = process.argv;
const W = 450,
  H = 800;
const base = {
  myTurn: true,
  level: 3,
  cardPack: 0,
  backdrop: 0,
  look: 0,
  language: 0,
  rankingPoints: 4380,
  maxScore: 300,
  wins: 42,
  losses: 29,
  myScore: 185,
  oppScore: 120,
  musicVolume: 0,
  clickVolume: 0,
  results: [
    { id: 1, user: 312, comp: 245 },
    { id: 2, user: 188, comp: 305 },
    { id: 3, user: 340, comp: 160 },
    { id: 4, user: 301, comp: 270 },
    { id: 5, user: 325, comp: 90 },
  ],
};
const second = (i) => [
  24 + ((W - 48 - 24) / 4) * i + 8 * i + 47,
  H * 0.955 - 37,
];
const play = [W / 2, H * 0.955 - 141];
const S = {
  menu: [{ backdrop: 1 }, async (p) => {}],
  game: [
    {},
    async (p, w) => {
      await p.mouse.click(...play);
      await w(7500);
    },
  ],
  savanna: [
    { backdrop: 1, look: 4, level: 6 },
    async (p, w) => {
      await p.mouse.click(...play);
      await w(7500);
    },
  ],
  city: [
    { backdrop: 3, look: 1, cardPack: 1, level: 5 },
    async (p, w) => {
      await p.mouse.click(...play);
      await w(7500);
    },
  ],
  options: [
    { backdrop: 2 },
    async (p, w) => {
      await p.mouse.click(...second(1));
      await w(6000);
    },
  ],
  scores: [
    {},
    async (p, w) => {
      await p.mouse.click(...second(0));
      await w(1800);
    },
  ],
  rules: [
    {},
    async (p, w) => {
      await p.mouse.click(...second(2));
      await w(1800);
    },
  ],
};
(async () => {
  const b = await chromium.launch();
  const jobs = [];
  for (const l of [0, 1])
    for (const n in S) if (!only.length || only.includes(n)) jobs.push([l, n]);
  const run = async () => {
    for (let j; (j = jobs.shift());) {
      const [l, n] = j;
      const c = await b.newContext({
        viewport: { width: W, height: H },
        deviceScaleFactor: +dsf,
      });
      const p = await c.newPage();
      p.on('pageerror', (e) => console.log('E', n, e.message.slice(0, 200)));
      await p.addInitScript(
        (v) => localStorage.setItem('table', JSON.stringify(v)),
        JSON.stringify({ ...base, ...S[n][0], language: l }),
      );
      await p.goto(url);
      await p.waitForTimeout(8000);
      await S[n][1](p, (t) => p.waitForTimeout(t));
      await p.screenshot({ path: `${out}/${['fr', 'en'][l]}-${n}.png` });
      await c.close();
    }
  };
  await Promise.all([1, 2, 3, 4].map(run));
  await b.close();
})();
