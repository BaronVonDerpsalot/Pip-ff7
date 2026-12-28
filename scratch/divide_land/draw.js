// NODE_PATH=$(npm root -g) node scratch/divide_land/draw.js <above.png> <out dir>
// Draws each landscape draft in plan.json over the game seen from above. 8 pixels a metre.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const plan = JSON.parse(fs.readFileSync(path.join(__dirname, 'plan.json'))), out = process.argv[3];
const lap = JSON.parse(fs.readFileSync(path.join(__dirname, '../../data/kart/divide.json'))).points;
const ways = JSON.parse(fs.readFileSync(path.join(__dirname, '../../data/town_maps/divide.json'))).ways;
const base = 'data:image/png;base64,' + fs.readFileSync(process.argv[2]).toString('base64');
const S = 8, X = p => [(p[0] + 10) * S, (p[1] + 10) * S];
let seed = 7; const R = () => (seed = seed * 16807 % 2147483647) / 2147483647;
function curve(p, closed) {
  const n = p.length, o = [];
  for (let i = 0; i < (closed ? n : n - 1); i++) {
    const b = p[i], c = p[(i + 1) % n], a = closed || i ? p[(i - 1 + n) % n] : b, d = closed || i + 2 < n ? p[(i + 2) % n] : c;
    for (let k = 0; k < 8; k++) { const t = k / 8; o.push([0, 1].map(j => .5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3))); }
  }
  if (!closed) o.push(p[n - 1]);
  return o;
}
const D = (l, z) => 'M' + l.map(q => X(q).map(v => v.toFixed(1)).join(' ')).join('L') + (z ? 'Z' : '');
const P = (d, a) => `<path d="${d}" ${a}/>`;
const rockTone = ['#8f8578', '#a3988a', '#7d7469', '#b5aa9a', '#978c7c'];
function rock(x, y, r) {
  const n = 8, a0 = R() * 6, ring = k => Array.from({ length: n }, (_, i) => { const a = a0 + i / n * 6.283, q = r * k * (.8 + .4 * ((i * 37 % 10) / 10)); return [x + Math.cos(a) * q, y + Math.sin(a) * q]; });
  const o = ring(1), t = ring(.55); let s = P(D(o.map(q => [q[0] + r * .35, q[1] + r * .4]), 1), 'fill="#1c2418" opacity=".4"');
  for (let i = 0; i < n; i++) s += P(D([o[i], o[(i + 1) % n], t[(i + 1) % n], t[i]], 1), `fill="${rockTone[(i * 3 + 1) % 5]}"`);
  return s + P(D(t, 1), 'fill="#c9bfae"');
}
function reeds(x, y, n) { let s = ''; for (let i = 0; i < n; i++) { const a = R() * 6.28, r = R() * 1.6, q = X([x + Math.cos(a) * r, y + Math.sin(a) * r]); s += `<path d="M${q[0]} ${q[1]}q${(R() - .5) * 8} -8 ${(R() - .5) * 12} -${10 + R() * 9}" stroke="${R() > .5 ? '#5f7a33' : '#8d9a4a'}" stroke-width="2.4" fill="none"/>`; } return s; }
const draw = {
  estuary(f) {
    const l = curve(f.pts, 1), d = D(l, 1); let s = P(d, 'fill="#5a3f28" stroke="#c0a878" stroke-width="10" stroke-linejoin="round"');
    s += `<clipPath id="${f.id}"><path d="${d}"/></clipPath><g clip-path="url(#${f.id})">`;
    for (const [pts, w] of [[[[-16, 100], [4, 134], [3, 160], [7, 188], [14, 210], [12, 232], [4, 264]], 66], [[[4, 134], [-6, 160], [-4, 184], [4, 206], [22, 220], [24, 240]], 42], [[[3, 160], [9, 172], [9, 190], [20, 206]], 26]])
      s += P(D(curve(pts)), `fill="none" stroke="#6f8576" stroke-width="${w}" stroke-linecap="round"`);
    s += '</g>';
    for (const [x, y, rx, ry] of f.isles) { const c = X([x, y]); s += `<ellipse cx="${c[0]}" cy="${c[1]}" rx="${rx * S * .8}" ry="${ry * S * .6}" fill="#8f9a4c" stroke="#c0a878" stroke-width="6"/>`; for (let i = 0; i < 7; i++) s += reeds(x + (R() - .5) * rx, y + (R() - .5) * ry * .8, 6); }
    const road = ways.find(w => w.id === 'w0').line; s += planks([[-12, 249], ...road.slice(0, -4)], 7);
    for (let i = 4; i < l.length; i += 5) if (l[i][0] > -8 && l[i][1] < 250) s += reeds(l[i][0] - 1, l[i][1], 7);
    return s;
  },
  pond(f) {
    const l = curve(f.pts, 1), d = D(l, 1), c = X(f.at); let s = P(d, 'fill="#4f9aa0" stroke="#d8c493" stroke-width="16" stroke-linejoin="round"') + P(d, 'fill="url(#still)" stroke="#8cc7c0" stroke-width="4"');
    for (let i = 0; i < l.length; i += 6) s += reeds(l[i][0], l[i][1], 6);
    if (f.id !== 'pool') for (let i = 0; i < 16; i++) { const a = R() * 6.28, r = .35 + R() * .3, q = f.pts[i % f.pts.length], p = X([f.at[0] + (q[0] - f.at[0]) * r * 1.2, f.at[1] + (q[1] - f.at[1]) * r * 1.2]); s += `<circle cx="${p[0]}" cy="${p[1]}" r="${5 + R() * 5}" fill="#6f9a3e"/>` + (i % 4 ? '' : `<circle cx="${p[0]}" cy="${p[1]}" r="3.5" fill="#f6d5dc"/>`); }
    return s;
  },
  stream: f => { const d = D(curve(f.pts)); return P(d, `fill="none" stroke="#d8c493" stroke-width="${f.w * S + 12}" stroke-linecap="round"`) + P(d, `fill="none" stroke="#4f9aa0" stroke-width="${f.w * S}" stroke-linecap="round"`) + bridge(86.6, 6.2); },
  fall: f => { const a = X(f.pts[0]), b = X(f.pts[1]); let s = ''; for (let i = -4; i <= 4; i++) s += `<path d="M${a[0]} ${a[1] + i * 7}L${b[0] + Math.abs(i) * 2} ${b[1] + i * 9}" stroke="${i % 2 ? '#fff' : '#cfe9ec'}" stroke-width="6" stroke-linecap="round"/>`; for (let i = 0; i < 16; i++) s += `<circle cx="${b[0] + (R() - .7) * 26}" cy="${b[1] + (R() - .5) * 80}" r="${5 + R() * 9}" fill="#fff" opacity=".75"/>`; return s; },
  cliff(f) {
    const l = curve(f.pts, 1), n = l.length, area = l.reduce((s, q, i) => s + q[0] * l[(i + 1) % n][1] - l[(i + 1) % n][0] * q[1], 0), sg = area > 0 ? 1 : -1, w = f.face[1] * .62;
    const nor = i => { const a = l[(i - 1 + n) % n], b = l[(i + 1) % n], m = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[1] - a[1]) / m * sg, -(b[0] - a[0]) / m * sg]; };
    const jag = l.map((_, i) => .8 + .35 * ((i * 53 % 17) / 17)), off = (i, k) => { i %= n; const v = nor(i); return [l[i][0] + v[0] * w * k * jag[i], l[i][1] + v[1] * w * k * jag[i]]; };
    let s = P(D(l.map((_, i) => { const q = off(i, 1.35); return [q[0] + 1, q[1] + 1.5]; }), 1), 'fill="#141c10" opacity=".38"');
    for (let k = 3; k > 0; k--) for (let i = 0; i < n; i++) s += P(D([off(i, k / 3), off(i + 1, k / 3), off(i + 1, (k - 1) / 3), off(i, (k - 1) / 3)], 1), `fill="${['#a89c8b', '#867b6d', '#6b6258'][k - 1]}" stroke="${rockTone[(i * 7 + k) % 5]}" stroke-width="3" fill-opacity="1"`);
    s += P(D(l, 1), 'fill="#a9b659" stroke="#e2d9b8" stroke-width="7" stroke-linejoin="round"');
    s += `<clipPath id="${f.id}"><path d="${D(l, 1)}"/></clipPath><g clip-path="url(#${f.id})">`;
    const xs = l.map(q => q[0]), ys = l.map(q => q[1]), x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
    for (let i = 0; i < (x1 - x0) * (y1 - y0) / 32; i++) { const c = X([x0 + R() * (x1 - x0), y0 + R() * (y1 - y0) - 1]); s += `<circle cx="${c[0]}" cy="${c[1]}" r="${8 + R() * 18}" fill="${R() > .5 ? '#94a44a' : '#bcc66b'}" opacity=".55"/>`; }
    return s + '</g>';
  },
  beach: f => { const d = D(curve(f.pts, 1), 1); let s = P(d, 'fill="#d9c594" stroke="#b79f6d" stroke-width="5" stroke-dasharray="14 9"'); for (const q of [[172, 221], [182, 224], [196, 224], [205, 225]]) { const c = X(q); s += `<ellipse cx="${c[0]}" cy="${c[1]}" rx="17" ry="10" fill="#4f9aa0" stroke="#9c8a63" stroke-width="4"/>`; } return s; },
  rocks: f => f.pts.map(q => rock(...q)).join(''),
  stacks(f) {
    let s = f.pts.map(q => { const c = X(q); return `<circle cx="${c[0]}" cy="${c[1]}" r="${(q[2] + 1.6) * S}" fill="none" stroke="#e8efe2" stroke-width="4" opacity=".6"/>` + rock(...q) + rock(q[0] - .3, q[1] - .4, q[2] * .55); }).join('');
    const [a, b] = f.arch.map(i => X(f.pts[i])); return s + `<path d="M${a}L${b}" stroke="#4d463d" stroke-width="34"/><path d="M${a}L${b}" stroke="#c9bfae" stroke-width="24"/>`;
  },
  cave(f) {
    const l = curve(f.pts), d = D(l); let s = P(d, 'fill="none" stroke="#fff6d8" stroke-width="30" stroke-linecap="round" opacity=".35"') + P(d, 'fill="none" stroke="#2b2320" stroke-width="20" stroke-dasharray="20 12" opacity=".85"');
    for (const e of [l[0], l[l.length - 1]]) { const c = X(e); s += `<circle cx="${c[0]}" cy="${c[1]}" r="21" fill="#1d1715" stroke="#e6dcc8" stroke-width="6"/>`; }
    return s;
  },
  path: f => { const d = D(curve(f.pts)); return P(d, 'fill="none" stroke="#e9cf9c" stroke-width="20" stroke-linecap="round"') + P(d, 'fill="none" stroke="#b08d58" stroke-width="3" stroke-dasharray="4 12"'); },
};
function planks(l, w) { // a road that has water under it now
  let s = P(D(l), `fill="none" stroke="#2c2a1c" stroke-width="${w * S + 12}" opacity=".45"`) + P(D(l), `fill="none" stroke="#a87a50" stroke-width="${w * S}"`);
  return s + P(D(l), `fill="none" stroke="#7d5636" stroke-width="${w * S}" stroke-dasharray="2.5 9"`);
}
function bridge(x, y) { const c = X([x, y]); let s = ''; for (let i = -4; i <= 4; i++) s += `<rect x="${c[0] - 22}" y="${c[1] + i * 7 - 3}" width="44" height="6" fill="${i % 2 ? '#b98a5c' : '#9c7049'}"/>`; return s; }
const wrap = (t, n) => t.split(' ').reduce((l, w) => ((l[l.length - 1] + ' ' + w).length > n ? l.push(w) : l[l.length - 1] += (l[l.length - 1] ? ' ' : '') + w, l), ['']);
// where each label's box goes, in metres, clear of what it names
const box = { estuary: [40, 222], lily: [172, 88], heron: [44, 8], cliff: [180, 46], pool: [48, 24], cave: [96, 46], beach: [84, 222], head: [172, 164], scave: [106, 190], stacks: [84, 242] };
Object.assign(box, plan.box || {});
function label(f, i, bx) {
  const L = wrap(f.say, 32), w = 470, h = 58 + L.length * 30; let [x, y] = X(bx); x = Math.min(x, 1980 - w); y = Math.min(y, 2140 - h);
  const c = X(f.at), e = [Math.max(x, Math.min(c[0], x + w)), Math.max(y, Math.min(c[1], y + h))];
  return `<path d="M${e}L${c}" stroke="#fffaf0" stroke-width="5"/><circle cx="${c[0]}" cy="${c[1]}" r="11" fill="#c8432b" stroke="#fffaf0" stroke-width="5"/><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="14" fill="#fffaf0" stroke="#3a3128" stroke-width="3"/><text x="${x + 20}" y="${y + 40}" font-size="32" font-weight="700" fill="#2a231c">${f.name}</text>` + L.map((t, k) => `<text x="${x + 20}" y="${y + 74 + k * 30}" font-size="25" fill="#4a4036">${t}</text>`).join('');
}
const order = ['estuary', 'beach', 'stream', 'pond', 'cliff', 'path', 'fall', 'cave', 'stacks', 'rocks'];
function map(feats, title, sub) {
  seed = 7; const f = [...feats].sort((a, b) => order.indexOf(a.kind) - order.indexOf(b.kind));
  const lapd = D(lap.map(p => p.slice(0, 2)), 1);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="2000" height="2290" viewBox="0 -130 2000 2290" font-family="DejaVu Sans, sans-serif"><defs><radialGradient id="still"><stop offset="0" stop-color="#2f7580"/><stop offset="1" stop-color="#6fb4b0"/></radialGradient><clipPath id="all"><rect width="2000" height="2160"/></clipPath></defs><rect y="-130" width="2000" height="130" fill="#2a231c"/><text x="36" y="-68" font-size="50" font-weight="700" fill="#fffaf0">${title}</text><text x="36" y="-24" font-size="31" fill="#e2d3b4">${sub}</text><path d="M1560 -74h70" stroke="#ffe27a" stroke-width="8" stroke-dasharray="16 12"/><text x="1650" y="-64" font-size="28" fill="#fffaf0">the race lap</text><image href="${base}" width="2000" height="2160"/>${P(lapd, 'fill="none" stroke="#ffe27a" stroke-width="6" stroke-dasharray="16 14" opacity=".9"')}<g clip-path="url(#all)">${f.map(q => draw[q.kind](q)).join('')}</g>${f.filter(q => q.name).map((q, i) => label(q, i, box[q.id])).join('')}</svg>`;
}
(async () => {
  const b = await chromium.launch(), F = k => plan[k].features, pick = (k, ids) => F(k).filter(f => ids.includes(f.id));
  const all = { A: [F('A'), plan.A.title, plan.A.sub], B: [F('B'), plan.B.title, plan.B.sub], C: [F('C'), plan.C.title, plan.C.sub],
    mix: [[...pick('A', ['estuary', 'lily']), ...F('B')], 'The mix I would build', 'the bluff from B, with the estuary and Lily Pond from A'] };
  await Promise.all(Object.entries(all).map(async ([k, a]) => { const p = await b.newPage({ viewport: { width: 2000, height: 2290 } }); await p.setContent(`<body style="margin:0">${map(...a)}</body>`); await p.screenshot({ path: path.join(out, `draft_${k}.jpg`), type: 'jpeg', quality: 88 }); }));
  await b.close();
})();
