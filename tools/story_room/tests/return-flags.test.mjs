// Playwright check: story flag meanings go out in a handover, load into a twin, and come back in its return file (9 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/return-flags.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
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
async function open(owner, scheme, seedOver) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: scheme, deviceScaleFactor: 2 });
  const page = await ctx.newPage();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  page.on("pageerror", (e) => errors.push(`[${owner ? "owner" : "guest"} ${scheme}] ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error" && !/net::ERR_FAILED|Failed to load resource|URL scheme "file" is not supported/.test(m.text())) errors.push(`[console ${scheme}] ${m.text()}`); });
  await page.addInitScript(mock, {seedJson: JSON.stringify(seedOver || seed), owner});
  await page.addInitScript(() => { try { localStorage.setItem("sr_mapseen", "1"); localStorage.setItem("sr_beatsgame", "pip_2"); } catch (e) {} });
  await page.goto("file://" + PAGE + "#beats");
  await page.waitForTimeout(600);
  return { ctx, page };
}
const shot = (page, n) => page.screenshot({ path: `${OUT}/${n}.png`, fullPage: true });
const nav = async (page, h) => { await page.evaluate((x) => { location.hash = x; }, h); await page.waitForTimeout(250); };
const check = (cond, msg) => { if (!cond) { errors.push("FAIL: " + msg); console.log("FAIL", msg); } else console.log("ok  ", msg); };

const wait = (p, ms = 150) => p.waitForTimeout(ms);
// 1. the original makes a pack (data.json is snapshot() plus the handover header)
const A = await open(true, "light");
const pack = await A.page.evaluate(() => ({ handover: "ho-test", fingerprint: hoFingerprint(), made: now(), ...snapshot() }));
check(pack.flags.some((f) => f.id === "has_lolly_cap" && f.means.startsWith("Pip is wearing")), "the pack lists the flag's meaning");

// 2. an empty room loads it as a twin
const empty = Object.fromEntries(Object.keys(seed).map((k) => [k, {}]));
const B = await open(true, "light", empty);
await B.page.evaluate(async (p) => { await twinLoad(p); }, pack); await wait(B.page, 300);
const bflags = await B.page.evaluate(() => window.__data.flags);
check(bflags.has_lolly_cap?.means?.startsWith("Pip is wearing") && Object.keys(bflags).length === 1, "the twin stores only the flag with a meaning: " + Object.keys(bflags).join(","));
check(!!(await B.page.evaluate(() => window.__data.twin_base["flags__has_lolly_cap"])), "the twin keeps the flag in its base to compare against");
check((await B.page.evaluate(() => twinDiff())).length === 0, "a fresh twin has nothing to send");

// 3. edit one meaning and add another in the twin
await B.page.evaluate(async () => {
  await put("flags", "has_lolly_cap", { ...S.flags.has_lolly_cap, means: "Pip wears the lolly cap Teeterlow gave him" });
  await put("flags", "met_mistle", { means: "Pip has met Mistle", game: "pip_2", created: now(), updated: now() });
}); await wait(B.page, 300);
const ret = await B.page.evaluate(async () => ({ format: "story_room_return_v1", source: "twin", based_on: "ho-test", changes: await twinDiff() }));
const fc = ret.changes.filter((c) => c.type === "flags");
check(fc.length === 2 && fc.some((c) => c.op === "update" && c.fields.means?.to === "Pip wears the lolly cap Teeterlow gave him") && fc.some((c) => c.op === "create" && c.id === "met_mistle"), "the return file carries both flag changes: " + JSON.stringify(fc.map((c) => c.op + " " + c.id)));

// 4. the original imports it
const r = await A.page.evaluate(async (ret) => { S.im = imBuild(ret); go("import"); await new Promise((r) => setTimeout(r, 200));
  const cards = S.im.cards.filter((c) => c.type === "flags").map((c) => ({ op: c.op, id: c.id, lock: c.lock, state: c.state, status: c.data?.status, title: c.title }));
  return { cards, text: document.querySelector("#view").innerText };
}, ret);
await shot(A.page, "return-flags-cards");
r.flags = await A.page.evaluate(async () => { S.im.cards.forEach((c) => { if (!c.lock && !c.already) c.state = "accept"; }); await imApply(); await new Promise((r) => setTimeout(r, 200)); return window.__data.flags; });
await shot(A.page, "return-flags-import");
check(r.cards.length === 2 && r.cards.every((c) => !c.lock), "both flag cards can be accepted: " + JSON.stringify(r.cards));
check(r.cards.every((c) => c.status === undefined), "a new flag gets no status");
check(/story flag/.test(r.text), "the import card names a story flag");
check(r.flags.has_lolly_cap.means === "Pip wears the lolly cap Teeterlow gave him" && r.flags.met_mistle?.means === "Pip has met Mistle", "the original takes both meanings");
// an agent's file may create a flag whose id matches an entry's
const ag = await A.page.evaluate(() => imBuild({ format: "story_room_return_v1", changes: [{ op: "create", type: "flags", id: "pip", data: { means: "x", game: "pip_2" } }] }).cards[0].lock);
check(!ag, "a flag id that's also an entry id isn't refused: " + ag);
await A.ctx.close(); await B.ctx.close();
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
