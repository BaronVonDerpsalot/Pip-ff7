// Playwright check: where a scene plays in the game (screen, trigger, at, spot, copy, repeat), 9 Dec 2026. Run by hand, not part of the game.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/placement.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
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
  loose_ends: {}, inbox: {}, pitches: {}, claude_changes: {}, aliases: {}, specs: { h1_bandstand_day_01: { kind: "screen", game: "pip_2", place: "monarchs_wallow", contents: "A bandstand.", updated: "2026-12-08T00:00:00Z" }, h1_pole_cine_day_01: { kind: "cinematic", game: "pip_2", happens: "Pip climbs.", updated: "2026-12-08T00:00:00Z" } }, asset_manifest: {},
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
  await nav(page, "r-sc-bunting");
  check((await page.textContent("#view")).includes("not set yet"), `${scheme}: a scene with no placement says so`);
  await nav(page, "edit-sc-bunting"); await page.waitForTimeout(200);
  await shot(page, `placement-edit-${scheme}`);
  await page.selectOption("#d-pscreen", "h1_bandstand_day_01");
  await page.selectOption("#d-ptrigger", "talk");
  await page.fill("#d-pat", "Teeterlow");
  await page.fill("#d-pspot", "  at the foot of the pole  ");
  await page.selectOption("#d-pcopy", "dialogue");
  await page.selectOption("#d-prepeat", "once");
  await page.click('[data-act="save"]'); await page.waitForTimeout(400);
  const sc = await page.evaluate(() => window.__data.scenes.sc_bunting);
  check(sc.screen === "h1_bandstand_day_01" && sc.trigger === "talk" && sc.at === "teeterlow" && sc.spot === "at the foot of the pole" && sc.copy === "dialogue" && sc.repeat === "once", `${scheme}: editor saves placement, at resolved to an id: ` + JSON.stringify({ at: sc.at, spot: sc.spot }));
  check(sc.lines.length === 5, `${scheme}: lines untouched by the save`);
  await nav(page, "r-sc-bunting"); await shot(page, `placement-record-${scheme}`);
  const rt = await page.textContent("#view");
  check(rt.includes("Where it plays") && rt.includes("Talk to someone") && rt.includes("Mr Teeterlow") && rt.includes("at the foot of the pole"), `${scheme}: record page shows where it plays`);
  if (scheme === "light") {
    const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `no sideways scroll on the record (${w})`);
    await nav(page, "edit-sc-bunting"); const w2 = await page.evaluate(() => document.documentElement.scrollWidth); check(w2 <= 390, `no sideways scroll in the editor (${w2})`);
    // feed + godot lines + dumps
    const r = await page.evaluate(() => { const F = engineFeed("pip_2"); return { pl: F.scenes.find((x) => x.id === "sc_bunting").placement, txt: engGodotLines(F), rd: recordDump("sc_bunting"), sd: storyDump(0), md: toMarkdown(null), br: toBrief("pip_2", null, { lines: "on", closed: "on", inbox: "on" }) }; });
    check(r.pl && r.pl.screen === "h1_bandstand_day_01" && r.pl.trigger === "talk" && r.pl.at === "teeterlow" && r.pl.repeat === "once", "engine feed carries scene.placement: " + JSON.stringify(r.pl));
    check(/== sc_bunting\n#[^\n]*\n# where: on h1_bandstand_day_01 · talk to Mr Teeterlow · at the foot of the pole · conversation · once/.test(r.txt), "Godot lines file gets a # where: line");
    check(r.rd.includes("WHERE IT PLAYS: screen=h1_bandstand_day_01 trigger=talk at=teeterlow"), "Claude's record dump shows placement");
    check(r.sd.includes("SCREENS (ids for a scene's screen)") && r.sd.includes("h1_bandstand_day_01") && r.sd.includes("h1_pole_cine_day_01 (cinematic)"), "Claude's story dump lists screen ids");
    check(r.md.includes("Where it plays: on h1_bandstand_day_01") && r.br.includes("Where it plays: on h1_bandstand_day_01"), "Markdown and brief exports say where it plays");
    // write_scene
    const w3 = await page.evaluate(async () => {
      const T = Object.fromEntries(actionTools({}, {}, () => {}).map((t) => [t.name, t]));
      const out = {};
      out.made = await T.write_scene.execute({ checked: true, blockers: [], title: "Heron's one-liners", beat: "b_bunting", screen: "h1_bandstand_day_01", trigger: "talk", at: "teeterlow", spot: "on the jetty", copy: "bark", repeat: "cycle", lines: [{ speaker: "teeterlow", text: "Lovely day for it." }, { speaker: "teeterlow", text: "Mind the drop." }] });
      await new Promise((r) => setTimeout(r, 150));
      out.rec = window.__data.scenes[out.made.id];
      out.book = await T.write_scene.execute({ checked: true, blockers: [], title: "The Treaty of Wetfoot, page one", beat: "b_arrive", trigger: "read", at: "a damp book on the lectern", copy: "book", repeat: "always", lines: [{ speaker: "", text: "Being a true account of the drying." }] });
      await new Promise((r) => setTimeout(r, 150));
      out.bookRec = window.__data.scenes[out.book.id];
      try { await T.write_scene.execute({ checked: true, blockers: [], scene_id: out.made.id, screen: "no_such_screen" }); out.bad = "accepted"; } catch (e) { out.bad = e.message; }
      out.badEnum = await T.write_scene.execute({ checked: true, blockers: [], scene_id: out.made.id, copy: "poem" }).then(() => window.__data.scenes[out.made.id].copy);
      out.clear = await T.write_scene.execute({ checked: true, blockers: [], scene_id: out.made.id, spot: "" }).then(() => window.__data.scenes[out.made.id].spot);
      return out;
    });
    check(w3.made.ok && w3.rec.copy === "bark" && w3.rec.repeat === "cycle" && w3.rec.at === "teeterlow" && w3.rec.screen === "h1_bandstand_day_01", "write_scene sets placement for NPC one-liners");
    check(w3.book.ok && w3.bookRec.at === "a damp book on the lectern" && w3.bookRec.copy === "book" && !w3.bookRec.screen, "a lore book with free-text at and no screen yet");
    check(/no screen or cinematic spec/.test(w3.bad), "write_scene refuses an unknown screen: " + w3.bad);
    check(w3.badEnum === undefined, "an unknown kind of text is dropped");
    check(w3.clear === undefined, "an empty string clears a field");
    // return file from an agent sets placement on an existing brainstorm scene
    const imp = await page.evaluate(async () => {
      S.im = imBuild({ format: "story_room_return_v1", by: "test agent", changes: [{ op: "update", type: "scenes", id: "sc_bunting", fields: { spot: { from: "at the foot of the pole", to: "halfway up the pole" } } }] });
      const lock = S.im.cards[0].lock; S.im.cards.forEach((c) => { if (!c.lock) c.state = "accept"; }); await imApply(); await new Promise((r) => setTimeout(r, 200));
      return { lock, spot: window.__data.scenes.sc_bunting.spot };
    });
    check(!imp.lock && imp.spot === "halfway up the pole", "a return file can set where a scene plays: " + JSON.stringify(imp));
    // canon scenes: where it plays isn't story, so agents and Claude may set it alone, but nothing else
    const cn = await page.evaluate(async () => {
      await put("scenes", "sc_bunting", { ...S.scenes.sc_bunting, status: "canon" }); await new Promise((r) => setTimeout(r, 150));
      const b = imBuild({ format: "story_room_return_v1", by: "test agent", changes: [
        { op: "update", type: "scenes", id: "sc_bunting", fields: { repeat: { from: "once", to: "always" } } },
        { op: "update", type: "scenes", id: "sc_bunting", fields: { repeat: { from: "once", to: "always" }, title: { from: "Bunting at the top of the pole", to: "x" } } }] });
      const T = Object.fromEntries(actionTools({}, {}, () => {}).map((t) => [t.name, t]));
      let ws = "ok"; try { await T.write_scene.execute({ checked: true, blockers: [], scene_id: "sc_bunting", copy: "narration" }); } catch (e) { ws = e.message; }
      let wl = "ok"; try { await T.write_scene.execute({ checked: true, blockers: [], scene_id: "sc_bunting", copy: "dialogue", title: "New" }); } catch (e) { wl = e.message; }
      await new Promise((r) => setTimeout(r, 150));
      return { l0: b.cards[0].lock, l1: b.cards[1].lock, ws, wl, copy: window.__data.scenes.sc_bunting.copy, title: window.__data.scenes.sc_bunting.title };
    });
    check(!cn.l0 && /canon/.test(cn.l1), "an agent may set placement alone on a canon scene, not other fields: " + JSON.stringify([cn.l0, cn.l1]));
    check(cn.ws === "ok" && cn.copy === "narration" && /canon/.test(cn.wl) && cn.title === "Bunting at the top of the pole", "write_scene: placement alone on canon is fine, a retitle isn't");
  }
  await ctx.close();
}
// the return file that places the copy from the 8 Dec handover imports cleanly into that story
{
  const root = PAGE.replace(/\/tools\/story_room\/index\.html$/, "");
  const d = JSON.parse(fs.readFileSync(root + "/docs/story/data.json", "utf8")); const ret = JSON.parse(fs.readFileSync(root + "/docs/story/returns/story-return-ho-20261208-0136-010b11.json", "utf8"));
  const m = (a) => Object.fromEntries((a || []).map(({ id, ...r }) => [id, r]));
  const real = { ...seed, games: m(d.games), entries: m(d.entries), beats: m(d.beats), scenes: m(d.scenes), loose_ends: m(d.loose_ends), specs: m(d.specs), flags: {}, asset_manifest: {}, shared_entries: {} };
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 } }); const page = await ctx.newPage();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  page.on("pageerror", (e) => errors.push("[real] " + e.message));
  await page.addInitScript(mock, { seedJson: JSON.stringify(real), owner: true });
  await page.goto("file://" + PAGE + "#more"); await page.waitForTimeout(800);
  const r = await page.evaluate(async (ret) => { S.im = imBuild(ret); const cards = S.im.cards.map((c) => ({ op: c.op, id: c.id, lock: c.lock })); S.im.cards.forEach((c) => { if (!c.lock) c.state = "accept"; }); await imApply(); await new Promise((r) => setTimeout(r, 300));
    const a = window.__data.scenes.mid_step_into_the_marsh, w = window.__data.scenes.the_wrong_door; return { cards, a: { screen: a.screen, trigger: a.trigger, status: a.status, lines: a.lines.length }, w: { at: w.at, screen: w.screen }, txt: engGodotLines(engineFeed("pip_2")) }; }, ret);
  check(r.cards.every((c) => !c.lock), "the 9 Dec placement return file has no locked cards: " + JSON.stringify(r.cards));
  check(r.a.screen === "m1_arrival_morning_01" && r.a.trigger === "enter" && r.a.status === "canon" && r.a.lines === 18, "the canon opening scene is placed and otherwise untouched");
  check(r.w.at === "the prelude's door rooms" && !r.w.screen, "the prelude is placed with no screen yet");
  check(r.txt.includes("== mid_step_into_the_marsh") && r.txt.includes("# where: on m1_arrival_morning_01 · when Pip walks in"), "the real lines file says where the opening plays");
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
