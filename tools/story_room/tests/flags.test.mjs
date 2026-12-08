// Playwright check for the Story Room flags work (8 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/flags.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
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

for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open(true, scheme);
  await nav(page, "flags"); await shot(page, `flags-${scheme}`);
  const txt = await page.textContent("#view");
  check(txt.includes("has_lolly_cap") && txt.includes("met_mistle") && txt.includes("organ_woken") && txt.includes("tune_fixed"), "ledger lists stored and derived flags");
  check(txt.includes("nothing sets it"), "ledger warns on a flag nothing sets");
  await nav(page, "flag-has-lolly-cap"); await shot(page, `flag-${scheme}`);
  const ft = await page.textContent("#view");
  check(ft.includes("Set by") && ft.includes("Needed by") && ft.includes("Bunting at the top"), "flag page lists uses");
  await nav(page, "r-b-organ"); await shot(page, `beat-${scheme}`);
  check((await page.textContent("#view")).includes("needs has_lolly_cap, tune_fixed"), "beat page shows its flags");
  await nav(page, "r-b-bunting");
  check((await page.textContent("#view")).includes("Lines in its scenes"), "beat page rolls up scene flags");
  await nav(page, "r-sc-bunting"); await shot(page, `scene-${scheme}`);
  check((await page.textContent("#view")).includes("only if not met_mistle"), "scene record shows not-flag");
  await nav(page, "script-sc-bunting"); await shot(page, `script-${scheme}`);
  await nav(page, "read-sc-bunting"); await page.waitForTimeout(200);
  if (scheme === "light") {
    // beats list + map
    await page.evaluate(() => { localStorage.setItem("sr_beatsmode", "list"); S.beatsMode = "list"; });
    await nav(page, "inbox"); await nav(page, "beats"); await shot(page, `beatslist-${scheme}`);
    check((await page.textContent("#view")).includes("⚑"), "beats list shows flags");
    await page.evaluate(() => { S.beatsMode = "map"; }); await nav(page, "inbox"); await nav(page, "beats"); await shot(page, `map-${scheme}`);
    // tab menu entry
    await page.click('.tabs button[data-to="beats"]'); await page.waitForTimeout(200);
    const tm = await page.textContent("#tabmenu"); check(tm.includes("Story flags"), "beats menu has Story flags"); await shot(page, `menu-${scheme}`);
    await page.keyboard.press("Escape");
    // health
    await nav(page, "health"); check((await page.textContent("#view")).includes("Flags nothing sets"), "health flags tune_fixed"); await shot(page, `health-${scheme}`);
    // edit beat flags with suggestions
    await nav(page, "edit-b-arrive"); await page.waitForTimeout(200);
    await page.fill("#d-needs", ""); await page.focus("#d-needs"); await page.type("#d-needs", "has_l");
    await page.waitForTimeout(100); await shot(page, `beatedit-${scheme}`);
    const sug = await page.$$eval("[data-flagsug] button", (b) => b.map((x) => x.textContent));
    check(sug.some((s) => s.includes("has_lolly_cap")), "suggestions offer has_lolly_cap: " + sug.join(" | "));
    await page.click('[data-flagsug] button[data-v="has_lolly_cap"]');
    await page.type("#d-bsets", "!Pip_Arrived,  ");
    await page.click('[data-act="save"]'); await page.waitForTimeout(400);
    const b = await page.evaluate(() => window.__data.beats.b_arrive);
    check(b.needs === "has_lolly_cap" && b.sets === "!pip_arrived", `beat saved normalised: needs=${b.needs} sets=${b.sets}`);
    // script room line edit (this threw before: flag reads were inside a comment)
    await nav(page, "script-sc-bunting"); await page.waitForTimeout(200);
    await page.click("#scl-a5"); await page.waitForTimeout(200);
    await page.focus("#sc-econd"); await page.type("#sc-econd", "!orga"); await page.waitForTimeout(100);
    await shot(page, `scedit-${scheme}`);
    const sug2 = await page.$$eval("[data-flagsug] button", (b) => b.map((x) => x.textContent));
    check(sug2.some((s) => s.includes("not organ_woken")), "script room suggests with not: " + sug2.join(" | "));
    await page.click('[data-flagsug] button[data-v="organ_woken"]');
    await page.type("#sc-econd", "has_lolly_cap");
    await page.click('[data-act="sc-esave"]'); await page.waitForTimeout(400);
    console.log("after save:", await page.evaluate(() => JSON.stringify({route:S.route, sc:S.sc, err:document.querySelector("#toast")?.textContent})));
    const l5 = await page.evaluate(() => window.__data.scenes.sc_bunting.lines.find((l) => l.k === "a5"));
    check(l5.cond === "!organ_woken has_lolly_cap", "script line saved: " + l5.cond);
    // new flag from ledger, meaning saved
    await nav(page, "flags"); await page.fill("#fl-new", "Organ Tuned"); await page.click('[data-act="flag-new"]'); await page.waitForTimeout(300);
    check((await page.evaluate(() => location.hash)) === "#flag-organ-tuned", "new flag opens its page");
    await page.fill("#fl-means-organ-tuned", "The band's pitch is fixed"); await page.click('[data-act="flag-save"]'); await page.waitForTimeout(300);
    const fr = await page.evaluate(() => window.__data.flags.organ_tuned);
    check(fr && fr.means === "The band's pitch is fixed" && fr.game === "pip_2", "flag meaning saved");
    await page.click('[data-act="flag-del"]'); await page.click('[data-act="flag-del"]'); await page.waitForTimeout(300);
    check(!(await page.evaluate(() => window.__data.flags.organ_tuned)), "unused flag deleted");
    // claude context + export
    const dump = await page.evaluate(() => storyDump(0));
    check(dump.includes("STORY FLAGS") && dump.includes("has_lolly_cap (Pip 2): Pip is wearing"), "Claude's bible dump lists flags");
    const snap = await page.evaluate(() => snapshot().flags);
    check(snap.find((f) => f.id === "has_lolly_cap")?.set_by?.length === 2, "data.json flags: " + JSON.stringify(snap.find((f) => f.id === "has_lolly_cap")));
    const md = await page.evaluate(() => toMarkdown(null));
    check(md.includes("only if not met_mistle"), "markdown export prints flags plainly");
    // overflow check at 390
    for (const h of ["flags", "flag-has-lolly-cap", "r-b-organ", "edit-b-organ"]) { await nav(page, h); const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `no sideways scroll on #${h} (${w})`); }
  }
  await ctx.close();
}
// guest
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open(false, scheme);
  await page.waitForTimeout(400); await shot(page, `guest-${scheme}`);
  const subs = await page.evaluate(() => window.__subs);
  check(!subs.includes("flags") && !subs.includes("scenes") && !subs.includes("beats"), "guest never subscribes to flags/beats/scenes: " + subs.join(","));
  for (const h of ["flags", "flag-has-lolly-cap"]) { await nav(page, h); const t = await page.evaluate(() => document.body.innerText); const bad=t.match(/.{0,60}(lolly|met_mistle|organ_woken).{0,60}/); check(!bad, `guest #${h} shows nothing of flags ${bad?bad[0]:""}`); }
  await shot(page, `guest-flags-${scheme}`);
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
