// NODE_PATH=$(npm root -g) node tools/town_map/bake.js <map.json> data/town_maps/<id>.json [ours.json]
// ours.json holds ways and shapes of ours to try, and changes to drawn ones by their id ({"id": "w1", "w": 10}). They are never part of the drawn map.
// Turns a drawn map into what the game reads: every curve as points, every house as a box, and the page's own walking times to check against.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  let m = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  if (typeof m.json === 'string') m = JSON.parse(m.json); // a document straight from the page's database
  for (const e of process.argv[4] ? JSON.parse(fs.readFileSync(process.argv[4], 'utf8')) : []) {
    if (e.layer) { m.shapes.push(e); continue; } // a shape of ours, such as a bit more mud
    const drawn = m.ways.find(w => w.id === e.id); // one that is on the map already is only changed, such as a road made wider
    if (drawn) Object.assign(drawn, e); else m.ways.push(e);
  }
  const b = await chromium.launch(), p = await b.newPage();
  await p.addScriptTag({ path: path.join(__dirname, 'geo.js') });
  const out = await p.evaluate(m => {
    const r = v => Math.round(v * 100) / 100, L = o => Geo.line(o).map(q => q.map(r));
    const from = m.pins.find(q => q.id === 'xCauseway') || m.pins.find(q => q.kind === 'exit'), walks = {};
    for (const [n, t, f] of [['low', 'low', false], ['mid', 'mid', false], ['high', 'high', false], ['freed', 'high', true]]) {
      const w = Geo.walks(Geo.ground(m, t, f), [from.x, from.y]);
      walks[n] = Object.fromEntries(m.pins.filter(q => q.kind === 'exit' && q !== from).map(q => { const k = w.to([q.x, q.y]); return [q.id, k && r(k.m)]; }));
    }
    return { format: 1, id: m.id, town: m.town, name: m.name, size: m.size, start: from.id, walks,
      shapes: m.shapes.map(s => ({ id: s.id, layer: s.layer, name: s.name, h: s.h || 0, line: L(s) })),
      ways: m.ways.map(w => ({ id: w.id, name: w.name, kind: w.kind, w: w.w, open: w.tide || '', up: w.up || 0, ...(w.climb && { climb: w.climb }), line: L(w) })),
      pins: m.pins.map(({ note, ...q }) => q),
      houses: Geo.houses(m).map(c => { const [a, b2, , d] = c, w = Geo.dist(a, b2), dp = Geo.dist(a, d); return [r((c[0][0] + c[2][0]) / 2), r((c[0][1] + c[2][1]) / 2), r(w), r(dp), r(Math.atan2(b2[1] - a[1], b2[0] - a[0]))]; }) };
  }, m);
  await b.close();
  const list = k => `"${k}": [\n  ${out[k].map(e => JSON.stringify(e)).join(',\n  ')}\n ]`;
  fs.writeFileSync(process.argv[3], '{\n ' + Object.keys(out).map(k => Array.isArray(out[k]) && k !== 'size' ? list(k) : `"${k}": ${JSON.stringify(out[k])}`).join(',\n ') + '\n}\n');
  console.log(out.name, 'houses', out.houses.length, 'walks', JSON.stringify(out.walks));
})();
