// Playwright check for the Story Room playthrough check (build item 5, 8 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/playthrough.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
// Needs the playwright package resolvable from this folder (e.g. a node_modules symlink to the global one).
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], OUT = process.argv[3] || "/home/user/work/shots";
fs.mkdirSync(OUT, { recursive: true });

const L = (k, speaker, text, x = {}) => ({ k, speaker, text, ...x });
const seed = {
  games: { series: { name: "Series", order: 0 }, pip_1: { name: "Pip 1", order: 1, released: true }, pip_2: { name: "Pip 2", order: 2 } },
  entries: {
    pip: { name: "Pip", kind: "character", game: "series", status: "canon", body: "A little chibi creature." },
    the_worried_fairy: { name: "Mistle", kind: "character", game: "pip_2", status: "canon", body: "Tiny fairy." },
    teeterlow: { name: "Mr Teeterlow", kind: "character", game: "pip_2", status: "canon", body: "Heron." },
    bulratha: { name: "Her Moistness Bulratha", kind: "character", game: "pip_2", status: "canon", body: "Frog mum." },
    badger: { name: "Badger", kind: "character", game: "pip_1", status: "canon", body: "One of the five friends." },
  },
  beats: {
    b_p1: { title: "The gate", game: "pip_1", order: 10, status: "canon", body: "Five catches." },
    b_arrive: { title: "Pip arrives", game: "pip_2", order: 10, status: "canon", body: "Into the marsh." },
    b_quests: { title: "Win the village over", game: "pip_2", order: 20, status: "canon", sets: "village_won", body: "Quests, any order." },
    b_organ: { title: "The hypnotised Bog Organ", game: "pip_2", order: 30, status: "brainstorm", needs: "has_lolly_cap tune_fixed village_won", body: "Hub 1 finale." },
    b_after: { title: "Walking on", game: "pip_2", order: 40, status: "brainstorm", body: "" },
  },
  scenes: {
    sc_gate: { title: "The fifth catch", beat: "b_p1", order: 10, lines: [L("g1", "badger", "Take the knapsack, little one."), L("g2", "", "Pip shoulders the knapsack.", { sets: "has_knapsack" })] },
    sc_arrive: { title: "Mid-step into the marsh", beat: "b_arrive", order: 10, lines: [L("a1", "pip", "I've still got my knapsack!", { cond: "has_knapsack" }), L("a2", "the_worried_fairy", "Wipe your feet. Three times.", { sets: "met_mistle" })] },
    sc_tadpoles: { title: "The lost tadpoles", beat: "b_quests", order: 10, lines: [L("t1", "bulratha", "My babies! Forty of them!"), L("t2", "bulratha", "Oh, what a lovely hat.", { cond: "has_lolly_cap", sets: "bulratha_likes_hat" }), L("t3", "", "Pip is made a minor royal.", { sets: "royal_title" })] },
    sc_bunting: { title: "Bunting at the top of the pole", beat: "b_quests", order: 20, lines: [L("u1", "teeterlow", "It's ever so high up there."), L("u2", "pip", "Who's the shiny lady?", { cond: "!met_mistle" }), L("u3", "", "Pip comes down wearing the lolly cap.", { sets: "has_lolly_cap" })] },
    sc_organ: { title: "The Organ wakes", beat: "b_organ", order: 10, lines: [L("o1", "pip", "As a minor royal, I command you: wake up!", { cond: "royal_title" }), L("o2", "", "The Organ eats the lolly cap.", { sets: "!has_lolly_cap" }), L("o3", "pip", "Good thing I've got my hat. Oh.", { cond: "has_lolly_cap" }), L("o4", "bulratha", "The hat suited you.", { cond: "bulratha_likes_hat" })] },
    sc_walk: { title: "The band plays", beat: "b_after", order: 10, lines: [L("w1", "", "The band finds the note.", { sets: "tune_fixed" })] },
  },
  loose_ends: {}, inbox: {}, pitches: {}, claude_changes: {}, aliases: {}, specs: {}, asset_manifest: {}, flags: {},
  specs: { h1_new_cine_night_01: { kind: "cinematic", game: "pip_2", title: "Pip runs", happens: "Pip runs at the camera.", in_shot: ["pip"], updated: "2026-12-08T00:00:00Z" },
    h1_old_cine_night_01: { kind: "cinematic", game: "pip_2", title: "Pip sulks", happens: "Pip sulks.", in_shot: ["pip"], pip_ok: false, updated: "2026-12-08T00:00:00Z" },
    m1_screen_day_01: { kind: "screen", game: "pip_2", title: "Marsh", contents: "Pip on a path.", updated: "2026-12-08T00:00:00Z" } },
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
  if (scheme === "light") {
    const got = await page.evaluate(() => ptWalk().issues.map((x) => `${x.game} ${x.sev} ${x.kind} ${x.flag} ${x.ref.id}${x.ref.k ? "#" + x.ref.k : ""}${x.later ? " later:" + x.later.id : ""}`));
    console.log(got.join("\n"));
    const want = [
      "pip_2 amber order has_lolly_cap sc_tadpoles#t2",
      "pip_2 red never met_mistle sc_bunting#u2",
      "pip_2 red unset tune_fixed b_organ later:b_after",
      "pip_2 red cleared has_lolly_cap sc_organ#o3",
      "pip_2 amber maybe bulratha_likes_hat sc_organ#o4",
    ];
    check(JSON.stringify(got.map((x) => x.replace(/ later:.*/, (m) => m.includes("sc_walk") ? " later:b_after" : m))) !== "" && want.every((w) => got.some((g) => g.startsWith(w.replace(" later:b_after", "")))) && got.length === want.length, "walk finds exactly the expected problems");
    check(got.some((g) => g.includes("tune_fixed") && g.includes("later:sc_walk")), "unset flag points at where it's set later");
    check(!got.some((g) => g.includes("has_knapsack")), "flag set in Pip 1 carries into Pip 2");
    check(!got.some((g) => g.includes("village_won")), "beat's own sets count for later beats");
    check(!got.some((g) => g.includes("royal_title")), "sister scene's sure set counts after the beat");
    // switches
    const strict = await page.evaluate(() => { PT.anyOrder = false; PT.carry = false; const r = ptWalk().issues.map((x) => x.kind + " " + x.flag); PT.anyOrder = true; PT.carry = true; return r; });
    check(strict.includes("unset has_knapsack") && strict.includes("unset has_lolly_cap"), "switches: no carry and strict order report more: " + strict.join(", "));
  }
  await nav(page, "playcheck"); await shot(page, `playcheck-${scheme}`);
  const t = await page.textContent("#view");
  check(t.includes("Won’t work as written") && t.includes("3") && t.includes("Depends on how it’s played"), "check page lists red and amber");
  check(t.includes("It’s first set later, in the beat") || t.includes("first set later"), "check page says where it's set later");
  check(t.includes("Flags at the end of Pip 2") && t.includes("Coming in from earlier games"), "check page shows carried and end flags");
  const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `no sideways scroll on #playcheck (${w})`);
  // whole-game read
  await page.click('[data-act="pt-read"]'); await page.waitForTimeout(300);
  check((await page.evaluate(() => location.hash)) === "#read-sc-arrive", "read the whole game starts at the first scene");
  await shot(page, `read-title-${scheme}`);
  const tray = await page.textContent(".rdtray"); check(tray.includes("has_knapsack"), "tray shows the carried flag on the title card");
  // go to the bunting scene line u2
  await nav(page, "read-sc-bunting"); await page.evaluate(() => { S.rd = { id: "sc_bunting", i: 1 }; render(); }); await page.waitForTimeout(150);
  await shot(page, `read-line-${scheme}`);
  const rl = await page.textContent("#view"); check(rl.includes("never plays: met_mistle is always set by now"), "read shows the line's problem");
  // end card chains to next readable scene in walk order
  await page.evaluate(() => { S.rd = { id: "sc_bunting", i: 99 }; render(); }); await page.waitForTimeout(150);
  check((await page.textContent("#view")).includes("Next: The Organ wakes"), "end card's next follows story order");
  await shot(page, `read-end-${scheme}`);
  // tray toggle
  await page.click('[data-act="pt-tray"]'); await page.waitForTimeout(150);
  check(!(await page.$(".rdtray")), "tray hides"); await page.click('[data-act="pt-tray"]'); await page.waitForTimeout(150);
  check(!!(await page.$(".rdtray")), "tray shows again");
  // done goes back to the check page
  await nav(page, "read-sc-arrive"); await page.evaluate(() => { S.rdBack = "playcheck"; }); await page.click('[data-act="rd-close"]'); await page.waitForTimeout(200);
  if (scheme === "light") {
    await nav(page, "health"); const ht = await page.textContent("#view");
    check(ht.includes("Flags used before they’re set"), "health lists flags used before they're set"); await shot(page, `health-${scheme}`);
    await nav(page, "beats"); await page.click('.tabs button[data-to="beats"]'); await page.waitForTimeout(200);
    const tm = await page.textContent("#tabmenu"); check(tm.includes("Playthrough check"), "beats menu has Playthrough check"); await shot(page, `menu-${scheme}`);
    await page.keyboard.press("Escape");
    await nav(page, "flag-has-lolly-cap"); check((await page.textContent("#view")).includes("Used before it’s set"), "flag page links to the check");
    const dump = await page.evaluate(() => storyDump(0)); check(dump.includes("PLAYTHROUGH PROBLEMS"), "Claude's dump lists playthrough problems");
    // 12b: cinematics default to pip_ok
    const sl = await page.evaluate(() => { const r = shotList("pip_2"); return { go: r.go.map((x) => x[0]), pip: r.pip.map((x) => x[0]) }; });
    check(sl.go.includes("h1_new_cine_night_01") && sl.pip.includes("h1_old_cine_night_01") && sl.pip.includes("m1_screen_day_01"), "12b: new cinematic goes, pip_ok:false and screens held back: " + JSON.stringify(sl));
    await nav(page, "spec-h1-new-cine-night-01"); await shot(page, `spec-cine-${scheme}`);
    check((await page.textContent("#view")).includes("on by default for cinematics"), "12b: spec page says on by default");
    // a game with no flags
    await page.evaluate(() => { S.beatsGame = "pip_1"; }); await nav(page, "inbox"); await nav(page, "playcheck");
    const p1 = await page.textContent("#view"); check(p1.includes("✓ Nothing in Pip 1"), "Pip 1 is clear: " + p1.slice(0, 200)); await shot(page, `playcheck-p1-${scheme}`);
  }
  await ctx.close();
}
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open(false, scheme);
  await page.waitForTimeout(400);
  for (const h of ["playcheck", "read-sc-arrive", "spec-h1-new-cine-night-01"]) { await nav(page, h); const t = await page.evaluate(() => document.body.innerText); const bad = t.match(/.{0,60}(lolly|met_mistle|knapsack|Playthrough).{0,60}/); check(!bad, `guest #${h} shows nothing ${bad ? bad[0] : ""}`); }
  await shot(page, `guest-${scheme}`);
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
