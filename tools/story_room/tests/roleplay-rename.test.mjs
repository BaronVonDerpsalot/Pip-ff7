// Playwright check: renaming a scene or character carries its roleplay session along (9 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/roleplay-rename.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
// Needs the playwright package resolvable from this folder (e.g. a node_modules symlink to the global one).
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], OUT = process.argv[3] || "/home/user/work/shots";
fs.mkdirSync(OUT, { recursive: true });

const seed = {
  games: {
    series: { name: "Series", order: 0 },
    pip_1: { name: "Pip 1", order: 1, released: true },
    pip_2: { name: "Pip 2", order: 2, note: "Godot" },
  },
  entries: {
    pip: { name: "Pip", kind: "character", game: "series", status: "canon", body: "A little chibi creature." },
    the_worried_fairy: { name: "Mistle", kind: "character", game: "pip_2", status: "canon", body: "Tiny fairy, damp wings." },
    teeterlow: { name: "Mr Teeterlow", kind: "character", game: "pip_2", status: "canon", body: "Heron afraid of heights." },
    monarchs_wallow: { name: "Monarch's Wallow", kind: "place", game: "pip_2", status: "canon", body: "The marsh." },
    badger: { name: "Badger", kind: "character", game: "pip_1", status: "canon", body: "One of the five friends." },
  },
  beats: {
    b_arrive: { title: "Pip arrives in Monarch's Wallow", game: "pip_2", order: 10, status: "canon", requires: [], leads_to: [], place: "monarchs_wallow", body: "Mid-step into the marsh." },
    b_bunting: { title: "The bunting quest", game: "pip_2", order: 20, status: "maybe", requires: ["b_arrive"], leads_to: [], sets: "has_lolly_cap", body: "Teeterlow's quest." },
    b_organ: { title: "The hypnotised Bog Organ", game: "pip_2", order: 30, status: "brainstorm", requires: [], leads_to: [], needs: "has_lolly_cap tune_fixed", sets: "organ_woken", body: "Hub 1 finale." },
    b_p1: { title: "The gate", game: "pip_1", order: 10, status: "canon", requires: [], leads_to: [], body: "Five catches." },
  },
  scenes: {
    sc_bunting: { title: "Bunting at the top of the pole", beat: "b_bunting", game: "pip_2", order: 10, status: "brainstorm", body: "", lines: [
      { k: "a1", speaker: "teeterlow", text: "Oh dear. Oh dear oh dear. It's ever so high up there." },
      { k: "a2", speaker: "pip", text: "I'll get it! I'm brilliant at up.", cond: "!met_mistle" },
      { k: "a3", speaker: "the_worried_fairy", text: "Wipe your feet first. Three times.", cond: "met_mistle" },
      { k: "a4", speaker: "", text: "Pip comes down wearing the lolly cap.", sets: "has_lolly_cap" },
      { k: "a5", speaker: "teeterlow", text: "Splendid. Do keep the hat." },
    ] },
  },
  loose_ends: {}, inbox: {}, pitches: {}, claude_changes: {}, aliases: {}, specs: {}, asset_manifest: {},
  flags: { has_lolly_cap: { means: "Pip is wearing the lolly cap from the bunting quest", game: "pip_2", created: "2026-12-08T00:00:00Z", updated: "2026-12-08T00:00:00Z" } },
  shared_entries: { badger: { type: "entries", name: "Badger", kind: "character", game: "Pip 1", body: "One of the five friends.", auto: true } },
  ideas: {}, requests: {}, share_overrides: {}, briefs: {}, roleplays: { sc_bunting: { scene: "sc_bunting", you: "pip", them: ["teeterlow"], after: "a5", note: "", lines: [{ k: "r1", speaker: "teeterlow", text: "Mind the third rung, it wobbles.", by: "claude" }, { k: "r2", speaker: "pip", text: "Everything wobbles if you do it right.", by: "mike" }], created: "2026-12-08T00:00:00Z", updated: "2026-12-08T00:00:00Z" } }, twin: {}, twin_base: {},
};

