// Playwright check: Claude's file_record and update_record set a beat's story flags (9 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/beat-flags-tools.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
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
const res = await page.evaluate(async () => {
  const notes = []; const tools = actionTools({}, {}, (n) => notes.push(n));
  const T = Object.fromEntries(tools.map((t) => [t.name, t]));
  const out = {};
  out.schemaFile = Object.keys(T.file_record.inputSchema.properties).filter((k) => k === "needs" || k === "sets");
  out.schemaUpd = Object.keys(T.update_record.inputSchema.properties).filter((k) => k === "needs" || k === "sets");
  out.filed = await T.file_record.execute({ kind: "beat", title: "The organ wakes", game: "pip_2", id: "organ_wakes", checked: true, blockers: [], needs: "Has_Lolly_Cap, not door_open", sets: "organ_woken !has_lolly_cap" });
  await new Promise((r) => setTimeout(r, 100));
  out.beat = window.__data.beats.organ_wakes;
  out.upd = await T.update_record.execute({ id: "organ_wakes", checked: true, blockers: [], needs: "tune_fixed" });
  await new Promise((r) => setTimeout(r, 100));
  out.beat2 = window.__data.beats.organ_wakes;
  out.clr = await T.update_record.execute({ id: "organ_wakes", checked: true, blockers: [], sets: "" });
  await new Promise((r) => setTimeout(r, 100));
  out.beat3 = window.__data.beats.organ_wakes;
  out.entry = await T.file_record.execute({ kind: "entry", title: "A lantern", game: "pip_2", checked: true, blockers: [], needs: "x" });
  out.ledger = flagLedger ? Object.keys(flagLedger()) : null;
  return JSON.parse(JSON.stringify(out));
});
check(res.schemaFile.length === 2 && res.schemaUpd.length === 2, "both tools offer needs and sets");
check(res.filed.ok && res.beat.needs === "has_lolly_cap !door_open" && res.beat.sets === "organ_woken !has_lolly_cap", `file_record stores normalised flags: ${res.beat.needs} / ${res.beat.sets}`);
check(res.upd.ok && res.beat2.needs === "tune_fixed" && res.beat2.sets === "organ_woken !has_lolly_cap", `update_record replaces needs only: ${res.beat2.needs} / ${res.beat2.sets}`);
check(res.clr.ok && res.beat3.sets === undefined && res.beat3.needs === "tune_fixed", "an empty sets clears it");
check(res.entry.ok && res.entry.dropped.includes("needs (beats only)"), "an entry drops needs: " + JSON.stringify(res.entry.dropped));
check(!res.ledger || res.ledger.includes("tune_fixed"), "the flag ledger picks the beat's flag up");
await nav(page, "r-organ-wakes"); await shot(page, "beat-flags-tools");
check((await page.textContent("#view")).includes("needs tune_fixed"), "beat page shows the flag Claude set");
await ctx.close();
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
