// Playwright check (11 Dec 2026): a large return file (the merged world-filler, ~500 changes, ~1 MB) imports in one go
// into the original while the database throttles writes, and its change-list entry is split into parts that each fit a document.
// PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers node tools/story_room/tests/import-big.test.mjs "$PWD/tools/story_room/index.html" <return.json> /tmp/shots
// Needs the playwright package resolvable from this folder (e.g. a node_modules symlink to the global one).
import { chromium } from "playwright";
import fs from "fs";
const PAGE = process.argv[2], RET = process.argv[3], OUT = process.argv[4] || "/home/user/work/shots";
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
      set: async (d) => { if (!owner) { const e = new Error("no"); e.code = "invalid_argument"; throw e; } window.__gate(); if (JSON.stringify(d).length > 1000000) { window.__tooBig = (window.__tooBig || 0) + 1; const e = new Error("document too large"); e.code = "invalid_argument"; throw e; } (data[c] = data[c] || {})[id] = JSON.parse(JSON.stringify(d)); fire(c); },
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

const ret = fs.readFileSync(RET);
const R = JSON.parse(ret);
const creates = R.changes.filter((c) => c.op === "create");
for (const scheme of ["light", "dark"]) {
  const { ctx, page } = await open({ seed: story, scheme, hash: "more" });
  await page.evaluate(() => { window.__throttle = 7; });
  const [fc] = await Promise.all([page.waitForEvent("filechooser"), page.click('[data-im="open"]')]);
  await fc.setFiles({ name: "story-return-world-filler-all.json", mimeType: "application/json", buffer: ret });
  await page.waitForTimeout(1500);
  check((await page.evaluate(() => S.route)) === "import", `${scheme}: the merged file opens as import cards`);
  const n = await page.evaluate(() => S.im.cards.filter((c) => c.state === "accept" && !c.lock && !c.already).length);
  check(n >= creates.length, `${scheme}: ${n} cards start accepted (${creates.length} new records)`);
  await page.screenshot({ path: `${OUT}/import-big-${scheme}.png` });
  await page.click('[data-im="apply"]'); await page.waitForTimeout(200); await page.click('[data-im="apply"]');
  await page.waitForFunction(() => S.im && S.im.done, null, { timeout: 240000 });
  const r = await page.evaluate(() => { const d = window.__data; const ch = Object.values(d.claude_changes || {});
    return { scenes: Object.keys(d.scenes).length, entries: Object.keys(d.entries).length, flags: Object.keys(d.flags || {}).length, parts: ch.map((c) => c.label), maxPart: Math.max(...ch.map((c) => JSON.stringify(c).length)), throttled: window.__throttled, tooBig: window.__tooBig || 0, done: S.im.done.n }; });
  const want = { scenes: 1 + creates.filter((c) => c.type === "scenes").length, entries: 2 + creates.filter((c) => c.type === "entries").length, flags: creates.filter((c) => c.type === "flags").length };
  check(r.scenes === want.scenes && r.entries === want.entries && r.flags === want.flags, `${scheme}: every new record saved (${r.scenes} scenes, ${r.entries} entries, ${r.flags} flags) despite ${r.throttled} throttled writes`);
  check(r.parts.length > 1 && r.parts.every((l) => /part \d+ of \d+/.test(l)) && r.maxPart < 1000000 && !r.tooBig, `${scheme}: the change list holds it in ${r.parts.length} parts, largest ${Math.round(r.maxPart / 1024)} KB`);
  await ctx.close();
}
await browser.close();
console.log(errors.length ? "\n" + errors.join("\n") : "\nall good");
process.exit(errors.length ? 1 : 0);