const mock = ({seedJson, owner}) => {
  const data = JSON.parse(seedJson); const subs = {}; window.__subs = []; window.__data = data;
  const snap = (c) => ({ metadata: { fromCache: false }, docs: Object.entries(data[c] || {}).map(([id, d]) => ({ id, data: () => JSON.parse(JSON.stringify(d)) })) });
  const fire = (c) => (subs[c] || []).forEach((cb) => setTimeout(() => cb(snap(c)), 0));
  const db = { collection: (c) => ({
    onSnapshot: (cb) => { window.__subs.push(c); (subs[c] = subs[c] || []).push(cb); setTimeout(() => cb(snap(c)), 5); return () => {}; },
    doc: (id) => ({
      set: async (d) => { if (!owner && !["ideas", "requests"].includes(c)) { const e = new Error("no"); e.code = "invalid_argument"; throw e; } (data[c] = data[c] || {})[id] = JSON.parse(JSON.stringify(d)); fire(c); },
      delete: async () => { if (data[c]) delete data[c][id]; fire(c); },
    }),
  }) };
  window.claude = { use: async (k) => k === "db" ? db : k === "user" ? { isOwner: async () => owner } : k === "sample" ? null : k === "permissions" ? null : k === "assets" ? null : k === "downloads" ? null : null };
};

const browser = await chromium.launch();
const errors = [];
async function open(owner, scheme) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: scheme, deviceScaleFactor: 2 });
  const page = await ctx.newPage();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  page.on("pageerror", (e) => errors.push(`[${owner ? "owner" : "guest"} ${scheme}] ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error" && !/net::ERR_FAILED|Failed to load resource/.test(m.text())) errors.push(`[console ${scheme}] ${m.text()}`); });
  await page.addInitScript(mock, {seedJson: JSON.stringify(seed), owner});
  await page.addInitScript(() => { try { localStorage.setItem("sr_mapseen", "1"); localStorage.setItem("sr_beatsgame", "pip_2"); } catch (e) {} });
  await page.goto("file://" + PAGE + "#beats");
  await page.waitForTimeout(600);
  return { ctx, page };
}
const shot = (page, n) => page.screenshot({ path: `${OUT}/${n}.png`, fullPage: true });
const nav = async (page, h) => { await page.evaluate((x) => { location.hash = x; }, h); await page.waitForTimeout(250); };
const check = (cond, msg) => { if (!cond) { errors.push("FAIL: " + msg); console.log("FAIL", msg); } else console.log("ok  ", msg); };

const { ctx, page } = await open(true, "light");
await page.waitForTimeout(300);
check(await page.evaluate(() => !!plSess("sc_bunting")), "the seed's roleplay loads");
const ok1 = await page.evaluate(() => renameRecord("sc_bunting", "sc_bunting_pole")); await page.waitForTimeout(300);
const rp1 = await page.evaluate(() => window.__data.roleplays);
check(ok1 && !rp1.sc_bunting && rp1.sc_bunting_pole?.scene === "sc_bunting_pole" && rp1.sc_bunting_pole.lines.length === 2, "a renamed scene takes its roleplay: " + Object.keys(rp1).join(","));
await nav(page, "play-sc-bunting-pole"); await page.waitForTimeout(300); await shot(page, "roleplay-rename");
check((await page.textContent("#view")).includes("Mind the third rung"), "the play page under the new id resumes the session");
const ok2 = await page.evaluate(() => renameRecord("teeterlow", "mr_teeterlow")); await page.waitForTimeout(300);
const s2 = await page.evaluate(() => window.__data.roleplays.sc_bunting_pole);
check(ok2 && s2.them.join() === "mr_teeterlow" && s2.lines[0].speaker === "mr_teeterlow" && s2.lines[1].speaker === "pip" && s2.you === "pip", "a renamed character keeps its place: " + JSON.stringify({ them: s2.them, sp: s2.lines.map((l) => l.speaker) }));
await page.evaluate(() => renameRecord("pip", "pip_the_mole")).catch(() => {}); await page.waitForTimeout(300);
check((await page.evaluate(() => window.__data.roleplays.sc_bunting_pole.you)) === "pip_the_mole", "renaming Mike's own character moves 'you' too");
await ctx.close();
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
