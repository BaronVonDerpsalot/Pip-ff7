// Playwright check for the twin sync helper (8 Dec 2026): page builds, packs that carry the page,
// the twin updating its own page, the load preview, and the return file naming the twin's page. Run by hand.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/twin-sync.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
// Needs the playwright package resolvable from this folder (e.g. a node_modules symlink to the global one).
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], OUT = process.argv[3] || "/home/user/work/shots";
fs.mkdirSync(OUT, { recursive: true });
const NEW = fs.readFileSync(PAGE, "utf8");
// the twin runs an older page: same app, one line different in its script
const OLD = NEW.replace("boot();\n</script>", "boot(); // an older build\n</script>");
const URL = "https://story-room.test/index.html";

const story = {
  games: { series: { name: "Series", order: 0 }, pip_2: { name: "Pip 2", order: 2 } },
  entries: { pip: { name: "Pip", kind: "character", game: "series", status: "canon", body: "A little chibi creature." },
    mistle: { name: "Mistle", kind: "character", game: "pip_2", status: "brainstorm", body: "Tiny fairy." } },
  beats: { b_arrive: { title: "Pip arrives", game: "pip_2", order: 10, status: "canon", body: "Into the marsh." } },
  scenes: { sc_arrive: { title: "Mid-step into the marsh", beat: "b_arrive", order: 10, lines: [{ k: "a1", speaker: "mistle", text: "Wipe your feet." }] } },
  loose_ends: { le_hat: { question: "Whose hat?", game: "pip_2", open: true } },
};
const empty = { games: {}, entries: {}, beats: {}, scenes: {}, loose_ends: {} };
const rest = { inbox: {}, pitches: {}, claude_changes: {}, aliases: {}, specs: {}, asset_manifest: {}, flags: {}, shared_entries: {}, ideas: {}, requests: {}, share_overrides: {}, briefs: {}, roleplays: {}, twin: {}, twin_base: {}, engine_feed: {} };

const mock = ({ seedJson, owner, artifact, drive }) => {
  const data = JSON.parse(seedJson); const subs = {}; window.__subs = []; window.__data = data; window.__published = [];
  const snap = (c) => ({ metadata: { fromCache: false }, docs: Object.entries(data[c] || {}).map(([id, d]) => ({ id, data: () => JSON.parse(JSON.stringify(d)) })) });
  const fire = (c) => (subs[c] || []).forEach((cb) => setTimeout(() => cb(snap(c)), 0));
  const db = { collection: (c) => ({
    onSnapshot: (cb) => { window.__subs.push(c); (subs[c] = subs[c] || []).push(cb); setTimeout(() => cb(snap(c)), 5); return () => {}; },
    get: async () => snap(c),
    doc: (id) => ({
      set: async (d) => { if (!owner) { const e = new Error("no"); e.code = "invalid_argument"; throw e; } (data[c] = data[c] || {})[id] = JSON.parse(JSON.stringify(d)); fire(c); },
      delete: async () => { if (data[c]) delete data[c][id]; fire(c); },
    }),
  }) };
  const art = artifact ? { publish: async (html) => { window.__published.push(html.length); window.__publishedBuild = appBuildOf(html); } } : null;
  window.__downloads = [];
  const downloads = { save: async ({ filename, data }) => { window.__downloads.push({ filename, data: typeof data === "string" ? data : "(blob)" }); } };
  // Google Drive, as the connector answers: files live in window.__drive (title, text, modified)
  window.__drive = drive ? drive.files : []; window.__driveCalls = [];
  const b64 = (t) => { const u = new TextEncoder().encode(t); let s = ""; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000)); return btoa(s); };
  const fail = (code, message) => Object.assign(new Error(message || code), { code });
  const mcp = drive ? {
    listTools: async () => ({ servers: [{ server: "Google Drive", authStatus: "connected", tools: [] }], fileArgs: !!drive.fileArgs }),
    callTool: async (server, tool, input) => {
      window.__driveCalls.push(tool);
      if (drive.error) throw fail(drive.error);
      if (server !== "Google Drive") throw fail("server_not_connected");
      if (tool === "create_file") {
        let text = input.textContent;
        if (input.base64Content && input.base64Content.$file) text = await input.base64Content.$file.data.text();
        if (typeof text !== "string" || !input.disableConversionToGoogleType) throw fail("tool_error", "bad create");
        const f = { id: "f" + (window.__drive.length + 1), title: input.title, text, modified: new Date(Date.now() + window.__drive.length * 1000).toISOString() };
        window.__drive.push(f); return { content: [], payload: { id: f.id, title: f.title } };
      }
      if (tool === "search_files") {
        const m = input.query.match(/title contains '((?:[^'\\]|\\.)*)'/); const q = m ? m[1].replace(/\\'/g, "'") : "";
        const files = window.__drive.filter((f) => !f.trashed && f.title.includes(q)).sort((a, b) => b.modified.localeCompare(a.modified)).map(({ id, title, modified }) => ({ id, title, modifiedTime: modified, mimeType: "application/json" }));
        return { content: [], payload: { files } };
      }
      if (tool === "trash_file") { const f = window.__drive.find((x) => x.id === input.fileId); if (!f) throw fail("tool_error", "not found"); f.trashed = true; return { content: [], payload: {} }; }
      if (tool === "download_file_content") { const f = window.__drive.find((x) => x.id === input.fileId); if (!f) throw fail("tool_error", "not found"); return { content: [], payload: { content: b64(f.text), mimeType: "application/json" } }; }
      throw fail("not_in_manifest");
    },
  } : null;
  window.claude = { use: async (k) => k === "db" ? db : k === "user" ? { isOwner: async () => owner } : k === "artifact" ? art : k === "downloads" ? downloads : k === "mcp" ? mcp : null };
};

