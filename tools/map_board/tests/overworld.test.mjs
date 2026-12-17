// Drives board.html's Overworld view with Playwright: node tools/map_board/tests/overworld.test.mjs [screenshot.png]
// Checks reroll, pin by dragging, reroll keeping the pin, bends, undo, persistence, export checked by overworld.js.
import { createRequire } from "module";
import { fileURLToPath } from "url";
import path from "path";
import fs from "fs";
import os from "os";
import { execFileSync } from "child_process";
const require = createRequire(import.meta.url);
const { chromium } = require("playwright");
const here = path.dirname(fileURLToPath(import.meta.url));
const board = "file://" + path.join(here, "..", "board.html");
const shot = process.argv[2];
let fails = 0;
const ok = (c, m) => { console.log((c ? "ok   " : "FAIL ") + m); if (!c) fails++; };

const browser = await chromium.launch();
const ctx = await browser.newContext({ viewport: { width: 1400, height: 900 } });
const page = await ctx.newPage();
const errors = [];
page.on("pageerror", e => errors.push(String(e)));
await page.goto(board);
await page.click("#bOver");
await page.waitForSelector("#ow.on");
ok(await page.locator("#owside .good").count() === 1, "default layout checks out");
const st = () => page.evaluate(() => JSON.parse(JSON.stringify(OWV.state.doc)));
const screen = (x, z) => page.evaluate(([x, z]) => { const r = document.querySelector("#owsvg").getBoundingClientRect(), c = OWV.state.cam; return [r.left + c.x + x * c.k, r.top + c.y + z * c.k]; }, [x, z]);
const drag = async (from, to) => { await page.mouse.move(...from); await page.mouse.down(); await page.mouse.move(from[0] + (to[0] - from[0]) / 2, from[1] + (to[1] - from[1]) / 2, { steps: 4 }); await page.mouse.move(...to, { steps: 4 }); await page.mouse.up(); };

let d0 = await st();
const B0 = d0.landmarks.filter(l => l.stretch === "B").map(l => l.id + "@" + l.p);
const A0 = JSON.stringify(d0.landmarks.filter(l => l.stretch === "A"));
ok(B0.length > 0, "stretch B has landmarks (" + B0.length + ")");

// pin one by dragging it
const lm = d0.landmarks.find(l => l.stretch === "B" && l.kind === "lone_tree");
const from = await screen(...lm.p), to = [from[0] + 60, from[1] + 30];
await drag(from, to);
let d1 = await st(), pinned = d1.landmarks.find(l => l.id === lm.id);
ok(pinned && pinned.pinned && (pinned.p[0] !== lm.p[0] || pinned.p[1] !== lm.p[1]), "dragging a landmark moves and pins it");

// reroll B: the pinned one stays, the loose ones change, A is untouched
await page.click("#owB");
let d2 = await st(), still = d2.landmarks.find(l => l.id === lm.id);
ok(still && still.pinned && still.p.join() === pinned.p.join(), "reroll keeps the pinned landmark where it is");
const B2 = d2.landmarks.filter(l => l.stretch === "B" && !l.pinned).map(l => l.p.join());
const B1 = d1.landmarks.filter(l => l.stretch === "B" && !l.pinned).map(l => l.p.join());
ok(B2.length > 0 && B2.join("|") !== B1.join("|"), "reroll moves the loose landmarks");
ok(JSON.stringify(d2.landmarks.filter(l => l.stretch === "A")) === A0, "stretch A is untouched");
ok(d2.stretches.find(s => s.id === "B").roll === 1, "roll counter went up");
const problems = await page.evaluate(() => OWV.state.problems);
ok(problems.length === 0, "layout still checks out after the reroll " + JSON.stringify(problems));

// undo and redo
await page.click("#owUndo");
let d3 = await st();
ok(d3.stretches.find(s => s.id === "B").roll === 0, "undo takes the reroll back");
await page.click("#owRedo");

