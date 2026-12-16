// Picks a painting camera for every scene of a region spec, by look (docs/recipes/region-specs.md, "Cameras").
// Usage: node tools/map_board/pick_cameras.js tools/map_board/specs/<region>.json [sheet_dir]
// Imports the spec into a blank copy of board.html (Playwright), reads each scene's exit directions, writes
// "camera": {h, d, a} into every scene of the spec file, and with sheet_dir saves one sketch per scene.
// A scene's optional "look" picks the rule: square, grand, overlook, lane, close, room. Without it the look comes
// from the scene: a centre is a square, a close shot is close, an interior is a room, a wide clearing is an
// overlook, anything else is a lane.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), os = require('os');

const LOOKS = {
  square: { h: 'high', d: 'wide', turn: 20 },   // busy squares: high and steep, from just off the arrival road
  grand: { h: 'low', d: 'wide', turn: 15 },     // big things: low, looking up
  overlook: { h: 'high', d: 'wide', turn: 0 },  // views: high, straight down the way in, over the scene and out
  lane: { h: 'high', d: 'wide', turn: 8 },      // lanes: high, long lens, nearly straight down the way in, so the path leads in over the roofs
  close: { h: 'mid', d: 'close', turn: 0 },     // close shots: straight down the way in onto the hero, so no house sits in front
  room: { h: 'mid', d: 'mid', turn: 0 },        // interiors: square-on, like a stage set
};

(async () => {
  const [specPath, sheetDir] = process.argv.slice(2);
  const spec = JSON.parse(fs.readFileSync(specPath, 'utf8'));
  const html = fs.readFileSync(path.join(__dirname, 'board.html'), 'utf8');
  const mark = 'function growFinish(r,label){';
  const dbg = 'window.__dbg={get S(){return S},growApply,boSpec,boDraw,SEED};\n';
  const tmp = path.join(os.tmpdir(), 'board_pick_cameras.html');
  fs.writeFileSync(tmp, html.replace(mark, dbg + mark));
  const b = await chromium.launch(); const p = await b.newPage();
  const errs = []; p.on('pageerror', e => errs.push(String(e)));
  await p.goto('file://' + tmp); await p.waitForTimeout(600);
  const res = await p.evaluate(({ spec, LOOKS, draw }) => {
    const D = window.__dbg, S = D.S; S.items = {}; S.links = {}; S.seedv = D.SEED.seedv;
    D.growApply(null, spec);
    const items = Object.values(S.items), byId = Object.fromEntries(items.map(i => [i.id, i]));
    const links = Object.values(S.links);
    const nb = id => links.filter(l => l.a === id || l.b === id).map(l => byId[l.a === id ? l.b : l.a]);
    const out = {};
    spec.regions.forEach(r => r.districts.forEach(d => {
      const dist = items.find(i => i.type === 'district' && i.name === d.name);
      const centre = items.find(i => i.parent === dist.id && i.central);
      const list = [['c', d.centre, null]].concat((d.tails || []).flatMap(t => (t.scenes || []).map((s, j) => [s.key, s, j ? t.scenes[j - 1].key : 'c'])));
      list.forEach(([key, s, prevKey]) => {
        if (!s) return;
        const it = items.find(i => i.parent === dist.id && i.name === s.name && (key === 'c') === !!i.central);
        if (!it) return;
        const prevName = prevKey === 'c' ? centre && centre.name : (d.tails.flatMap(t => t.scenes).find(x => x.key === prevKey) || {}).name;
        const sp = D.boSpec(it), exits = sp.exits || [];
        // the way in: for a tail scene the exit back towards the centre; for a centre a gate from another
        // district, else the overworld road, else the first exit
        let entry = null;
        if (key !== 'c') entry = exits.find(e => e.to && byId[e.to] && byId[e.to].name === prevName && byId[e.to].parent === dist.id);
        else entry = exits.find(e => e.to && byId[e.to] && byId[e.to].parent !== dist.id && byId[e.to].type === 'scene') || exits.find(e => !e.to);
        entry = entry || exits[0] || { angle: 180 };
        const look = s.look && LOOKS[s.look] ? s.look : key === 'c' ? 'square' : s.shot === 'close' ? 'close' : s.env === 'int' ? 'room' : (s.shot === 'wide' && s.kind === 'clearing') ? 'overlook' : 'lane';
        const L = LOOKS[look];
        let h = 0; for (const ch of s.name) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
        const side = h % 2 ? 1 : -1;
        const a = look === 'room' ? 0 : Math.round((((180 - entry.angle) + side * L.turn) % 360 + 360) % 360);
        const cam = { h: L.h, d: look === 'grand' && s.kind === 'clearing' ? 'mid' : L.d, a };
        it.bo = it.bo || {}; it.bo.cam = cam;
        let png = null;
        if (draw) { const cv = document.createElement('canvas'); cv.width = 448; cv.height = 256; D.boDraw(cv, D.boSpec(it), 'color', false); png = cv.toDataURL(); }
        out[d.name + '|' + key] = { cam, look, png, name: s.name };
      });
    }));
    return out;
  }, { spec, LOOKS, draw: !!sheetDir });
  await b.close();
  if (errs.length) { console.error(errs.join('\n')); process.exit(1); }
  let n = 0; const counts = {};
  spec.regions.forEach(r => r.districts.forEach(d => {
    const all = [['c', d.centre]].concat((d.tails || []).flatMap(t => (t.scenes || []).map(s => [s.key, s])));
    all.forEach(([k, s]) => { const o = res[d.name + '|' + k]; if (!o || !s) return; s.camera = o.cam; n++; counts[o.look] = (counts[o.look] || 0) + 1; });
  }));
  fs.writeFileSync(specPath, JSON.stringify(spec, null, 1) + '\n');
  if (sheetDir) {
    fs.mkdirSync(sheetDir, { recursive: true });
    Object.entries(res).forEach(([k, o], i) => fs.writeFileSync(path.join(sheetDir, String(i).padStart(3, '0') + '_' + o.look + '_' + o.name.replace(/[^A-Za-z]+/g, '_') + '.png'), Buffer.from(o.png.split(',')[1], 'base64')));
  }
  console.log(`Cameras set on ${n} scenes:`, JSON.stringify(counts));
})();
