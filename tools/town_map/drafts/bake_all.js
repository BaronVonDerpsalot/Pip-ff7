// NODE_PATH=$(npm root -g) node tools/town_map/drafts/bake_all.js <dir>
// Bakes every draft in <dir> the way ../bake.js bakes one map, into <dir>/baked/, so ../lap.py can read them. Also measures the walk from
// each draft's first way in to everything else, at each tide.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const dir = process.argv[2], b = await chromium.launch(), p = await b.newPage();
  await p.addScriptTag({ path: path.join(__dirname, '..', 'geo.js') });
  fs.mkdirSync(path.join(dir, 'baked'), { recursive: true });
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.json'))) {
    const out = await p.evaluate(m => {
      const r = v => Math.round(v * 10) / 10, L = o => Geo.line(o).map(q => q.map(r));
      const from = m.pins.find(q => q.kind === 'exit' && q.id === 'xDivide' && m.id !== 'sluice') || m.pins.find(q => q.id === 'xQuay' || q.id === 'xStrand' || q.id === 'xReach');
      const walks = {};
      for (const t of ['low', 'mid', 'high']) {
        const w = Geo.walks(Geo.ground(m, t, false), [from.x, from.y]);
        walks[t] = Object.fromEntries(m.pins.filter(q => q !== from).map(q => { // a building is reached at its nearest side
          const n = q.kind === 'building' ? Math.max(q.w, q.d) / 2 + 8 : 0;
          const at = [[q.x, q.y], ...(n ? [...Array(16)].map((_, i) => [q.x + n * Math.cos(i * Math.PI / 8), q.y + n * Math.sin(i * Math.PI / 8)]) : [])];
          const s = at.map(a => w.to(a)).filter(Boolean).map(k => k.s); return [q.name, s.length ? Math.round(Math.min(...s)) : null]; }));
      }
      // the small stuff: thinly over open ground, clear of everything (what it is differs by district)
      const free = (x, y, pad) => {
        for (const s of m.shapes) if (s.layer !== 'high' && !(s.layer === 'land' || (s.layer === 'mud' && m.id === 'sunken')) && Geo.inside([x, y], Geo.line(s))) return false;
        for (const w of m.ways) for (const q of Geo.line(w)) if (Geo.dist(q, [x, y]) < w.w / 2 + pad) return false;
        for (const q of m.pins) if (q.kind === 'building' && Geo.dist([q.x, q.y], [x, y]) < Math.hypot(q.w, q.d) / 2) return false;
        return true;
      };
      let seed = 7; const R = () => (seed = seed * 16807 % 2147483647) / 2147483647;
      const scatter = [], built = Geo.houses(m).filter(c => { const x = (c[0][0] + c[2][0]) / 2, y = (c[0][1] + c[2][1]) / 2;
        return !m.shapes.some(s => (s.layer === 'gravel' || s.layer === 'thicket') && Geo.inside([x, y], Geo.line(s))) && !m.pins.some(q => q.kind === 'boulder' && Geo.dist([q.x, q.y], [x, y]) < q.r + 6); });
      for (let i = 0; i < 900 && scatter.length < 110; i++) { const x = R() * m.size[0], y = R() * m.size[1];
        if (free(x, y, 2) && !built.some(c => Geo.dist([(c[0][0] + c[2][0]) / 2, (c[0][1] + c[2][1]) / 2], [x, y]) < 7) && !scatter.some(q => Geo.dist(q, [x, y]) < 7)) scatter.push([r(x), r(y), i % 3]); }
      const clash = m.ways.flatMap(w => Geo.line(w).filter((q, i) => i % 4 === 0).flatMap(q => [
        ...m.shapes.filter(s => (s.rock || s.layer === 'thicket') && !w.up && (Geo.inside(q, Geo.line(s)) || Geo.line(s).some(e => Geo.dist(e, q) < w.w / 2 + .5))).map(s => s.name + ' on ' + w.name),
        ...m.pins.filter(b => b.kind === 'boulder' && !w.up && Geo.dist(q, [b.x, b.y]) < b.r + w.w / 2 + .5).map(b => 'boulder ' + b.x + ',' + b.y + ' on ' + w.name)]));
      return { ...m, start: from.name, walks, notes: Geo.warnings(m, []),
        shapes: m.shapes.map(s => ({ id: s.id, layer: s.layer, name: s.name, h: s.h, line: L(s) })),
        ways: m.ways.map(w => ({ id: w.id, name: w.name, kind: w.kind, w: w.w, open: w.tide, up: w.up || 0, line: L(w) })),
        scatter, clash: [...new Set(clash)],
        houses: built.map(c => { const [a, b2, , d] = c; return [r((c[0][0] + c[2][0]) / 2), r((c[0][1] + c[2][1]) / 2), r(Geo.dist(a, b2)), r(Geo.dist(a, d)), Math.round(Math.atan2(b2[1] - a[1], b2[0] - a[0]) * 100) / 100]; }) };
    }, JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8')));
    fs.writeFileSync(path.join(dir, 'baked', f), JSON.stringify(out));
    if (out.clash.length) console.log(f, out.clash.join('; '));
  }
  await b.close();
})();
