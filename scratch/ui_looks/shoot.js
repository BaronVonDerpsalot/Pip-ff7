// Pictures of the mock-ups: node scratch/ui_looks/shoot.js <folder of .dc.html> <out folder> [name ...]
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
(async () => {
  const [dir, out, ...only] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch(); 
  await Promise.all(fs.readdirSync(dir).filter(f => f.endsWith('.dc.html') && !f.startsWith('Today') && (!only.length || only.some(o => f.startsWith(o)))).map(async f => {
    const p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
    let h = fs.readFileSync(path.join(dir, f), 'utf8').replace(/<\/?(x-dc|helmet)>/g, '').replace('<script src="./support.js"></script>', '');
    const t = path.join(dir, f + '.view.html'); fs.writeFileSync(t, h);
    await p.goto('file://' + path.resolve(t), { waitUntil: 'networkidle' }); await p.evaluate(() => document.fonts.ready);
    console.log(f, await p.evaluate(() => [...document.fonts].filter(x => x.status == 'loaded').map(x => x.family + x.weight).join()));
    await p.screenshot({ path: path.join(out, f.replace('.dc.html', '.png')) }); fs.unlinkSync(t);
  })); await b.close();
})();
