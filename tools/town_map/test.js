// NODE_PATH=$(npm root -g) node tools/town_map/test.js [shots dir]   (Playwright; serves the folder itself, with a stand-in database)
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const out = process.argv[2]; let bad = 0;
const ok = (c, t) => { console.log((c ? 'PASS ' : 'FAIL ') + t); if (!c) bad++; };
const DB = `window.__store=window.__store||JSON.parse(sessionStorage.s||'{}');window.__sub=[];const sn=p=>({id:p.split('/').pop(),exists:p in __store,data:()=>JSON.parse(JSON.stringify(__store[p]||null)),metadata:{fromCache:false}});
window.__put=(p,v)=>{__store[p]=v;sessionStorage.s=JSON.stringify(__store);__sub.filter(q=>q[0]===p).forEach(q=>q[1](sn(p)))};
window.claude={use:async()=>({doc:p=>({get:async()=>sn(p),set:async v=>{if(window.__fail)throw Error('no');__put(p,v)},onSnapshot:f=>{__sub.push([p,f]);setTimeout(()=>f(sn(p)),30)}}),collection:c=>({get:async()=>({docs:Object.keys(__store).filter(k=>k.startsWith(c+'/')).map(sn)})})})};`;
(async () => {
  const srv = http.createServer((q, r) => { const f = path.join(__dirname, q.url === '/' ? 'index.html' : q.url.split('?')[0]); fs.readFile(f, (e, d) => { r.statusCode = e ? 404 : 200; r.setHeader('content-type', { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript' }[path.extname(f)] || 'application/json'); r.end(d); }); }).listen(0);
  const url = 'http://localhost:' + srv.address().port + '/', b = await chromium.launch();
  const open = async o => { const c = await b.newContext(o); await c.route(/googleapis|gstatic/, r => r.abort()); await c.addInitScript(DB); const p = await c.newPage(); p.on('pageerror', e => ok(false, 'no page errors: ' + e.message)); await p.goto(url); await p.waitForFunction(() => window.townMap && townMap.times.length && document.getElementById('save').textContent === 'First draft'); return p; };
  const p = await open({ viewport: { width: 1280, height: 800 } });
  const scr = (x, y) => p.evaluate(([x, y]) => { const r = document.getElementById('map').getBoundingClientRect(), v = townMap.view; return [r.left + (x - v.x) * r.width / v.w, r.top + (y - v.y) * r.height / v.h]; }, [x, y]);
  const pull = async (a, c) => { const s = await scr(...a), e = await scr(...c); await p.mouse.move(...s); await p.mouse.down(); await p.mouse.move((s[0] + e[0]) / 2, (s[1] + e[1]) / 2); await p.mouse.move(...e); await p.mouse.up(); await p.waitForTimeout(220); };
  const tap = async (x, y) => { await p.mouse.click(...await scr(x, y)); await p.waitForTimeout(60); };
  const T = () => p.evaluate(() => Object.fromEntries(townMap.times.map(t => [t[0], t[1] && Math.round(t[1].s)])));
  let t = await T(); console.log('middle tide', JSON.stringify(t)); ok(Object.values(t).every(v => v), 'every road out is reachable at middle tide');
  // the drafts script measured 527, 391 and 286 m to the Strand along the middle of the streets
  ok(Math.abs(t.Strand - 57) < 10, 'middle tide to the Strand is near the draft\'s 57 s, a bit less for cutting corners: ' + t.Strand);
  await p.click('[data-t=high]'); await p.waitForTimeout(50); const hi = (await T()).Strand; ok(Math.abs(hi - 76) < 9, 'high tide is near 76 s: ' + hi);
  await p.click('#freed'); await p.waitForTimeout(50); const fr = (await T()).Strand; ok(Math.abs(fr - 41) < 7, 'gate freed is near 41 s: ' + fr); await p.click('#freed'); await p.click('[data-t=mid]');
  const n = await p.evaluate(() => townMap.houses.length); ok(n > 60, 'houses placed: ' + n);
  const clash = await p.evaluate(() => { const m = townMap.map, H = townMap.houses, S = m.shapes.filter(s => s.layer === 'space' || s.layer === 'water').map(Geo.line); return H.filter(h => S.some(l => h.some(c => Geo.inside(c, l)))).length; }); ok(clash === 0, 'no house stands in water or a square: ' + clash);
  const ms = await p.evaluate(() => { const a = performance.now(); for (let i = 0; i < 10; i++) Geo.houses(townMap.map); return (performance.now() - a) / 10; }); console.log('houses take', ms.toFixed(0), 'ms');
  if (out) await p.screenshot({ path: out + '/pc.png' });
  // drag a bend of West Front; the bridge that ends on it follows
  const way = id => p.evaluate(i => JSON.parse(JSON.stringify(townMap.map.ways.find(w => w.id === i).pts)), id);
  await tap(33, 100); ok(await p.evaluate(() => townMap.sel) === 'w1', 'tapping West Front picks it'); const b0 = (await way('w3'))[0], first = await p.evaluate(() => JSON.stringify(townMap.map));
  await pull([33, 112], [40, 112]); const w1 = (await way('w1'))[3], b1 = (await way('w3'))[0];
  ok(Math.abs(w1[0] - 40) < .6, 'the bend moved to ' + w1); ok(Math.abs(b1[0] - b0[0] - 7) < .8, 'the bridge came with it: ' + b0 + ' to ' + b1);
  if (out) await p.screenshot({ path: out + '/pick.png' });
  await p.click('#undo'); ok(await p.evaluate(() => JSON.stringify(townMap.map)) === first, 'undo puts it all back'); await p.click('#redo');
  await p.fill('#f-name', 'Net Row'); await p.keyboard.press('Tab'); await p.waitForTimeout(50);
  // add a dot, then remove it
  const l0 = (await way('w1')).length; const c = await p.evaluate(() => Geo.line(townMap.map.ways.find(w => w.id === 'w1'))[20]); await pull(c, [c[0] + 3, c[1]]); ok((await way('w1')).length === l0 + 1, 'dragging a small dot adds a bend'); await p.click('[data-do=cut]'); ok((await way('w1')).length === l0, 'Remove dot takes it out');
  await p.click('[data-do=done]'); await tap(60, 194); ok(await p.evaluate(() => townMap.sel) === 's0', 'tapping the Landing picks it'); await pull([60, 194], [66, 194]); ok(Math.abs((await way('w0')).pop()[0] - 52) < .6, 'moving the Landing takes the causeway along'); await p.click('[data-do=done]');
  await p.click('[data-do=add]'); await p.click('[data-k=street]'); ok(await p.evaluate(() => townMap.map.ways.some(w => w.name === 'New street')), 'Add makes a street');
  // a raised path is a way over, not a crossing: it joins only at its ends
  const over = await p.evaluate(() => { const m = { size: [60, 60], shapes: [], pins: [], ways: [{ kind: 'street', w: 4, pts: [[5, 30], [55, 30]] }, { kind: 'street', w: 4, pts: [[30, 5], [30, 55]], up: 3 }] };
    const go = (a, b) => { const r = Geo.walks(Geo.ground(m, 'mid', false), a).to(b); return r && Math.round(r.m); }; const cross = go([10, 30], [30, 8]);
    m.ways.push({ kind: 'street', w: 4, pts: [[5, 30], [5, 5], [30, 5]] }, { kind: 'street', w: 4, pts: [[30, 55], [50, 55]] }); return [cross, go([10, 30], [48, 55])]; });
  ok(over[0] === null && over[1] > 110 && over[1] < 135, 'a raised path is joined at its ends only: ' + over);
  await p.evaluate(() => { const e = document.getElementById('f-up'); e.value = 3; e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true })); }); ok(await p.evaluate(() => townMap.map.ways.find(w => w.name === 'New street').up) === 3, 'a street can be raised'); if (out) await p.screenshot({ path: out + '/raised.png' });
  await p.waitForTimeout(1100); ok(await p.textContent('#save') === 'Saved', 'it saves by itself');
  const saved = await p.evaluate(() => JSON.stringify(townMap.map)); await p.reload(); await p.waitForFunction(() => document.getElementById('save').textContent === 'Saved'); ok(await p.evaluate(() => JSON.stringify(townMap.map)) === saved, 'a reload brings it back');
  // a failed save is kept on the device and goes up later
  await p.evaluate(() => window.__fail = true); await tap(33, 86); await p.click('[data-do=del]'); await p.waitForTimeout(1100); ok(/Not saved/.test(await p.textContent('#save')), 'a failed save says so'); const mineJ = await p.evaluate(() => JSON.stringify(townMap.map));
  await p.reload(); await p.waitForFunction(() => window.townMap && townMap.times.length); await p.waitForTimeout(1400); ok(await p.evaluate(() => JSON.stringify(townMap.map)) === mineJ, 'and comes back after a reload');
  await p.click('[data-do=versions]'); await p.fill('#v-name', 'Bold <b>one</b>'); await p.click('[data-do=keep]'); await p.waitForSelector('[data-do=open]'); await p.click('[data-do=orig]'); ok(await p.evaluate(() => townMap.map.ways[3].name) !== 'Net Row' && await p.evaluate(() => !townMap.map.ways.some(w => w.name === 'New street')), 'the first draft comes back');
  await p.evaluate(() => { document.querySelector('[data-do=versions]').click(); }); await p.waitForSelector('[data-do=open]'); await p.click('[data-do=open]'); await p.waitForTimeout(150); ok(await p.evaluate(() => JSON.stringify(townMap.map)) === mineJ, 'a kept version opens');
  await p.waitForTimeout(1000); await p.evaluate(() => { const o = JSON.parse(JSON.stringify(townMap.map)); o.pins[0].name = 'Elsewhere'; __put('maps/divide', { json: JSON.stringify(o), rev: 5 }); }); ok(await p.evaluate(() => townMap.map.pins[0].name) === 'Elsewhere', 'a change from another device arrives');
  // phone
  const q = await open({ viewport: { width: 360, height: 740 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 });
  ok(await q.evaluate(() => document.documentElement.scrollWidth <= 360 && document.documentElement.scrollHeight <= 740), 'the phone page fits its screen');
  const r = await q.evaluate(() => { const r = document.getElementById('map').getBoundingClientRect(); return [r.width, r.height].map(Math.round); }); ok(r[1] > 280, 'phone map size ' + r);
  if (out) await q.screenshot({ path: out + '/phone.png' });
  const qs = (x, y) => q.evaluate(([x, y]) => { const r = document.getElementById('map').getBoundingClientRect(), v = townMap.view; return [r.left + (x - v.x) * r.width / v.w, r.top + (y - v.y) * r.height / v.h]; }, [x, y]);
  await q.click('#walk'); await q.touchscreen.tap(...await qs(60, 194)); await q.touchscreen.tap(...await qs(162, 160)); await q.waitForTimeout(150); const tr = await q.evaluate(() => townMap.trips && townMap.trips.map(t => t.n + ' ' + (t.r ? Math.round(t.r.s) : '-'))); ok(tr && tr.length === 4, 'Walk it by touch: ' + tr);
  if (out) await q.screenshot({ path: out + '/walk.png' });
  await q.click('#walk'); await q.touchscreen.tap(...await qs(100, 100)); if (out) { await q.waitForTimeout(100); await q.screenshot({ path: out + '/water.png' }); } ok(await q.evaluate(() => townMap.sel) === 'harbour', 'tapping the water picks the harbour');
  await b.close(); srv.close(); console.log(bad ? 'FAIL ' + bad : 'PASS all'); process.exit(bad ? 1 : 0);
})();
