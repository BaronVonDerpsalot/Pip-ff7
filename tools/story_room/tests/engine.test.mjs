// Playwright check for the Story Room engine export (build item 6, 8 Dec 2026). Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/engine.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots [docs/story/data.json]
// Needs the playwright package resolvable from this folder (e.g. a node_modules symlink to the global one).
// With a data.json (a handover pack's), it also builds every game's feed from real data and reports sizes.
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], OUT = process.argv[3] || "/home/user/work/shots", REAL = process.argv[4];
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
seed.specs.m1_screen_day_01.exits = [{ to: "m1_next_day_01", edge: "top" }];
seed.specs.m1_screen_day_01.route = "In at the bottom edge, out at the top.";
seed.asset_manifest = { m1_screen_day_01: { spec: "m1_screen_day_01", paths: ["assets/screens/m1/screen.png"], picked: "2026-12-01" } };
seed.flags = { has_lolly_cap: { means: "Pip is wearing the lolly cap", game: "pip_2" } };
seed.scenes.sc_arrive.lines.push(L("a3", "pip", "Hmm.", { draft: "roleplay" }));
seed.scenes.sc_arrive.status = "canon";

for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open(true, scheme);
  if (scheme === "light") {
    const F = await page.evaluate(() => engineFeed("pip_2"));
    check(F.schema === "pip_engine_v1" && F.game === "pip_2", "feed has schema and game");
    check(F.scenes.map((s) => s.id).join() === "sc_arrive,sc_tadpoles,sc_bunting,sc_organ,sc_walk", "scenes in story order: " + F.scenes.map((s) => s.id).join());
    const t2 = F.scenes.find((s) => s.id === "sc_tadpoles").lines.find((l) => l.k === "t2");
    check(JSON.stringify(t2.when) === '{"all":["has_lolly_cap"]}' && JSON.stringify(t2.sets) === '{"on":["bulratha_likes_hat"]}', "line flags as lists");
    const o2 = F.scenes.find((s) => s.id === "sc_organ").lines.find((l) => l.k === "o2");
    check(JSON.stringify(o2.sets) === '{"off":["has_lolly_cap"]}' && !o2.speaker, "clears and narration");
    const u2 = F.scenes.find((s) => s.id === "sc_bunting").lines.find((l) => l.k === "u2");
    check(JSON.stringify(u2.when) === '{"none":["met_mistle"]}', "not-flag as none");
    check(F.beats.find((b) => b.id === "b_organ").needs.all.length === 3 && F.beats.find((b) => b.id === "b_quests").sets.on[0] === "village_won", "beat needs and sets");
    check(F.flags_in.some((f) => f.id === "has_knapsack"), "flags carried in from Pip 1");
    check(F.flags.find((f) => f.id === "has_lolly_cap").means === "Pip is wearing the lolly cap", "flag meaning");
    check(F.speakers.bulratha.name === "Her Moistness Bulratha" && F.speakers.pip, "speakers named");
    const sc = F.screens.find((s) => s.id === "m1_screen_day_01");
    check(sc.files[0] === "assets/screens/m1/screen.png" && sc.exits[0].to === "m1_next_day_01" && sc.route, "screen files, exits and route");
    check(F.screens.find((s) => s.id === "h1_old_cine_night_01").pip === false && F.screens.find((s) => s.id === "h1_new_cine_night_01").pip === true, "cinematic pip flag");
    const js = JSON.stringify(F);
    check(!/body|Into the marsh|Frog mum|contents|Pip runs at the camera/.test(js), "no bodies or art direction in the feed");
    check(F.scenes.find((s) => s.id === "sc_arrive").lines.find((l) => l.k === "a3").draft === true, "draft lines marked");
    // the Godot lines file, read the way scripts/dialogue_box.gd reads it
    const txt = await page.evaluate(() => engGodotLines(engineFeed("pip_2")));
    fs.writeFileSync(`${OUT}/pip_2.txt`, txt);
    const conv = (id) => { const out = []; let inside = false; for (let line of txt.split("\n")) { line = line.trim(); if (!line || line.startsWith("#")) continue; if (line.startsWith("==")) { inside = line.slice(2).trim() === id; continue; } if (!inside) continue; if (line.startsWith("(")) out.push(["", line]); else { const c = line.indexOf(":"); out.push(c > 0 ? [line.slice(0, c).trim(), line.slice(c + 1).trim()] : ["", line]); } } return out; };
    const tad = conv("sc_tadpoles");
    check(tad.length === 3 && tad[0][0] === "Her Moistness Bulratha" && tad[0][1] === "My babies! Forty of them!" && tad[2][0] === "" && tad[2][1] === "(Pip is made a minor royal.)", "dialogue box parses a conversation: " + JSON.stringify(tad));
    check(txt.includes("#? only if has_lolly_cap; sets bulratha_likes_hat"), "flags ride as #? comments");
    check(txt.includes("# The lost tadpoles · brainstorm") && txt.includes("# Mid-step into the marsh · canon"), "status per conversation");
    // live feed
    await page.waitForTimeout(4800);
    const feed = await page.evaluate(() => window.__data.engine_feed);
    check(feed && feed.pip_2 && feed.pip_2.godot_lines === txt && JSON.parse(feed.pip_2.json).schema === "pip_engine_v1", "live feed written: " + Object.keys(feed || {}).join());
    const gen = feed?.pip_2?.generated;
    await page.evaluate(() => syncEngine(false)); await page.waitForTimeout(200);
    check((await page.evaluate(() => window.__data.engine_feed.pip_2.generated)) === gen, "no rewrite when nothing changed");
    await page.evaluate(() => { const s = JSON.parse(JSON.stringify(S.scenes.sc_walk)); s.lines[0].text = "The band finds the note at last."; return put("scenes", "sc_walk", s); });
    await page.waitForTimeout(4800);
    check((await page.evaluate(() => window.__data.engine_feed.pip_2.godot_lines)).includes("at last"), "feed follows a story change");
    // the shot list rides in the same doc (9 Dec), every area, dated by the story not the clock
    const sf = await page.evaluate(() => { const d = window.__data.engine_feed.pip_2; return { shots: d.shots, file: d.shots_file, all: shotText("pip_2", "", engineFeed("pip_2").story_date) }; });
    check(sf.file === "shots-pip-ff7.md" && sf.shots === sf.all && sf.shots.includes("# Shot list: Pip 2") && sf.shots.includes("Pip runs at the camera"), "live feed carries the shot list: " + sf.file);
    const g2 = await page.evaluate(() => window.__data.engine_feed.pip_2.generated);
    await page.evaluate(() => put("specs", "h1_new_cine_night_01", { ...S.specs.h1_new_cine_night_01, happens: "Pip runs at the camera past a crooked post." }));
    await page.waitForTimeout(4800);
    const sf2 = await page.evaluate(() => window.__data.engine_feed.pip_2);
    check(sf2.generated !== g2 && sf2.shots.includes("crooked post"), "feed follows a spec change");
  }
  await page.evaluate(() => { S.exp = null; localStorage.setItem("sr_exp", JSON.stringify({ game: "pip_2" })); });
  await nav(page, "more"); await page.waitForTimeout(scheme === "dark" ? 4800 : 0); // let the live brief and feed land first, so a re-render doesn't wipe the copy box
  const sec = await page.$("text=For the game engine"); if (sec) await sec.scrollIntoViewIfNeeded();
  await page.waitForTimeout(200);
  const vt = await page.textContent("#view");
  check(vt.includes("For the game engine") && vt.includes("Download pip_2.txt") && vt.includes("engine_feed/pip_2"), "export section shows engine export");
  const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `no sideways scroll on Room (${w})`);
  await page.click('[data-act="exp-eng"][data-f="godot"]'); await page.waitForTimeout(200);
  check((await page.inputValue("#engbox textarea")).startsWith("# Pip 2"), "no downloads: copy box shows the file");
  const box = await page.$("#engbox"); await box.scrollIntoViewIfNeeded();
  await page.screenshot({ path: `${OUT}/engine-${scheme}.png` });
  await ctx.close();
}
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open(false, scheme);
  await page.waitForTimeout(400);
  await nav(page, "more"); const t = await page.evaluate(() => document.body.innerText);
  check(!/game engine|engine_feed|lolly/.test(t), "guest Room shows no engine export");
  const subs = await page.evaluate(() => window.__subs); check(!subs.includes("engine_feed"), "guest never subscribes to engine_feed");
  await shot(page, `guest-${scheme}`);
  await ctx.close();
}
if (REAL) {
  const d = JSON.parse(fs.readFileSync(REAL, "utf8")); const col = (a) => Object.fromEntries((a || []).map(({ id, ...r }) => [id, r]));
  const real = { ...seed, games: col(d.games), entries: col(d.entries), beats: col(d.beats), scenes: col(d.scenes), loose_ends: col(d.loose_ends), specs: col(d.specs), flags: {}, asset_manifest: {}, shared_entries: {} };
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 } }); const page = await ctx.newPage();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  page.on("pageerror", (e) => errors.push(`[real] ${e.message}`));
  await page.addInitScript(mock, { seedJson: JSON.stringify(real), owner: true });
  await page.goto("file://" + PAGE + "#more"); await page.waitForTimeout(5500);
  const sizes = await page.evaluate(() => engGames().map(([g]) => { const F = engineFeed(g); return `${g}: ${F.scenes.length} scenes, ${F.beats.length} beats, ${F.screens.length} screens, json ${engJson(F).length} chars, lines ${engGodotLines(F).length} chars`; }));
  console.log(sizes.join("\n"));
  const feed = await page.evaluate(() => Object.keys(window.__data.engine_feed || {})); check(feed.includes("pip_2"), "real data: live feed written for " + feed.join());
  const rs = await page.evaluate(() => { const d = window.__data.engine_feed.pip_2; return d ? { shots: d.shots.length, chars: d.chars } : null; });
  check(rs && rs.shots > 1000, "real data: the shot list is in the feed: " + JSON.stringify(rs));
  fs.writeFileSync(`${OUT}/real-pip_2.txt`, await page.evaluate(() => engGodotLines(engineFeed("pip_2"))));
  fs.writeFileSync(`${OUT}/real-pip_2.json`, await page.evaluate(() => engJson(engineFeed("pip_2"))));
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
