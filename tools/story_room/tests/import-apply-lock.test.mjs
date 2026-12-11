// Playwright check (11 Dec 2026): Apply on a big import locks and counts while it saves.
// Mike's 494-change import looked dead: no feedback, and each save's redraw turned the button back on,
// so every tap started another run on top. This opens a made-up 494-change return over slow writes,
// taps Apply many times, and checks the button counts up, only one run happens, and the change list gets it.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/import-apply-lock.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], OUT = process.argv[3] || "/tmp/shots";
fs.mkdirSync(OUT, { recursive: true });
const SRC = fs.readFileSync(PAGE, "utf8");
const URL = "https://story-room.test/index.html";
const N = 494;
const ret = { format: "story_room_return_v1", source: "agent", by: "test", based_on: "ho_test", summary: "World filler",
  changes: Array.from({ length: N }, (_, i) => ({ op: "create", type: "entries", id: "filler_" + i, why: "test",
    data: { name: "Filler " + i, kind: "character", game: "pip_2", status: "brainstorm", body: "A marsh resident number " + i + "." } })) };
const seed = { games: { series: { name: "Series", order: 0 }, pip_2: { name: "Pip 2", order: 2 } },
  entries: { pip: { name: "Pip", kind: "character", game: "series", status: "canon", body: "A little chibi creature." } },
  beats: {}, scenes: {}, loose_ends: {}, inbox: {}, pitches: {}, claude_changes: {}, aliases: {}, specs: {}, asset_manifest: {}, flags: {},
  shared_entries: {}, ideas: {}, requests: {}, share_overrides: {}, briefs: {}, roleplays: {}, twin: {}, twin_base: {}, engine_feed: {} };
const mock = ({ seedJson }) => {
  const data = JSON.parse(seedJson); const subs = {}; window.__data = data; window.__sets = 0;
  const snap = (c) => ({ metadata: { fromCache: false }, docs: Object.entries(data[c] || {}).map(([id, d]) => ({ id, data: () => JSON.parse(JSON.stringify(d)) })) });
  const fire = (c) => (subs[c] || []).forEach((cb) => setTimeout(() => cb(snap(c)), 0));
  const db = { collection: (c) => ({
    onSnapshot: (cb) => { (subs[c] = subs[c] || []).push(cb); setTimeout(() => cb(snap(c)), 5); return () => {}; },
    get: async () => snap(c),
    doc: (id) => ({
      set: async (d) => { window.__sets++; await new Promise((r) => setTimeout(r, 8)); (data[c] = data[c] || {})[id] = JSON.parse(JSON.stringify(d)); fire(c); },
      delete: async () => { if (data[c]) delete data[c][id]; fire(c); },
    }) }) };
  window.claude = { use: async (k) => k === "db" ? db : k === "user" ? { isOwner: async () => true } : null };
};
const browser = await chromium.launch();
const errors = [];
const check = (cond, msg) => { if (!cond) { errors.push("FAIL: " + msg); console.log("FAIL", msg); } else console.log("ok  ", msg); };
for (const scheme of ["light", "dark"]) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: scheme, deviceScaleFactor: 2 });
  const page = await ctx.newPage();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  await page.route(URL, (r) => r.fulfill({ status: 200, contentType: "text/html", body: SRC }));
  page.on("pageerror", (e) => errors.push(`[${scheme}] ${e.message}`));
  await page.addInitScript(mock, { seedJson: JSON.stringify(seed) });
  await page.goto(URL + "#more"); await page.waitForTimeout(700);
  await page.evaluate((t) => imHandle(imParseText(t)), JSON.stringify(ret)); await page.waitForTimeout(500);
  await page.evaluate(() => { for (const c of S.im.cards) c.state = "accept"; imRefresh(); });
  await page.click('[data-im="apply"]'); await page.waitForTimeout(100); await page.click('[data-im="apply"]');
  await page.waitForTimeout(1200);
  const mid = await page.evaluate(() => { const b = document.querySelector("#im-apply"); return { text: b?.textContent || "", disabled: !!b?.disabled }; });
  check(/^Applying… \d+ of 494$/.test(mid.text) && mid.disabled, `${scheme}: mid-run the button reads "${mid.text}" and is locked`);
  for (let i = 0; i < 4; i++) { await page.evaluate(() => document.querySelector("#im-apply")?.removeAttribute("disabled")); await page.click("#im-apply", { force: true }).catch(() => {}); await page.waitForTimeout(150); }
  await page.screenshot({ path: `${OUT}/apply-busy-${scheme}.png` });
  await page.waitForFunction(() => S.im && S.im.done, null, { timeout: 120000 });
  const r = await page.evaluate(() => ({ sets: window.__sets, entries: Object.keys(window.__data.entries).length, changes: Object.values(window.__data.claude_changes).length }));
  check(r.entries === 1 + 494, `${scheme}: all 494 new records saved`);
  check(r.sets === 494 + r.changes && r.changes === 1, `${scheme}: one run only (${r.sets} writes, ${r.changes} change-list entry)`);
  await page.screenshot({ path: `${OUT}/apply-done-${scheme}.png` });
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\n" + errors.join("\n") : "\nall good");
process.exit(errors.length ? 1 : 0);