const browser = await chromium.launch();
const errors = [];
const check = (cond, msg) => { if (!cond) { errors.push("FAIL: " + msg); console.log("FAIL", msg); } else console.log("ok  ", msg); };
async function open({ owner = true, scheme = "light", src = NEW, seed, artifact = true, hash = "more", drive = null }) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: scheme, deviceScaleFactor: 2 });
  const page = await ctx.newPage();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  await page.route(URL, (r) => r.fulfill({ status: 200, contentType: "text/html", body: src }));
  page.on("pageerror", (e) => errors.push(`[${owner ? "owner" : "guest"} ${scheme}] ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error" && !/net::ERR_FAILED|Failed to load resource/.test(m.text())) errors.push(`[console ${scheme}] ${m.text()}`); });
  await page.addInitScript(mock, { seedJson: JSON.stringify({ ...rest, ...seed }), owner, artifact, drive });
  await page.goto(URL + "#" + hash);
  await page.waitForTimeout(700);
  return { ctx, page };
}
const twinText = (page) => page.evaluate(() => document.querySelector("#view").innerText);
const pick = async (page, act, name, buf, mime) => {
  const [fc] = await Promise.all([page.waitForEvent("filechooser"), page.click(`[data-im="${act}"]`)]);
  await fc.setFiles({ name, mimeType: mime, buffer: buf }); await page.waitForTimeout(500);
};

// 1. the original: its build, and a pack that carries it
let zip, zip2;
{
  const { ctx, page } = await open({ seed: story });
  const b = await page.evaluate(() => appBuildLoad());
  check(/^[0-9a-f]{8}$/.test(b || ""), "original knows its page build: " + b);
  const nb = await page.evaluate((s) => appBuildOf(s), NEW), ob = await page.evaluate((s) => appBuildOf(s), OLD);
  check(nb === b && ob && ob !== nb, "build follows the script, not the title");
  check(await page.evaluate((s) => appBuildOf(s.replace(/<title>[^<]*<\/title>/, "<title>Story Room (twin)</title>")), NEW) === b, "a renamed twin keeps the same build");
  const pack = await page.evaluate(async () => { const p = hoBuild(); const d = JSON.parse(p.files.find((f) => f.name === "data.json").text); const z = new Uint8Array(await hoZip(p.files, p.name).arrayBuffer()); return { app_build: d.app_build, hasApp: p.files.some((f) => f.name === "app/index.html"), zip: Array.from(z) }; });
  check(pack.app_build === b && pack.hasApp, "the pack's data.json names the build and the zip carries the page");
  zip = Buffer.from(pack.zip);
  // a second pack after edits: one changed, one new, one gone
  await page.evaluate(async () => { await put("entries", "mistle", { ...S.entries.mistle, body: "Tiny fairy, very cross." }); await put("entries", "badger", { name: "Badger", kind: "character", game: "pip_2", status: "brainstorm", body: "" }); await remove("loose", "le_hat"); });
  await page.waitForTimeout(200);
  zip2 = Buffer.from(await page.evaluate(async () => { const p = hoBuild(); return Array.from(new Uint8Array(await hoZip(p.files, p.name).arrayBuffer())); }));
  // the original refuses a bare page
  await pick(page, "open", "story-room-index.html", Buffer.from(NEW), "text/html");
  check(!(await page.evaluate(() => !!S.imApp)) && /Only a twin updates its page/.test(await page.textContent("#toast, .toast").catch(() => "") || await page.evaluate(() => document.body.innerText)), "the original won't update its page from a file");
  await ctx.close();
}

// 2. an empty room on an older page: load the pack, get offered the newer page, update it
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open({ seed: empty, src: OLD, scheme });
  await pick(page, "load", "pack.zip", zip, "application/zip");
  let t = await twinText(page);
  check(/Load ho-/.test(t) && /It also carries a newer page/.test(t), `${scheme}: load card mentions the newer page`);
  await page.click('[data-im="load-go"]'); await page.waitForTimeout(800);
  t = await twinText(page);
  check(/This room is a twin/.test(t) && /Update this twin’s page\?/.test(t), `${scheme}: after loading, offered the page update`);
  check(/out of date/.test(t) && /isn’t the one the original ran/.test(await page.evaluate(() => document.querySelector(".twinbar")?.innerText || "")), `${scheme}: banner and card say the page is out of date`);
  const card = await page.$('[data-im="app-go"]'); await card.scrollIntoViewIfNeeded();
  await page.screenshot({ path: `${OUT}/twin-update-${scheme}.png` });
  const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `${scheme}: no sideways scroll (${w})`);
  const before = JSON.stringify(await page.evaluate(() => window.__data.entries));
  await page.click('[data-im="app-go"]'); await page.waitForTimeout(100);
  check((await page.evaluate(() => window.__published.length)) === 0 && /Tap again/.test(await page.textContent('[data-im="app-go"]')), `${scheme}: first tap only arms`);
  await page.click('[data-im="app-go"]'); await page.waitForTimeout(300);
  const nb = await page.evaluate((s) => appBuildOf(s), NEW);
  check((await page.evaluate(() => window.__publishedBuild)) === nb, `${scheme}: second tap publishes the pack's page`);
  const ek = Object.keys(await page.evaluate(() => window.__data.entries)).sort().join();
  check(before.length > 2 && JSON.stringify(await page.evaluate(() => window.__data.entries)) === before, `${scheme}: the story is untouched by the page update (${ek})`);
  // the return file names the page the twin ran
  await page.evaluate(async () => { await put("entries", "mistle", { ...S.entries.mistle, body: "Changed in the twin." }); });
  await page.waitForTimeout(150);
  await page.evaluate(() => twinSend()); await page.waitForTimeout(150);
  const ret = JSON.parse(await page.evaluate(() => window.__downloads.at(-1).data));
  check(ret.app_build === (await page.evaluate(() => S.appBuild)) && ret.changes.length === 1, `${scheme}: return file carries the twin's build`);
  if (scheme === "light") fs.writeFileSync(`${OUT}/return.json`, JSON.stringify(ret));
  // a newer handover: the preview counts what changes, and warns about unsent work
  await page.evaluate(() => { S.twinChanges = 1; });
  await page.click("details.imdet:last-of-type summary");
  await pick(page, "load", "pack2.zip", zip2, "application/zip");
  t = await twinText(page);
  check(/Against what’s here now: 1 new, 1 changed, 1 gone\./.test(t) && /(hasn’t|haven’t) gone back yet, and loading drops (it|them)/.test(t), `${scheme}: load preview: ${(t.match(/Against[^\n]*/) || [""])[0]}`);
  const lc = await page.$('[data-im="load-go"]'); await lc.scrollIntoViewIfNeeded();
  await page.screenshot({ path: `${OUT}/twin-preview-${scheme}.png` });
  await ctx.close();
}

// 3. a twin without the artifact capability says what to do; a bare page and a same-build page
{
  const { ctx, page } = await open({ seed: empty, src: OLD, artifact: false });
  await pick(page, "load", "pack.zip", zip, "application/zip");
  await page.click('[data-im="load-go"]'); await page.waitForTimeout(800);
  await page.click('[data-im="app-go"]'); await page.click('[data-im="app-go"]'); await page.waitForTimeout(400);
  check(/needs the “artifact” capability/.test(await twinText(page)), "no artifact capability: says how to fix it");
  await page.click('[data-im="app-cancel"]'); await page.waitForTimeout(100);
  await page.click("details.imdet summary");
  await pick(page, "app-open", "story-room-index.html", Buffer.from(OLD), "text/html");
  check(/already runs/.test(await twinText(page)), "same build: nothing to update");
  await page.click('[data-im="app-cancel"]');
  await pick(page, "app-open", "page.html", Buffer.from("<!DOCTYPE html><html><body>hello</body></html>"), "text/html");
  check(!(await page.evaluate(() => !!S.imApp)), "a page that isn't the Story Room's is refused");
  await ctx.close();
}

// 4. the original reads the twin's return file and notes the older page
{
  const { ctx, page } = await open({ seed: story, hash: "more" });
  const ret = JSON.parse(fs.readFileSync(`${OUT}/return.json`, "utf8")); ret.app_build = "0badc0de";
  await pick(page, "open", "story-return.json", Buffer.from(JSON.stringify(ret)), "application/json");
  check(/older page than this one/.test(await twinText(page)), "import notes the twin ran an older page");
  await ctx.close();
}

// 5. the Drive drop: original sends, twin fetches and updates, twin sends back, original fetches the return
let driveFiles = [];
for (const fileArgs of [true, false]) {
  const { ctx, page } = await open({ seed: story, drive: { files: [], fileArgs } });
  await page.click('[data-ho="open"]'); await page.waitForTimeout(600);
  await page.click('[data-ho="drive"]'); await page.waitForTimeout(800);
  let d = await page.evaluate(() => window.__drive.map((f) => f.title));
  const b = await page.evaluate(() => S.appBuild || appBuildOf(S.hoSrc));
  check(d.length === 2 && /^Pip Story Room handover ho-.*\.json$/.test(d[0]) && d[1] === `Pip Story Room page ${b}.html`, `fileArgs ${fileArgs}: Send to Drive puts the story and the page there: ${d.join(" | ")}`);
  check(/Sent ho-.* and this page’s build/.test(await page.textContent("#drv-status")), `fileArgs ${fileArgs}: sheet says what was sent`);
  if (fileArgs) { const sh = await page.$(".hosheet"); await page.screenshot({ path: `${OUT}/drive-send-light.png` }); }
  await page.click('[data-ho="drive"]'); await page.waitForTimeout(800);
  d = await page.evaluate(() => window.__drive.map((f) => f.title));
  check(d.length === 3 && d.filter((t) => t.includes(" page ")).length === 1 && /already there/.test(await page.textContent("#drv-status")), `fileArgs ${fileArgs}: a second send doesn't upload the page again`);
  driveFiles = await page.evaluate(() => window.__drive);
  await ctx.close();
}
for (const scheme of ["light", "dark"]) {
  const store = { files: JSON.parse(JSON.stringify(driveFiles)), fileArgs: true };
  const { ctx, page } = await open({ seed: empty, src: OLD, scheme, drive: store });
  await page.click('[data-im="drive-fetch"]'); await page.waitForTimeout(800);
  let t = await twinText(page);
  check(/Load ho-/.test(t) && /It also carries a newer page/.test(t), `${scheme}: Fetch from Drive offers the handover and its newer page`);
  await page.click('[data-im="load-go"]'); await page.waitForTimeout(800);
  check(/Update this twin’s page\?/.test(await twinText(page)), `${scheme}: then offers the page update`);
  await page.click('[data-im="app-go"]'); await page.click('[data-im="app-go"]'); await page.waitForTimeout(300);
  check((await page.evaluate(() => window.__publishedBuild)) === (await page.evaluate((s) => appBuildOf(s), NEW)), `${scheme}: the page from Drive is published`);
  // fetching again: same handover already loaded, page still older (the mock doesn't reload) -> straight to the page offer
  await page.evaluate(() => { S.imApp = null; }); await page.click('[data-im="drive-fetch"]'); await page.waitForTimeout(600);
  check(/Update this twin’s page\?/.test(await twinText(page)) && !/Load ho-/.test(await twinText(page)), `${scheme}: same handover again goes straight to the page`);
  await page.evaluate(() => { S.imApp = null; render(); });
  await page.evaluate(async () => { await put("entries", "mistle", { ...S.entries.mistle, body: "Changed in the twin, via Drive." }); });
  await page.waitForTimeout(150); await page.evaluate(() => { S.twinChanges = null; render(); twinCount(); }); await page.waitForTimeout(200);
  await page.click('[data-im="send-drive"]'); await page.waitForTimeout(600);
  const ret = await page.evaluate(() => window.__drive.find((f) => f.title.startsWith("Pip Story Room return ")));
  check(ret && JSON.parse(ret.text).format === "story_room_return_v1" && /Sent to Drive/.test(await page.textContent("#drv-status")), `${scheme}: twin sends its changes back to Drive`);
  const tc = await page.$(".twincard"); await tc.scrollIntoViewIfNeeded();
  await page.screenshot({ path: `${OUT}/drive-twin-${scheme}.png` });
  const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `${scheme}: twin card fits 390px (${w})`);
  if (scheme === "light") driveFiles = await page.evaluate(() => window.__drive);
  await ctx.close();
}
{
  const { ctx, page } = await open({ seed: story, drive: { files: driveFiles } });
  await page.click('[data-im="drive-return"]'); await page.waitForTimeout(700);
  const t = await twinText(page);
  check(/Bring changes back/.test(t) && /From your twin/.test(t) && /Changed in the twin, via Drive/.test(t), "original fetches the return from Drive into the import cards");
  await ctx.close();
}
{
  // auto-prune: 12 old handovers, 5 old pages and 11 old returns already on Drive
  const old = (title, i) => ({ id: "old" + title.length + "_" + i, title, text: "{}", modified: new Date(Date.UTC(2026, 10, 1 + i)).toISOString() });
  const files = [];
  for (let i = 0; i < 12; i++) files.push(old(`Pip Story Room handover ho-old-${i}.json`, i));
  for (let i = 0; i < 5; i++) files.push(old(`Pip Story Room page old${i}.html`, i));
  for (let i = 0; i < 11; i++) files.push(old(`Pip Story Room return ho-old-${i} 2026110${i}.json`, i));
  const { ctx, page } = await open({ seed: story, drive: { files, fileArgs: true } });
  await page.click('[data-ho="open"]'); await page.waitForTimeout(600);
  await page.click('[data-ho="drive"]'); await page.waitForTimeout(1200);
  const live = await page.evaluate(() => window.__drive.filter((f) => !f.trashed).map((f) => f.title));
  const b = await page.evaluate(() => appBuildOf(S.hoSrc));
  const ho = live.filter((t) => t.includes(" handover ")), pg = live.filter((t) => t.includes(" page "));
  check(ho.length === 10 && !ho.includes("Pip Story Room handover ho-old-0.json") && !ho.includes("Pip Story Room handover ho-old-1.json") && !ho.includes("Pip Story Room handover ho-old-2.json") && ho.some((t) => /ho-2026/.test(t)), `prune keeps the newest 10 handovers (${ho.length})`);
  check(pg.length === 3 && pg.includes(`Pip Story Room page ${b}.html`), `prune keeps 3 pages including this build (${pg.join(", ")})`);
  check(live.filter((t) => t.includes(" return ")).length === 11, "the original never bins return files");
  check(/Binned 6 older copies/.test(await page.textContent("#drv-status")), "says what it binned: " + (await page.textContent("#drv-status")));
  const intro = await page.evaluate(() => typeof shotText === "function" ? shotText("pip_2") : "");
  check(!/vital/.test(intro), "shot list intro no longer says vital");
  await ctx.close();
}
for (const [label, drive, re] of [["no Drive connector", { files: [], error: "server_not_connected" }, /isn’t connected on this account/], ["no mcp at all", null, /can’t be reached from this view/], ["empty Drive", { files: [] }, /no handover on Drive yet/]]) {
  const { ctx, page } = await open({ seed: empty, drive });
  await page.click('[data-im="drive-fetch"]'); await page.waitForTimeout(500);
  check(re.test(await page.textContent("#drv-status")), `${label}: says what to do (${await page.textContent("#drv-status")})`);
  await ctx.close();
}

// 6. guests see none of it
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open({ owner: false, seed: story, scheme });
  await page.waitForTimeout(300);
  const t = await page.evaluate(() => document.body.innerText);
  check(!/Twin|page build|Update the page|handover|Drive/i.test(t), `${scheme}: guest sees no twin or page tools`);
  check(!(await page.evaluate(() => window.__subs)).includes("twin"), `${scheme}: guest never reads the twin collection`);
  await page.screenshot({ path: `${OUT}/guest-${scheme}.png` });
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\nERRORS:\n" + errors.join("\n") : "\nALL CLEAN");
