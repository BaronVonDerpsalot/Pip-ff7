// Probe for the 3D-first board: node tools/map_board/tests/board3d.test.mjs [outdir]
// Checks: no page errors, 3D status buttons, Godot link field, square map, asset list, painted-track toggle.
import { createRequire } from "module";
import { fileURLToPath } from "url";
import path from "path";
const require = createRequire(import.meta.url);
const { chromium } = require("playwright");
const here = path.dirname(fileURLToPath(import.meta.url));
const board = "file://" + path.join(here, "..", "board.html");
const out = process.argv[2];
let fails = 0;
const ok = (c, m) => { console.log((c ? "PASS " : "FAIL ") + m); if (!c) fails++; };
const browser = await chromium.launch();
const page = await (await browser.newContext({ viewport: { width: 1500, height: 950 } })).newPage();
const errors = [];
page.on("pageerror", e => errors.push(String(e)));
await page.goto(board);
await page.waitForTimeout(600);
const vis = s => page.evaluate(s => { const e = document.querySelector(s); return !!e && getComputedStyle(e).display !== "none"; }, s);
ok(!(await vis("#bQueue")) && !(await vis("#bDepth")), "Review and Depth hidden by default");
ok(await vis("#bMap3d") && await vis("#bAssets") && await vis("#bTrack"), "Square map, Assets and Painted track buttons shown");
// square map
await page.click("#bMap3d");
await page.waitForSelector("#sqm.on");
const tiles = await page.locator("#sqsvg .sqt").count();
ok(tiles > 20, "square map draws squares (" + tiles + ")");
if (out) await page.screenshot({ path: path.join(out, "squaremap.png") });
await page.locator("#sqsvg .sqt").first().click();
ok(await page.locator("#sqGo").count() === 1, "clicking a square opens its side panel");
// pick the Wickwater market square if present, else any with a Godot link
const hasLink = await page.evaluate(() => [...document.querySelectorAll("#sqsvg .sqt text")].some(t => /Godot/.test(t.textContent)));
ok(hasLink, "at least one square shows a Godot link (Market square default)");
await page.click("#sqClose");
// assets
await page.click("#bAssets");
await page.waitForSelector("#astm.on");
ok(await page.locator("#astGrid .ac").count() === 27, "asset list has 27 entries (26 GLBs + missing glasses)");
await page.selectOption("#astCat", "baddie");
ok(await page.locator("#astGrid .ac").count() === 4, "baddie filter shows 4");
await page.selectOption("#astCat", "");
await page.locator("#astGrid .ac select").first().selectOption("Placed in a square");
ok(await page.evaluate(() => JSON.parse(localStorage.getItem("pipAssets3d")).wick_stilt.stage) === "Placed in a square", "asset stage saved");
if (out) await page.screenshot({ path: path.join(out, "assets.png") });
await page.click("#astClose");
// scene details
await page.locator("button.open").first().click();
await page.waitForTimeout(600);
await page.locator("button.open").first().click();
await page.waitForTimeout(600);
await page.locator(".card .nm").first().click();
await page.waitForTimeout(300);
const insp = await page.locator("#insp").innerText();
ok(/3D STATUS/i.test(insp) && /GODOT SCENE/i.test(insp) && !/ART PROMPT IDEA/i.test(await page.locator("#insp label").allInnerTexts().then(a=>a.join("\n"))), "scene Details shows 3D status and Godot field, no art prompt");
if (out) await page.screenshot({ path: path.join(out, "details.png") });
// painted track toggle
await page.click("#bTrack");
ok(await vis("#bQueue") && await vis("#bDepth"), "Painted track toggle shows Review and Depth");
await page.click("#bTrack");
ok(!(await vis("#bQueue")), "toggle hides them again");
ok(errors.length === 0, "no page errors" + (errors.length ? ": " + errors[0] : ""));
await browser.close();
process.exit(fails ? 1 : 0);
