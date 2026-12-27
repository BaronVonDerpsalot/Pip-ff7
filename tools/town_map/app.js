// The page: drawing, dragging, the side panel, undo and saving. Geometry is in geo.js.
{
const $ = id => document.getElementById(id), svg = $('map'), panel = $('panel');
const E = s => String(s ?? '').replace(/[&<>"']/g, c => '&#' + c.charCodeAt(0) + ';');
const N = v => Number(v) || 0;
const clone = o => JSON.parse(JSON.stringify(o));
const DOC = 'maps/divide', PEND = 'town-map-divide-pending';
let m = null, seed = null, sel = null, vtx = -1, tide = 'mid', freed = false, mode = '', route = [], view = null, hs = [], undo = [], redo = [], ready = false, times = [], trips = null;
const LAYER = { water: 'Water', mud: 'Mud', land: 'Island', high: 'High ground', space: 'Open space' };
const KIND = { street: 'Street', bridge: 'Bridge', planks: 'Planks', steps: 'Steps', 'mud path': 'Mud path', creek: 'Creek', ferry: 'Ferry' };
const TIDES = { '': 'Always', low: 'Low tide only', mid: 'Middle tide only', high: 'High tide only', freed: 'Once the gate is freed' };

const find = id => m.shapes.find(o => o.id === id) || m.ways.find(o => o.id === id) || m.pins.find(o => o.id === id);
const isPin = o => o && o.x !== undefined;

// ---- drawing
let queued = false, heavy = 0;
function paint() { if (!queued) { queued = true; requestAnimationFrame(() => { queued = false; draw(); }); } }
function draw() {
  if (!m) return;
  const r = svg.getBoundingClientRect(); if (!r.width) return;
  if (!view) fit();
  const u = Math.max(view.w / r.width, view.h / r.height), f = Math.max(12.5, Math.min(17, r.width / 46)) * u;
  svg.setAttribute('viewBox', `${view.x} ${view.y} ${view.w} ${view.h}`);
  const P = Geo.path, S = l => m.shapes.filter(s => s.layer === l);
  const mud = { low: '#a58a62', mid: '#8f9378', high: '#7d8f7c' }[tide];
  const shown = w => Geo.open(w, tide, freed), ghost = w => Geo.walkway(w) && !shown(w);
  const seen = m.ways.filter(shown), ways = seen.filter(w => !w.up), raised = seen.filter(w => w.up), col = w => w.kind === 'mud path' ? '#c9a873' : w.tide === 'freed' ? '#e9a58f' : 'var(--plank)';
  const L = (o, w, c, x = '') => `<path d="${P(o)}" fill="none" stroke="${c}" stroke-width="${w}" ${x}/>`;
  const [W, H] = m.size.map(N);
  let s = `<defs><clipPath id="c"><rect width="${W}" height="${H}"/></clipPath></defs><g clip-path="url(#c)" stroke-linecap="round" stroke-linejoin="round"><rect width="${W}" height="${H}" fill="var(--land)" data-bg="1"/>`;
  s += S('high').map(o => `<path d="${P(o)}" fill="#6d6a3a" opacity=".55" transform="translate(-1 2.5)"/><path d="${P(o)}" fill="var(--high)" data-id="${E(o.id)}"/>`).join('');
  const creeks = m.ways.filter(w => w.kind === 'creek');
  s += S('water').map(o => `<path d="${P(o)}" fill="none" stroke="#6d6a3a" stroke-width="1.6"/>`).join('') + creeks.map(w => L(w, w.w + 1.6, '#6d6a3a')).join('');
  s += S('water').map(o => `<path d="${P(o)}" fill="var(--deep)" data-id="${E(o.id)}"/>`).join('') + creeks.map(w => L(w, w.w, 'var(--deep)', `data-id="${E(w.id)}"`)).join('');
  s += `<clipPath id="wet">${S('water').map(o => `<path d="${P(o)}"/>`).join('')}</clipPath><g clip-path="url(#wet)">${S('mud').map(o => `<path d="${P(o)}" fill="${mud}" data-id="${E(o.id)}"/>`).join('')}</g>`;
  s += S('land').map(o => `<path d="${P(o)}" fill="var(--land)" stroke="#6d6a3a" stroke-width=".8" data-id="${E(o.id)}"/>`).join('');
  const HP = hs.map(h => 'M' + h.map(q => q[0].toFixed(1) + ' ' + q[1].toFixed(1)).join('L') + 'Z').join('');
  s += `<path d="${HP}" fill="#2b2113" opacity=".35" transform="translate(1.2 1.6)" pointer-events="none"/>`;
  const sp = S('space');
  // outlines first, then fills, so everything that touches reads as one piece of ground
  s += ways.map(w => L(w, w.w + 1.4, 'var(--edge)')).join('') + sp.map(o => `<path d="${P(o)}" fill="none" stroke="var(--edge)" stroke-width="1.4"/>`).join('');
  s += ways.map(w => L(w, w.w, col(w))).join('') + sp.map(o => `<path d="${P(o)}" fill="var(--plank)"/>`).join('');
  // a raised way goes over the others, with its shadow under it
  s += raised.map(w => L(w, w.w + .6, '#2b2113', `opacity=".4" transform="translate(${N(w.up) * .5} ${N(w.up) * .8})" stroke-linecap="butt"`) + L(w, w.w + 1.4, 'var(--edge)') + L(w, w.w, col(w))).join('');
  s += m.ways.filter(ghost).map(w => L(w, .8, 'var(--edge)', 'stroke-dasharray="2 2.5"')).join('');
  s += m.ways.filter(w => w.kind === 'ferry').map(w => { const l = Geo.line(w), c = l[l.length >> 1]; return L(w, .9, 'var(--map)', 'stroke-dasharray="3 2.5"') + `<rect x="${c[0] - 4}" y="${c[1] - 2.5}" width="8" height="5" fill="var(--plank)" stroke="var(--edge)" stroke-width=".7"/>`; }).join('');
  s += `<path d="${HP}" fill="var(--roof)" stroke="#4a2d18" stroke-width=".6" pointer-events="none"/>`;
  // wide unseen strokes, so a finger can find a narrow path
  s += sp.map(o => `<path d="${P(o)}" fill="transparent" data-id="${E(o.id)}"/>`).join('') + m.ways.filter(w => w.kind !== 'creek').map(w => L(w, Math.max(N(w.w), 20 * u), 'transparent', `data-id="${E(w.id)}"`)).join('');
  s += m.pins.filter(p => p.kind === 'building').map(p => `<path d="M${Geo.corners(p.x, p.y, p.w, p.d, p.a * Math.PI / 180).join('L')}Z" fill="#b8321f" stroke="#4a1a10" stroke-width=".7" data-id="${E(p.id)}"/>`).join('') + '</g>';
  const o = sel && find(sel);
  if (o && !isPin(o)) s += `<path d="${P(o)}" fill="none" stroke="#fff" stroke-width="${4 * u}" pointer-events="none"/><path d="${P(o)}" fill="none" stroke="#d6127e" stroke-width="${2 * u}" pointer-events="none"/>`;
  if (trips) s += trips.filter(t => t.r).map((t, i) => `<path d="M${t.r.pts.join('L')}" fill="none" stroke="#fff" stroke-width="${6 * u}" pointer-events="none"/><path d="M${t.r.pts.join('L')}" fill="none" stroke="#d6127e" stroke-width="${3 * u}" pointer-events="none"/>`).slice(0, 1).join('');
  s += route.map(q => `<circle cx="${q[0]}" cy="${q[1]}" r="${8 * u}" fill="#d6127e" stroke="#fff" stroke-width="${2 * u}" pointer-events="none"/>`).join('');
  // labels
  const taken = [];
  const T = (t, x, y, a, c = '') => { // a label that would sit on another is left out until you zoom in
    const w = String(t).length * f * .5, x0 = a === 'middle' ? x - w / 2 : a === 'end' ? x - w : x, bx = [x0, y - f * .8, x0 + w, y + f * .2];
    if (taken.some(q => bx[0] < q[2] && q[0] < bx[2] && bx[1] < q[3] && q[1] < bx[3])) return '';
    taken.push(bx); return `<text class="lbl ${c}" x="${x}" y="${y}" text-anchor="${a}" font-size="${f}" stroke-width="${3.5 * u}">${E(t)}</text>`; };
  if (o && o.pts && !o.layer) { const l = Geo.line(o), c = l[l.length >> 1]; s += T(o.name, c[0], c[1] - N(o.w) / 2 - f * .4, 'middle'); }
  s += sp.map(q => { const l = Geo.line(q), c = [0, 1].map(j => l.reduce((t, k) => t + k[j], 0) / l.length); return T(q.name, c[0], c[1] + f / 3, 'middle'); }).join('');
  const huts = () => m.pins.filter(p => p.kind !== 'exit').map(p => T(p.name, p.x, p.y + (p.d || 0) / 2 + f, 'middle')).join('');
  const named = w => ['Halfway Path', 'The Jammed Gate', 'Rope Ferry'].includes(w.name) && w !== o;
  s += m.ways.filter(named).map(w => { const l = Geo.line(w), c = l[l.length >> 1]; return T(w.name, c[0], c[1] - N(w.w) / 2 - f * .4, 'middle'); }).join('');
  s += m.pins.filter(p => p.kind === 'exit').map(p => {
    const l = p.x <= 1, R = p.x >= W - 1, t = p.y <= 1, d = (l ? 180 : R ? 0 : t ? -90 : 90) + (p.id === 'xCauseway' ? 180 : 0), k = 6 * u;
    const x = l ? 9 * u : R ? W - 9 * u : p.x, y = t ? 9 * u : p.y >= H - 1 ? H - 9 * u : p.y;
    return `<path d="M${-k} ${-k}L${k} 0L${-k} ${k}Z" transform="translate(${x} ${y}) rotate(${d})" fill="#b8321f" stroke="#fbf1d2" stroke-width="${u}" pointer-events="none"/>` + T(p.name, l ? 19 * u : R ? W - 19 * u : x + 14 * u, l || R ? y - 9 * u : y + f * .35, R ? 'end' : 'start', 'ex');
  }).join('');
  s += huts();
  if (o && !isPin(o) && mode !== 'walk') {
    const n = o.pts.length, l = Geo.line(o), k = o.layer ? n : n - 1;
    for (let i = 0; i < k; i++) { const c = l[i * 8 + 4]; if (Geo.dist(o.pts[i], o.pts[(i + 1) % n]) > 44 * u) s += `<g data-add="${i}"><circle cx="${c[0]}" cy="${c[1]}" r="${15 * u}" fill="transparent"/><circle cx="${c[0]}" cy="${c[1]}" r="${5.5 * u}" fill="#fff" stroke="#d6127e" stroke-width="${2 * u}"/></g>`; }
    o.pts.forEach((q, i) => s += `<g data-v="${i}"><circle cx="${q[0]}" cy="${q[1]}" r="${20 * u}" fill="transparent"/><circle cx="${q[0]}" cy="${q[1]}" r="${9 * u}" fill="${i === vtx ? '#fff' : '#d6127e'}" stroke="${i === vtx ? '#d6127e' : '#fff'}" stroke-width="${2.5 * u}"/></g>`);
  }
  if (isPin(o)) s += `<circle cx="${o.x}" cy="${o.y}" r="${22 * u}" fill="none" stroke="#d6127e" stroke-width="${3 * u}" pointer-events="none"/>`;
  svg.innerHTML = s;
}
function fit() { const r = svg.getBoundingClientRect(), [W, H] = m.size, k = Math.max(W / r.width, H / (r.height - 56)) * 1.02; // room for the buttons along the bottom
  view = { w: r.width * k, h: r.height * k }; view.x = (W - view.w) / 2; view.y = (H - (r.height - 56) * k) / 2; }
function reshape() { hs = Geo.houses(m); paint(); clearTimeout(heavy); heavy = setTimeout(measure, 140); }
function measure() {
  const from = m.pins.find(p => p.id === 'xCauseway'), w = Geo.walks(Geo.ground(m, tide, freed), [from.x, from.y]);
  times = m.pins.filter(p => p.kind === 'exit' && p !== from).map(p => [p.name, w.to([p.x, p.y])]);
  if (route.length === 2) walkIt();
  const o = sel && find(sel);
  if (!o && !panel.contains(document.activeElement)) side(); else if ($('live')) $('live').innerHTML = live();
  paint();
}
function walkIt() {
  trips = [['High tide', 'high', freed], ['Middle tide', 'mid', freed], ['Low tide', 'low', freed], ...(freed ? [] : [['Gate freed', tide, true]])]
    .map(([n, t, g]) => ({ n, now: t === tide && g === freed, r: Geo.walks(Geo.ground(m, t, g), route[0]).to(route[1]) }));
  trips.sort((a, b) => b.now - a.now);
}

// ---- the panel
const bars = rows => { const mx = Math.max(20, ...rows.map(r => r[1] ? r[1].s : 0)); return `<div class="times">${rows.map(([n, t]) => `<div>${E(n)}</div><span>${t ? `<i style="width:${t.s / mx * 60}%"></i>${Math.round(t.s)} s` : 'No way there'}</span>`).join('')}</div>`; };
function live() {
  if (trips) return `<h3>This walk</h3>${bars(trips.map(t => [t.n, t.r]))}`;
  const w = Geo.warnings(m, times);
  return `<h3>Walks from the road in</h3>${bars(times)}<h3>Worth a look</h3>${w.length ? `<ul>${w.map(x => `<li>${E(x)}</li>`).join('')}</ul>` : '<p>Nothing stands out.</p>'}`;
}
const opts = (o, v) => Object.entries(o).map(([k, t]) => `<option value="${E(k)}" ${k === v ? 'selected' : ''}>${E(t)}</option>`).join('');
const slide = (id, t, v, a, b, st, unit) => `<label for="${id}">${t}<output id="${id}o">${v}${unit}</output></label><input type="range" id="${id}" min="${a}" max="${b}" step="${st}" value="${v}" data-u="${unit}">`;
function side() {
  if (!m) return;
  const o = sel && find(sel);
  if (mode === 'walk') panel.innerHTML = `<h2>Walk it</h2><p>${route.length === 2 ? 'Tap a new start to try another walk.' : route.length ? 'Now tap where Pip is going.' : 'Tap where Pip starts.'}</p><div id="live">${live()}</div>`;
  else if (!o) panel.innerHTML = `<h2>${E(m.name)}</h2><p>Tap a street, square, shoreline or building, then drag its dots. Houses line up by themselves.</p><div class="row">${ready ? '<button data-do="add">Add something</button><button data-do="versions">Versions</button>' : ''}</div><div id="live">${live()}</div>`;
  else {
    const way = o.pts && !o.layer, pin = isPin(o);
    let h = `<h2>${E(o.name)}</h2>`;
    if (o.pts) h += `<div class="row"><button data-do="cut" ${vtx < 0 || o.pts.length <= (o.layer ? 3 : 2) ? 'disabled' : ''}>Remove dot</button><button data-do="del">Delete</button><button data-do="done">Done</button></div>`;
    else h += `<div class="row">${o.kind === 'exit' ? '' : '<button data-do="del">Delete</button>'}<button data-do="done">Done</button></div>`;
    if (o.note) h += `<p>${E(o.note)}</p>`;
    if (way) h += slide('f-w', 'Width', N(o.w), 2, 20, .5, ' m');
    if (way && ['street', 'bridge'].includes(o.kind)) h += slide('f-up', 'Raised over what it crosses', N(o.up ?? 0), 0, 8, .5, ' m');
    if (way && o.kind !== 'creek' && o.kind !== 'ferry' || o.layer === 'space') h += slide('f-houses', 'Houses along it', Math.round((o.houses ?? (o.layer ? .5 : 0)) * 100), 0, 100, 5, '%');
    if (o.kind === 'building') h += slide('f-w', 'Width', N(o.w), 4, 30, .5, ' m') + slide('f-d', 'Depth', N(o.d), 4, 30, .5, ' m') + slide('f-a', 'Turn', N(o.a), -90, 90, 5, '°');
    if (o.layer === 'high') h += slide('f-h', 'Height', N(o.h ?? 4), 1, 12, .5, ' m');
    if (way) h += `<label for="f-kind">Kind</label><select id="f-kind">${opts(KIND, o.kind)}</select>`;
    if (way && Geo.walkway(o)) h += `<label for="f-tide">Open</label><select id="f-tide">${opts(TIDES, o.tide)}</select>`;
    if (o.layer) h += `<label for="f-smooth">Edges</label><select id="f-smooth">${opts({ 1: 'Curved', '': 'Straight' }, o.smooth ? '1' : '')}</select>`;
    h += `<label for="f-name">Name</label><input type="text" id="f-name" value="${E(o.name)}" maxlength="60">`;
    panel.innerHTML = h;
  }
}
const versions = async () => {
  panel.innerHTML = `<h2>Versions</h2><p>Keep a copy before trying something bold.</p><label for="v-name">Name</label><input type="text" id="v-name" maxlength="60" placeholder="Wider harbour"><div class="row"><button data-do="keep">Keep this version</button><button data-do="done">Back</button></div><div id="vlist"><p>Loading</p></div>`;
  try {
    const q = db ? (await db.collection('versions').get()).docs.map(d => ({ id: d.id, ...d.data() })) : [];
    q.sort((a, b) => N(b.at) - N(a.at));
    if ($('vlist')) $('vlist').innerHTML = q.map(v => `<div class="row"><button data-do="open" data-v="${E(v.id)}">${E(v.name)}</button></div>`).join('') + '<div class="row"><button data-do="orig">The first draft</button></div>' + (db ? '' : '<p>Versions need the online copy, which is not available here.</p>');
  } catch (e) { if ($('vlist')) $('vlist').innerHTML = '<p>The versions could not be loaded. Close this and try again.</p>'; }
};
async function keep(name, json) {
  if (!db) return hint('Not kept: the online copy is not available here.');
  try { const at = Date.now(); await db.doc('versions/v' + at).set({ name, json, at }); hint('Kept as "' + name + '".'); } catch (e) { hint('That version was not kept. Try again.'); }
}
let hintT = 0;
function hint(t, stay) { $('hint').textContent = t; clearTimeout(hintT); if (t && !stay) hintT = setTimeout(() => $('hint').textContent = '', 3500); }

const NEW = {
  street: c => ({ kind: 'street', w: 5, tide: '', houses: .8, name: 'New street', pts: [[c[0] - 22, c[1] + 8], [c[0], c[1] - 6], [c[0] + 22, c[1] + 6]] }),
  bridge: c => ({ kind: 'bridge', w: 6, tide: '', houses: 0, name: 'New bridge', pts: [[c[0] - 20, c[1]], [c[0] + 20, c[1]]] }),
  creek: c => ({ kind: 'creek', w: 8, tide: '', houses: 0, name: 'New creek', pts: [[c[0] - 25, c[1] - 10], [c[0], c[1] + 5], [c[0] + 25, c[1] - 5]] }),
  space: c => ({ layer: 'space', smooth: false, name: 'New square', pts: [[-12, -9], [9, -12], [14, 6], [-6, 11]].map(q => [c[0] + q[0], c[1] + q[1]]) }),
  water: c => ({ layer: 'water', smooth: true, name: 'New water', pts: [[-18, -8], [4, -16], [18, 2], [2, 16]].map(q => [c[0] + q[0], c[1] + q[1]]) }),
  mud: c => ({ layer: 'mud', smooth: true, name: 'New mud', pts: [[-14, -8], [6, -12], [14, 4], [0, 12]].map(q => [c[0] + q[0], c[1] + q[1]]) }),
  land: c => ({ layer: 'land', smooth: true, name: 'New island', pts: [[-9, -5], [4, -9], [10, 3], [-2, 9]].map(q => [c[0] + q[0], c[1] + q[1]]) }),
  high: c => ({ layer: 'high', smooth: true, h: 4, name: 'New high ground', pts: [[-20, -10], [8, -18], [22, 6], [-4, 18]].map(q => [c[0] + q[0], c[1] + q[1]]) }),
  building: c => ({ kind: 'building', name: 'New building', x: c[0], y: c[1], w: 9, d: 8, a: 0 }),
};
const NEWN = { street: 'Street', bridge: 'Bridge', space: 'Square', building: 'Building', creek: 'Creek', water: 'Water', mud: 'Mud', land: 'Island', high: 'High ground' };

// ---- changes, undo, saving
const now = () => JSON.stringify(m);
let before = '';
const begin = () => { before = now(); };
function commit() {
  const j = now(); if (j === before) return;
  undo.push(before); if (undo.length > 150) undo.shift(); redo = []; before = j; buttons(); reshape(); save();
}
function buttons() { $('undo').disabled = !undo.length; $('redo').disabled = !redo.length; }
function back(a, b) { if (!a.length || drag) return; b.push(now()); m = JSON.parse(a.pop()); if (sel && !find(sel)) sel = null; vtx = -1; buttons(); side(); reshape(); save(); }
function swap(j) { begin(); m = JSON.parse(j); sel = null; vtx = -1; commit(); side(); }
$('undo').onclick = () => back(undo, redo); $('redo').onclick = () => back(redo, undo);

let db = null, base = 0, saving = false, dirty = false, saveT = 0;
const status = t => $('save').textContent = t;
function save() { dirty = true; try { localStorage.setItem(PEND, JSON.stringify({ base, json: now() })); } catch (e) {} status(db ? 'Saving' : 'Saved on this device only'); clearTimeout(saveT); saveT = setTimeout(push, 900); }
async function push() {
  if (!db || !ready || saving || !dirty) return;
  saving = true; dirty = false; const json = now(), rev = Date.now();
  try { mine.add(rev); await db.doc(DOC).set({ json, rev }); base = rev; if (!dirty) { try { localStorage.removeItem(PEND); } catch (e) {} status('Saved'); } }
  catch (e) { dirty = true; status('Not saved yet, trying again'); clearTimeout(saveT); saveT = setTimeout(push, 5000); }
  saving = false; if (dirty) { clearTimeout(saveT); saveT = setTimeout(push, 900); }
}
const mine = new Set();
function good(j) { try { const o = JSON.parse(j); return o.format === 1 && o.shapes && o.ways && o.pins && o; } catch (e) { return null; } }
function remote(d) { // the stored map: ours, or changed on another device
  const o = d && good(d.json);
  if (ready) {
    if (!o || mine.has(d.rev) || d.rev === base) return;
    if (dirty || saving || drag) { keep('From another device', d.json); return; }
    m = o; base = d.rev; undo = []; redo = []; if (sel && !find(sel)) sel = null; vtx = -1; buttons(); side(); reshape(); status('Updated from another device'); return;
  }
  let p = null; try { p = JSON.parse(localStorage.getItem(PEND)); } catch (e) {}
  if (o) { m = o; base = d.rev; }
  ready = true; before = now(); status(o ? 'Saved' : 'First draft');
  if (p && good(p.json) && p.json !== now()) { if (p.base === base) { m = good(p.json); save(); } else keep('Unsaved on this device', p.json); }
  buttons(); side(); reshape();
}
async function start() {
  try { seed = await (await fetch('maps/divide.json')).json(); } catch (e) { status('The map could not be loaded. Reload the page.'); return; }
  m = clone(seed); $('title').textContent = m.name; before = now(); buttons(); set(tide); side(); reshape();
  status('Loading your changes');
  const local = () => { if (!ready) { remote(null); status('Changes stay on this device'); } };
  try { db = window.claude && claude.use ? await Promise.race([claude.use('db'), new Promise(r => setTimeout(() => r(null), 20000))]) : null; } catch (e) { db = null; }
  if (!db) return local();
  const t = setTimeout(() => { db = null; local(); }, 15000);
  db.doc(DOC).onSnapshot(s => { if (s.metadata && s.metadata.fromCache) return; clearTimeout(t); if (db) remote(s.exists ? s.data() : null); }, () => { clearTimeout(t); db = null; local(); });
}

// ---- touch and mouse
const at = e => { const r = svg.getBoundingClientRect(), k = Math.max(view.w / r.width, view.h / r.height); return [view.x + (e.clientX - r.left) * k, view.y + (e.clientY - r.top) * k]; };
const round = q => q.map(v => Math.round(v * 10) / 10);
const P = new Map(); let drag = null, pinch = null;
function moveTo(o, d) { // where the dragged thing stood, plus d
  if (isPin(o)) { [o.x, o.y] = round([drag.o.x + d[0], drag.o.y + d[1]]); if (o.kind === 'exit') edge(o); drag.att.forEach(a => a.set([o.x, o.y])); return; }
  if (drag.v >= 0) o.pts[drag.v] = round([drag.o.pts[drag.v][0] + d[0], drag.o.pts[drag.v][1] + d[1]]);
  else o.pts = drag.o.pts.map(q => round([q[0] + d[0], q[1] + d[1]]));
  if (o.layer && drag.v >= 0) return;
  const l = Geo.line(o);
  for (const a of drag.att) { const c = l[Math.min(a.i, l.length - 1)]; a.set(round([c[0] + a.off[0], c[1] + a.off[1]])); }
  for (const p of m.pins) if (p.kind === 'exit' && drag.att.length) edge(p, true);
}
function edge(p, soft) { // exits stay on the map's edge
  const [W, H] = m.size, d = [p.x, W - p.x, p.y, H - p.y], i = d.indexOf(Math.min(...d)); if (soft && d[i] < .5) return;
  p.x = Math.max(0, Math.min(W, p.x)); p.y = Math.max(0, Math.min(H, p.y)); if (i === 0) p.x = 0; if (i === 1) p.x = W; if (i === 2) p.y = 0; if (i === 3) p.y = H;
}
svg.addEventListener('pointerdown', e => {
  if (!m || (e.button && e.button !== 1)) return;
  if (panel.contains(document.activeElement)) document.activeElement.blur();
  svg.setPointerCapture(e.pointerId); P.set(e.pointerId, [e.clientX, e.clientY]);
  if (P.size === 2) { if (drag && drag.moved && drag.id) { m = JSON.parse(before); reshape(); } drag = null; const [a, b] = [...P.values()]; pinch = { d: Geo.dist(a, b), v: { ...view }, c: at({ clientX: (a[0] + b[0]) / 2, clientY: (a[1] + b[1]) / 2 }) }; return; }
  const t = e.target, h = t.closest('[data-v]'), add = t.closest('[data-add]'), body = t.closest('[data-id]');
  drag = { s: at(e), c: [e.clientX, e.clientY], v: -1, id: null, hit: body && body.dataset.id, view: { ...view }, moved: false, att: [], on: false };
  if (!ready || mode === 'walk') return;
  begin();
  const o = sel && find(sel);
  if (o && (h || add)) {
    if (add) { const i = +add.dataset.add; const l = Geo.line(o); o.pts.splice(i + 1, 0, round(l[i * 8 + 4])); drag.v = i + 1; } else drag.v = +h.dataset.v;
    vtx = drag.v; drag.id = sel; drag.on = true;
  } else if (o && drag.hit === sel) drag.id = sel;
  if (drag.id) { drag.o = clone(o); drag.att = isPin(o) ? (o.kind === 'exit' ? m.ways.flatMap(w => [0, w.pts.length - 1].filter(k => Geo.dist(w.pts[k], [o.x, o.y]) < 4).map(k => ({ set: q => w.pts[k] = q }))) : []) : Geo.attached(m, o); }
  if (add) paint();
});
svg.addEventListener('pointermove', e => {
  if (!P.has(e.pointerId)) return; P.set(e.pointerId, [e.clientX, e.clientY]);
  if (pinch && P.size === 2) { const [a, b] = [...P.values()]; zoom(pinch.d / Math.max(20, Geo.dist(a, b)), pinch.v, pinch.c, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]); return; }
  if (!drag) return;
  if (!drag.moved && Geo.dist([e.clientX, e.clientY], drag.c) < 6) return;
  drag.moved = true;
  if (drag.id) { const p = at(e); moveTo(find(drag.id), [p[0] - drag.s[0], p[1] - drag.s[1]]); reshape(); }
  else { const r = svg.getBoundingClientRect(), k = drag.view.w / r.width; view.x = drag.view.x - (e.clientX - drag.c[0]) * k; view.y = drag.view.y - (e.clientY - drag.c[1]) * k; paint(); }
});
function up(e) {
  if (!P.delete(e.pointerId)) return;
  if (pinch) { if (!P.size) pinch = null; return; }
  const d = drag; drag = null; if (!d) return;
  if (e.type === 'pointercancel') { if (d.id) { m = JSON.parse(before); reshape(); } return; }
  if (d.id && (d.moved || d.on)) { commit(); side(); return; }
  if (d.moved) return;
  if (mode === 'walk') { if (route.length === 2) { route = []; trips = null; } route.push(d.s); if (route.length === 2) walkIt(); side(); paint(); return; }
  if (!ready) return;
  // the same tap again lets go; pins win over what they stand on
  const pin = m.pins.map(p => [Geo.dist([p.x, p.y], d.s), p]).filter(q => q[0] < 22 * view.w / svg.getBoundingClientRect().width).sort((a, b) => a[0] - b[0])[0];
  const id = pin ? pin[1].id : d.hit; sel = id === sel ? null : id || null; vtx = -1; side(); panel.scrollTop = 0; paint();
}
svg.addEventListener('pointerup', up); svg.addEventListener('pointercancel', up);
function zoom(k, v, c, scr) {
  const r = svg.getBoundingClientRect(), w = Math.max(40, Math.min(m.size[0] * 3, v.w * k)), g = w / r.width;
  view = { w, h: r.height * g, x: c[0] - (scr[0] - r.left) * g, y: c[1] - (scr[1] - r.top) * g }; paint();
}
svg.addEventListener('wheel', e => { e.preventDefault(); zoom(Math.exp(Math.max(-60, Math.min(60, e.deltaY)) * .004), { ...view }, at(e), [e.clientX, e.clientY]); }, { passive: false });

panel.addEventListener('click', e => {
  const b = e.target.closest('[data-do]'); if (!b) return; const o = sel && find(sel), k = b.dataset.do;
  if (k === 'done') { sel = null; vtx = -1; side(); paint(); }
  if (k === 'cut' && o && vtx >= 0) { begin(); o.pts.splice(vtx, 1); vtx = -1; commit(); side(); }
  if (k === 'del' && o) { begin(); for (const a of ['shapes', 'ways', 'pins']) m[a] = m[a].filter(q => q !== o); sel = null; vtx = -1; commit(); side(); hint(o.name + ' deleted. Undo brings it back.'); }
  if (k === 'add') { panel.innerHTML = `<h2>Add something</h2><p>It lands in the middle of what you're looking at.</p><div class="row">${Object.entries(NEWN).map(([a, t]) => `<button data-do="new" data-k="${a}">${t}</button>`).join('')}</div><div class="row"><button data-do="done">Back</button></div>`; panel.scrollTop = 0; }
  if (k === 'new') { begin(); const n = NEW[b.dataset.k]([view.x + view.w / 2, view.y + view.h / 2]); n.id = 'n' + Date.now().toString(36); if (n.pts) n.pts = n.pts.map(round); (n.layer ? m.shapes : n.pts ? m.ways : m.pins).push(n); sel = n.id; commit(); side(); }
  if (k === 'versions') versions();
  if (k === 'keep') { const n = $('v-name').value.trim() || 'Version of ' + new Date().toLocaleString([], { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' }); keep(n, now()).then(versions); }
  if (k === 'orig') { swap(JSON.stringify(seed)); hint('Back to the first draft. Undo brings yours back.'); }
  if (k === 'open' && db) db.doc('versions/' + b.dataset.v).get().then(s => { const v = s.exists && s.data(); if (v && good(v.json)) { swap(v.json); hint('Opened "' + v.name + '". Undo goes back.'); } else hint('That version could not be opened.'); }).catch(() => hint('That version could not be opened.'));
});
const field = (e, done) => {
  const o = sel && find(sel), k = e.target.id.slice(2); if (!o || !e.target.id.startsWith('f-')) return;
  let v = e.target.value; if (e.target.type === 'range') { v = N(v); $(e.target.id + 'o').textContent = v + e.target.dataset.u; }
  if (k === 'name') { v = v.trim() || o.name; if (!done) return; }
  if (k === 'houses') v /= 100; if (k === 'smooth') v = !!v;
  if (now() === before || !before) begin(); o[k] = v; if (done) { commit(); if (['name', 'kind'].includes(k)) side(); } else reshape();
};
panel.addEventListener('input', e => e.target.type === 'range' && field(e)); panel.addEventListener('change', e => field(e, true));

function set(t) { tide = t; document.querySelectorAll('#tide button').forEach(b => b.setAttribute('aria-pressed', b.dataset.t === t)); if (m) { measure(); } }
document.querySelectorAll('#tide button').forEach(b => b.onclick = () => set(b.dataset.t));
$('freed').onclick = () => { freed = !freed; $('freed').setAttribute('aria-pressed', freed); if (m) measure(); };
$('walk').onclick = () => { if (!m) return; mode = mode ? '' : 'walk'; route = []; trips = null; sel = null; vtx = -1; $('walk').setAttribute('aria-pressed', !!mode); hint(mode ? 'Tap a start, then an end.' : ''); side(); paint(); };
$('fit').onclick = () => { if (m) { fit(); paint(); } };
addEventListener('keydown', e => {
  if (/INPUT|SELECT/.test(e.target.tagName)) return;
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z') { e.preventDefault(); e.shiftKey ? back(redo, undo) : back(undo, redo); }
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'y') { e.preventDefault(); back(redo, undo); }
  if (e.key === 'Escape') { sel = null; vtx = -1; side(); paint(); }
});
let lastW = 0; const ro = new ResizeObserver(() => { const w = svg.getBoundingClientRect().width; if (m && view) { if (Math.abs(w - lastW) > 1) fit(); else { const r = svg.getBoundingClientRect(); view.h = r.height * view.w / r.width; } paint(); } lastW = w; }); ro.observe(svg);
window.townMap = { get map() { return m; }, get times() { return times; }, get sel() { return sel; }, get houses() { return hs; }, get view() { return view; }, get trips() { return trips; } };
start();
}
