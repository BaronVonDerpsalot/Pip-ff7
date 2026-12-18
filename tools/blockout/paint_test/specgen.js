// Board scenes -> blockout specs: loads tools/map_board/board.html in headless Chromium with a board JSON (boardstore.py join), calls the page's own boSpec()
// (flavour palette, camera, depth range, raised roads and kerbs) and writes wick_specs.json {sceneId: {name, district, cam, depth, props, spec, ...}}.
// usage: NODE_PATH=$(npm root -g) node specgen.js board.json "<region name>" out.json
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const [boardF, region, outF] = process.argv.slice(2);
(async () => {
  const src = fs.readFileSync(path.join(__dirname, '..', '..', 'map_board', 'board.html'), 'utf8');
  const i = src.indexOf('})();\n</script>', src.indexOf('const boSpec='));   // the page's script is one closure: expose what we need
  const html = src.slice(0, i) + 'window.__x={load,S:()=>S,boSpec,regionOf};\n' + src.slice(i);
  const tmp = path.join(__dirname, '.board_x.html'); fs.writeFileSync(tmp, html);
  const br = await chromium.launch(); const pg = await br.newPage();
  await pg.goto('file://' + tmp); await pg.waitForTimeout(1500);
  const out = await pg.evaluate(([b, region]) => {
    const X = window.__x; X.load(b); const S = X.S(); const res = {};
    for (const it of Object.values(S.items)) {
      if (it.type !== 'scene') continue; const r = X.regionOf(it); if (!r || r.name !== region) continue;
      const d = S.items[it.parent]; let spec = null;
      try { spec = X.boSpec(it); } catch (e) {}
      res[it.id] = { id: it.id, name: it.name, district: d && d.name, cam: it.bo && it.bo.cam, depth: it.bo && it.bo.depth, props: it.bo && it.bo.props, central: !!it.central, env: it.env, artPrompt: it.artPrompt, spec };
    }
    return res;
  }, [JSON.parse(fs.readFileSync(boardF)), region]);
  fs.writeFileSync(outF, JSON.stringify(out)); fs.unlinkSync(tmp); console.log(Object.keys(out).length, 'scenes'); await br.close();
})();