// reshape: drag a chokepoint, add a bend with a double-click on the road
const lenBefore = (await st()).roads.find(r => r.id === "road_A").len;
const a2 = (await st()).chokepoints.find(c => c.id === "A2");
const sa = await screen(...a2.p);
await drag(sa, [sa[0] + 14, sa[1] + 12]);
const a2b = (await st()).chokepoints.find(c => c.id === "A2");
ok(a2b.p.join() !== a2.p.join(), "chokepoint drags");
const lenAfter = (await st()).roads.find(r => r.id === "road_A").len;
ok(lenAfter !== lenBefore, "road is rebuilt after the drag (" + lenBefore + " to " + lenAfter + " m)");
const nodes0 = (await st()).stretches.find(s => s.id === "B").path.length;
const dd = await st(), rd = dd.roads.find(r => r.id === "road_B");
const clear = rd.pts.filter(q => [...dd.landmarks, ...dd.chokepoints, ...dd.regions].every(o => Math.hypot(o.p[0] - q[0], o.p[1] - q[1]) > 40) && dd.stretches.find(s => s.id === "B").path.every(n => !n.p || Math.hypot(n.p[0] - q[0], n.p[1] - q[1]) > 20));
const mid = clear[Math.floor(clear.length / 2)], sm = await screen(...mid);
await page.mouse.dblclick(sm[0], sm[1]);
ok((await st()).stretches.find(s => s.id === "B").path.length === nodes0 + 1, "double-click on a road adds a bend");

// add a side spot and a pond
await page.click("#owAddSpot");
ok((await st()).sideSpots.length === 1, "side spot added");
const sp = (await st()).sideSpots[0], ss = await screen(...sp.p);
await drag(ss, [ss[0] + 160, ss[1] - 40]);
ok((await st()).sideSpots[0].p.join() !== sp.p.join(), "side spot drags");
await page.click("#owAddPond");
ok((await st()).land.water.length === 4, "pond added");

await page.waitForTimeout(800);
const saved = JSON.parse(await page.evaluate(() => localStorage.getItem("pipOverworld"))).json;

// export and check with the CLI
const out = path.join(os.tmpdir(), "ow-export.json");
fs.writeFileSync(out, await page.evaluate(() => OWV.exportDoc()));
let cli = "";
try { cli = execFileSync("node", [path.join(here, "..", "overworld.js"), "check", out], { encoding: "utf8" }); } catch (e) { cli = String(e.stdout || e); }
ok(/^OK/m.test(cli), "exported file passes overworld.js check: " + cli.trim().replace(/\n/g, " | "));

// reload: the layout comes back
await page.reload();
await page.click("#bOver");
await page.waitForSelector("#ow.on");
const again = await st();
ok(again.stretches.find(s => s.id === "B").roll === 1 && again.landmarks.find(l => l.id === lm.id).pinned && again.sideSpots.length === 1, "layout survives a reload");
ok(JSON.stringify(again) === JSON.stringify(JSON.parse(saved)), "reloaded layout equals the saved one");

if (shot) await page.screenshot({ path: shot });
ok(errors.length === 0, "no page errors " + errors.join(" | "));
await ctx.close();

// with a database: edits are written to overworld/main, and a saved layout from there is loaded
{
  const c2 = await browser.newContext({ viewport: { width: 1400, height: 900 } });
  const p2 = await c2.newPage();
  await p2.addInitScript(() => {
    const store = {}, subs = {};
    const col = n => ({
      onSnapshot(cb) { (subs[n] = subs[n] || []).push(cb); setTimeout(() => cb(snap(n)), 0); return () => {}; },
      doc: id => ({
        get: async () => ({ exists: !!(store[n] || {})[id], data: () => (store[n] || {})[id], metadata: {} }),
        set: async d => { (store[n] = store[n] || {})[id] = JSON.parse(JSON.stringify(d)); },
        delete: async () => { delete (store[n] || {})[id]; },
      }),
    });
    const snap = n => ({ metadata: { fromCache: false }, docs: Object.entries(store[n] || {}).map(([id, d]) => ({ id, data: () => d })) });
    window.__store = store;
    window.claude = { use: async k => (k === "db" ? { collection: col } : null) };
  });
  await p2.goto(board);
  await p2.click("#bOver");
  await p2.waitForSelector("#ow.on");
  await p2.click("#owAll");
  await p2.waitForTimeout(1200);
  const rec = await p2.evaluate(() => (window.__store.overworld || {}).main);
  ok(rec && rec.format === "pip-overworld-v1" && JSON.parse(rec.json).stretches.every(x => x.roll === 1), "edits are written to overworld/main");
  fs.writeFileSync(path.join(os.tmpdir(), "ow-db.json"), JSON.parse(rec.json) && rec.json);
  let cli2 = "";
  try { cli2 = execFileSync("node", [path.join(here, "..", "overworld.js"), "check", path.join(os.tmpdir(), "ow-db.json")], { encoding: "utf8" }); } catch (e) { cli2 = String(e.stdout || e); }
  ok(/^OK/m.test(cli2), "the database copy passes overworld.js check");
  await c2.close();
}
await browser.close();
console.log(fails ? fails + " FAILED" : "all passed");
process.exit(fails ? 1 : 0);
