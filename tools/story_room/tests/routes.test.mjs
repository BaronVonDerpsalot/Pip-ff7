// Playwright sweep: opens every page of the Story Room as owner and as guest and fails on any script error (9 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/routes.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots [docs/story/data.json]
// With a data.json (a handover pack's), the sweep runs over that story instead of the small seed, including the first 60 specs.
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
  ideas: {}, requests: {}, share_overrides: {}, briefs: {}, roleplays: {}, twin: {}, twin_base: {},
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

if (process.argv[4]) { const d = JSON.parse(fs.readFileSync(process.argv[4], "utf8")); const m = (a) => Object.fromEntries((a || []).map(({ id, ...r }) => [id, r]));
  Object.assign(seed, { games: m(d.games), entries: m(d.entries), beats: m(d.beats), scenes: m(d.scenes), loose_ends: m(d.loose_ends), inbox: m(d.inbox), specs: m(d.specs), flags: {} }); }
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
for (const scheme of ["light"]) for (const owner of [true, false]) {
  const { ctx, page } = await open(owner, scheme);
  const ids = await page.evaluate(() => [...["entries","beats","scenes","loose"].flatMap(t=>Object.keys(S[t]||{}))]);
  const routes = ["beats","bible","loose","inbox","ideas","ask","more","health","specs","specnew","playcheck","flags","search","import","new","later","canon","maybe","all","no", ...ids.flatMap(i=>["r-"+i.replace(/_/g,"-"),"edit-"+i.replace(/_/g,"-")]), "script-sc-bunting","read-sc-bunting","play-sc-bunting","flag-has-lolly-cap", ...Object.keys(seed.specs||{}).slice(0,60).flatMap(i=>["spec-"+i.replace(/_/g,"-"),"specedit-"+i.replace(/_/g,"-")]), ...Object.keys(seed.scenes||{}).flatMap(i=>["script-"+i.replace(/_/g,"-"),"read-"+i.replace(/_/g,"-"),"play-"+i.replace(/_/g,"-")])];
  const who = owner ? "owner" : "guest"; const bad = [];
  for (const r of routes) { const before = errors.length; await nav(page, r); await page.waitForTimeout(40); if (errors.length > before) bad.push("#" + r); }
  for (const m of ["map","spine","list","graph","scenes"]) { const before=errors.length; await page.evaluate((m)=>{S.beatsMode=m;},m); await nav(page,"inbox"); await nav(page,"beats"); if(errors.length>before) bad.push("beats " + m); }
  check(!bad.length, `${who}: ${routes.length} pages and 5 beats views open with no script errors${bad.length ? ": " + bad.join(" ") : ""}`);
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
