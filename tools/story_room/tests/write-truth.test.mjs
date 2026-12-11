// Playwright check: the Write tab knows what actually happened, as background only (11 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/write-truth.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
// Needs the playwright package resolvable from this folder (e.g. a node_modules symlink to the global one).
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], OUT = process.argv[3] || "/home/user/work/shots";
fs.mkdirSync(OUT, { recursive: true });

const seed = {
  games: {
    series: { name: "Series", order: 0 },
    pip_1: { name: "Pip 1", order: 1, released: true },
    pip_2: { name: "Pip 2", order: 2, note: "Godot", gap_parked: [{ q: "Why does the heron fear heights?", at: "2026-12-08T00:00:00Z" }] },
  },
  entries: {
    pip: { name: "Pip", kind: "character", game: "series", status: "canon", body: "A little chibi creature." },
    the_worried_fairy: { name: "Mistle", kind: "character", game: "pip_2", status: "canon", body: "Tiny fairy, damp wings." },
    teeterlow: { name: "Mr Teeterlow", kind: "character", game: "pip_2", status: "canon", body: "Heron afraid of heights.", claims: [{ k: "c1", text: "He fell off the pole as a chick.", by: [] }], truth: { state: "decided", text: "Mistle pushed him off the bunting pole for a dare when they were both small" } },
    old_flood: { name: "The old flood", kind: "lore", game: "pip_2", status: "maybe", body: "The marsh flooded once.", truth: { state: "never", text: "" } },
    lost_bell: { name: "The lost bell", kind: "lore", game: "pip_2", status: "brainstorm", body: "A bell rang under the water.", truth: { state: "undecided", text: "maybe the otters stole it secretly at midnight" } },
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

await (async () => {})();
const { ctx, page } = await open(true, "light");
await page.evaluate(() => { const f = async (msgs, opts) => { window.__sent = msgs; return { text: "Noted." }; }; f.limits = async () => ({ maxPromptBytes: 400000, tools: false }); S.sample = f; S.sampleChecked = true; });

const r = await page.evaluate(() => ({ td: truthDump(null), sd: storyDump(), rd: recordDump("teeterlow"), p2: truthDump({ game: "pip_2", focus: [] }), p1: truthDump({ game: "pip_1", focus: [] }) }));
check(r.td.includes("Mistle pushed him off the bunting pole") && r.td.includes("[[teeterlow]]"), "decided truth goes to the Write tab with its text");
check(r.td.includes("[[old_flood]]") && /Never to be answered/.test(r.td), "a 'never decided' one is listed as a mystery to keep");
check(!r.td.includes("lost_bell") && !r.td.includes("otters"), "undecided answers stay hidden, even with draft text");
check(/Never put them into the bible or the game/.test(r.td) && /never let a character know/i.test(r.td), "the rules say background only");
check(!r.sd.includes("Mistle pushed") && !r.sd.includes("otters") && !r.rd.includes("Mistle pushed"), "the bible dump (roleplay, briefs, guests) stays blind");
check(r.p2.includes("Mistle pushed") && r.p1 === "", "scoped to the game being written");

// a real Write turn carries it
await page.evaluate(async () => { const a = S.ask; a.mode = "free"; a.task = "Write a scene for the bunting quest."; a.label = "t"; a.scope = null; a.write = false; a.thread = [{ q: null, a: "", notes: [], pitchIds: [], err: "" }]; await runTurn(); });
const sent = await page.evaluate(() => (window.__sent || []).map((m) => m.content).join("\n"));
check(sent.includes("WHAT ACTUALLY HAPPENED") && sent.includes("Mistle pushed him off"), "a Write turn sends the truths to Claude");
check(sent.indexOf("END OF STORY BIBLE") < sent.indexOf("WHAT ACTUALLY HAPPENED"), "they come after the bible, so its cached prefix is unchanged");

// guard: copy that repeats a truth is held
const g = await page.evaluate(() => ({
  leak: truthLeaks("scenes", { game: "pip_2", lines: [{ speaker: "teeterlow", text: "Mistle pushed him off the bunting pole, you know." }] }),
  fine: truthLeaks("scenes", { game: "pip_2", lines: [{ speaker: "teeterlow", text: "Don't mention the pole. Or Mistle." }] }),
  rev: revealLeaks("beats", { game: "pip_2", body: "Mistle pushed him off the bunting pole for a dare." }),
}));
check(g.leak.length === 1 && g.leak[0].includes("[[teeterlow]]"), "a scene line repeating the truth is held for Mike");
check(g.fine.length === 0, "a hint that fits it isn't");
check(g.rev.length === 1, "beats are checked too");

// the record page tells Mike
await nav(page, "#r-teeterlow"); await page.waitForTimeout(300);
const txt = await page.evaluate(() => document.body.innerText);
check(/Write tab uses it as background/.test(txt), "the record page says the Write tab uses it");
await shot(page, "write-truth-record");
await ctx.close(); await browser.close();
if (errors.length) { console.log(errors.join("\n")); process.exit(1); }
console.log("ALL CLEAN");
