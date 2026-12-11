// Playwright check for the Sync button in the tab bar (8 Dec 2026): the original and a twin each get the Drive drop
// one tap from any page, the dot shows when a twin has changes not sent back or an old page, and guests never see it. Run by hand.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/sync-button.test.mjs "$PWD/tools/story_room/index.html" /tmp/shots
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
  // writes can be throttled (every Nth write fails once with resource_exhausted) or stopped (every write fails, not retryable)
  window.__writes = 0; window.__throttled = 0;
  window.__gate = () => { window.__writes++;
    if (window.__stop) { const e = new Error("stopped"); e.code = "permission_denied"; throw e; }
    if (window.__throttle && window.__writes % window.__throttle === 0) { window.__throttled++; const e = new Error("slow down"); e.code = "resource_exhausted"; throw e; } };
  const data = JSON.parse(seedJson); const subs = {}; window.__subs = []; window.__data = data; window.__published = [];
  const snap = (c) => ({ metadata: { fromCache: false }, docs: Object.entries(data[c] || {}).map(([id, d]) => ({ id, data: () => JSON.parse(JSON.stringify(d)) })) });
  const fire = (c) => (subs[c] || []).forEach((cb) => setTimeout(() => cb(snap(c)), 0));
  const db = { collection: (c) => ({
    onSnapshot: (cb) => { window.__subs.push(c); (subs[c] = subs[c] || []).push(cb); setTimeout(() => cb(snap(c)), 5); return () => {}; },
    get: async () => snap(c),
    doc: (id) => ({
      set: async (d) => { if (!owner) { const e = new Error("no"); e.code = "invalid_argument"; throw e; } window.__gate(); (data[c] = data[c] || {})[id] = JSON.parse(JSON.stringify(d)); fire(c); },
      delete: async () => { window.__gate(); if (data[c]) delete data[c][id]; fire(c); },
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

const menuText = (page) => page.evaluate(() => document.querySelector("#tabmenu .tmenu")?.innerText || "");
const dotOn = (page) => page.evaluate(() => !document.querySelector("#c-sync").classList.contains("hidden"));
const tapSync = async (page) => { await page.click(".tabs .syncbtn"); await page.waitForTimeout(400); };
const tapItem = async (page, v) => { await page.click(`#tabmenu [data-act="sync"][data-v="${v}"]`); await page.waitForTimeout(900); };
const fits = (page) => page.evaluate(() => [...document.querySelectorAll(".tabs button")].every((b) => b.scrollWidth <= b.clientWidth + 1 && b.offsetHeight <= 62 && b.getBoundingClientRect().right <= innerWidth));
const status = (page) => page.evaluate(() => document.querySelector("#drv-status")?.innerText || "");

// 1. the original: Sync sends a handover (with the page) from any tab
let drive = [];
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open({ seed: story, scheme, hash: "beats", drive: { files: scheme === "light" ? [] : drive } });
  check((await page.$$(".tabs button")).length === 6 && await page.isVisible(".tabs .syncbtn"), `${scheme}: original shows six tab-bar buttons, Sync last`);
  check(await fits(page), `${scheme}: every tab label fits on one line at 390px`);
  check(!(await dotOn(page)), `${scheme}: no dot on the original`);
  await tapSync(page);
  const m = await menuText(page);
  check(/Send a handover/.test(m) && /Fetch changes back/.test(m) && !/Send changes back/.test(m), `${scheme}: original's menu offers handover and fetch`);
  await page.screenshot({ path: `${OUT}/sync-menu-original-${scheme}.png` });
  if (scheme === "light") {
    await tapItem(page, "handover"); await page.waitForTimeout(600);
    const files = await page.evaluate(() => window.__drive.map((f) => f.title));
    check(files.some((t) => /^Pip Story Room handover ho-/.test(t)) && files.some((t) => /^Pip Story Room page [0-9a-f]{8}\.html$/.test(t)), "Send a handover puts the story and the page on Drive: " + files.join(" | "));
    check(/Sent ho-/.test(await status(page)), "the Hand over sheet shows that it was sent");
    await page.screenshot({ path: `${OUT}/sync-handover-sent.png` });
    drive = await page.evaluate(() => window.__drive);
  } else {
    await page.click("#tabmenu .tmwrap", { position: { x: 5, y: 5 } });
    check(!(await menuText(page)), "dark: tapping outside closes the menu");
  }
  await ctx.close();
}

// 2. a twin: load the handover from Drive, edit, the dot comes on, Sync sends it back and the dot goes off
let ret = null;
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open({ seed: empty, scheme, hash: "inbox", drive: { files: drive } });
  await tapSync(page);
  check(/Fetch a handover from Drive/.test(await menuText(page)), `${scheme}: an empty room's menu offers to fetch a handover`);
  await tapItem(page, "fetch");
  check((await page.evaluate(() => S.route)) === "more" && /Load ho-/.test(await twinText(page)), `${scheme}: fetching goes to Room and shows the load card`);
  await page.click('[data-im="load-go"]'); await page.waitForTimeout(900);
  check(await page.evaluate(() => !!S.twin), `${scheme}: the room is now a twin`);
  await page.evaluate(() => go("bible")); await page.waitForTimeout(2000);
  check(!(await dotOn(page)), `${scheme}: no dot straight after loading`);
  await page.evaluate(async () => { await put("entries", "mistle", { ...S.entries.mistle, body: "Changed in the twin." }); });
  await page.waitForTimeout(2200);
  check(await dotOn(page), `${scheme}: the dot comes on after an edit`);
  check(/changes not sent back/.test(await page.getAttribute(".tabs .syncbtn", "aria-label")), `${scheme}: the button's label says why`);
  await tapSync(page);
  const m = await menuText(page);
  check(/Send changes back\s*1/.test(m) && /Fetch the newest handover/.test(m) && /haven’t all gone back/.test(m), `${scheme}: twin's menu shows 1 change to send: ` + m.replace(/\s+/g, " "));
  await page.screenshot({ path: `${OUT}/sync-menu-twin-${scheme}.png` });
  await tapItem(page, "send"); await page.waitForTimeout(600);
  const titles = await page.evaluate(() => window.__drive.filter((f) => !f.trashed).map((f) => f.title));
  check(titles.some((t) => /^Pip Story Room return ho-/.test(t)), `${scheme}: Send changes back writes a return file to Drive`);
  check(/Sent to Drive/.test(await status(page)) && (await page.evaluate(() => S.route)) === "more", `${scheme}: the result shows in Room → Twin`);
  await page.waitForTimeout(400);
  check(!(await dotOn(page)), `${scheme}: the dot goes off once it's sent`);
  await page.evaluate(async () => { await put("entries", "mistle", { ...S.entries.mistle, body: "Changed again." }); });
  await page.waitForTimeout(2200);
  check(await dotOn(page), `${scheme}: a further edit lights it again`);
  await tapSync(page); await tapItem(page, "fetch");
  check(/is the one already loaded/.test(await status(page)), `${scheme}: fetching the same handover says it's current`);
  const w = await page.evaluate(() => document.documentElement.scrollWidth); check(w <= 390, `${scheme}: no sideways scroll (${w})`);
  if (scheme === "light") ret = await page.evaluate(() => window.__drive);
  await ctx.close();
}

// 3. an old twin page: the dot says the page is out of date, and Fetch offers the newer page
{
  const { ctx, page } = await open({ seed: empty, src: OLD, hash: "inbox", drive: { files: drive } });
  await tapSync(page); await tapItem(page, "fetch"); await page.click('[data-im="load-go"]'); await page.waitForTimeout(900);
  await page.evaluate(() => { S.imApp = null; go("beats"); }); await page.waitForTimeout(400);
  check(await dotOn(page) && /page out of date/.test(await page.getAttribute(".tabs .syncbtn", "aria-label")), "an old twin page lights the dot");
  await tapSync(page);
  const m = await menuText(page);
  check(/Fetch the newer page/.test(m) && /newer page/.test(m), "its menu offers the newer page");
  await tapItem(page, "fetch");
  check(/Update this twin’s page\?/.test(await twinText(page)), "Fetch shows the page update card");
  await ctx.close();
}

// 4. back in the original: Fetch changes back opens the return as import cards
{
  const { ctx, page } = await open({ seed: story, hash: "loose", drive: { files: ret } });
  await tapSync(page); await tapItem(page, "return");
  check((await page.evaluate(() => S.route)) === "import", "the original's Fetch changes back opens the import");
  await ctx.close();
}

// 5b. a load the database throttles still finishes; one that stops is marked, offers to carry on, and sends nothing back
{
  const { ctx, page } = await open({ seed: empty, hash: "inbox", drive: { files: drive } });
  await page.evaluate(() => { window.__throttle = 3; });
  await tapSync(page); await tapItem(page, "fetch");
  await page.click('[data-im="load-go"]');
  await page.waitForFunction(() => S.twin && !S.twin.loading && S.twin.handover, null, { timeout: 60000 });
  const got = await page.evaluate(() => ({ th: window.__throttled, e: Object.keys(window.__data.entries || {}).length, b: Object.keys(window.__data.twin_base || {}).length, meta: window.__data.twin.meta }));
  check(got.th > 3 && got.e === 1 && got.b === 6 && !got.meta.loading && got.meta.handover, `a throttled load retries and finishes (${got.th} throttled writes, ${got.e} entries, ${got.b} base copies)`);
  // now a load that stops partway
  await page.evaluate(() => { window.__throttle = 0; });
  const ho2 = await page.evaluate(() => { const f = window.__drive.find((x) => /handover/.test(x.title)); const d = JSON.parse(f.text); d.handover = "ho-later"; window.__drive.push({ id: "fx", title: "Pip Story Room handover ho-later.json", text: JSON.stringify(d), modified: new Date(Date.now() + 9e6).toISOString() }); return d.handover; });
  await tapSync(page); await tapItem(page, "fetch");
  await page.evaluate(() => { let n = 0; const g = window.__gate; window.__gate = () => { if (++n > 9) window.__stop = true; g(); }; });
  await page.click('[data-im="load-go"]'); await page.waitForTimeout(3500);
  const half = await page.evaluate(() => ({ loading: window.__data.twin.meta.loading, btn: document.querySelector('[data-im="load-go"]')?.innerText || "", st: document.querySelector("#im-status")?.innerText || "" }));
  check(half.loading && half.loading.handover === ho2 && /Try again/.test(half.btn) && /Nothing is lost/.test(half.st), "a stopped load is marked mid-load and offers Try again: " + half.st.slice(0, 90));
  await page.evaluate(() => go("bible")); await page.waitForTimeout(500);
  check(await dotOn(page) && /didn’t finish/.test(await page.getAttribute(".tabs .syncbtn", "aria-label")), "the Sync dot says the last load didn't finish");
  check(/didn’t finish/.test(await page.evaluate(() => document.querySelector(".twinbar")?.innerText || "")), "the twin banner says so too");
  await tapSync(page);
  const m = await menuText(page);
  check(/Fetch the handover again/.test(m) && !/Send changes back/.test(m), "the menu only offers to fetch again: " + m.replace(/\s+/g, " "));
  await page.screenshot({ path: `${OUT}/sync-half-load.png` });
  await page.click("#tabmenu .tmwrap", { position: { x: 5, y: 5 } });
  const before = await page.evaluate(() => window.__drive.filter((f) => /return/.test(f.title)).length);
  await page.evaluate(() => { window.__stop = false; window.__gate = () => {}; return twinSend("drive"); }); await page.waitForTimeout(400);
  check((await page.evaluate(() => window.__drive.filter((f) => /return/.test(f.title)).length)) === before, "sending back is refused while the load is half done");
  await tapSync(page); await tapItem(page, "fetch");
  check(/Load ho-later/.test(await twinText(page)), "fetching again offers the same handover");
  await page.click('[data-im="load-go"]');
  await page.waitForFunction(() => S.twin && !S.twin.loading && S.twin.handover === "ho-later", null, { timeout: 60000 });
  await page.waitForTimeout(2200);
  check(!(await dotOn(page)) && (await page.evaluate(() => Object.keys(window.__data.entries).length)) === 1, "the second try finishes and the dot goes off");
  await ctx.close();
}

// 5c. Fetch never goes backwards: a twin loaded from a newer zip refuses Drive's older handover and its page
{
  const { ctx, page } = await open({ seed: empty, src: OLD, hash: "inbox", drive: { files: drive } });
  await tapSync(page); await tapItem(page, "fetch"); await page.click('[data-im="load-go"]');
  await page.waitForFunction(() => S.twin && S.twin.handover && !S.twin.loading, null, { timeout: 60000 });
  await page.evaluate(() => { S.imApp = null; return S.db.collection("twin").doc("meta").set({ ...S.twin, handover: "ho-from-a-zip", made: "2099-01-01T00:00:00Z" }); });
  await page.waitForTimeout(400);
  const pubs = await page.evaluate(() => window.__published.length);
  await tapSync(page); await tapItem(page, "fetch");
  const st = await status(page);
  check(/older than the one this twin already has/.test(st) && !(await page.evaluate(() => !!S.imPack || !!S.imApp)), "Fetch refuses an older handover and offers no page: " + st.slice(0, 80));
  check((await page.evaluate(() => window.__published.length)) === pubs && (await page.evaluate(() => S.twin.handover)) === "ho-from-a-zip", "nothing was loaded or published");
  await ctx.close();
}

// 5. guests never see it
{
  const { ctx, page } = await open({ owner: false, seed: story, hash: "world" });
  check(!(await page.$(".tabs .syncbtn")), "guests have no Sync button");
  await ctx.close();
}

await browser.close();
console.log(errors.length ? "\n" + errors.join("\n") : "\nall good");
process.exit(errors.length ? 1 : 0);
