// The map's geometry, with no page in it: curves, houses, walks and warnings. Metres; x east, y south.
const Geo = (() => {
  const RUN = 6.9; // Pip's running speed, m/s
  const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);

  /** Catmull-Rom through the points: 8 samples a stretch, so a sample's index says where along the shape it is. */
  function curve(p, closed, smooth = true) {
    const m = p.length, n = 8, out = [];
    for (let i = 0; i < (closed ? m : m - 1); i++) {
      const b = p[i], c = p[(i + 1) % m];
      const a = closed || i ? p[(i - 1 + m) % m] : b, d = closed || i + 2 < m ? p[(i + 2) % m] : c;
      for (let k = 0; k < n; k++) {
        const t = k / n;
        out.push([0, 1].map(j => smooth && m > 2
          ? .5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t)
          : b[j] + (c[j] - b[j]) * t));
      }
    }
    if (!closed) out.push(p[m - 1].slice());
    return out;
  }
  const line = o => curve(o.pts, !!o.layer, o.layer ? o.smooth : true);
  const path = o => 'M' + line(o).map(q => q[0].toFixed(1) + ' ' + q[1].toFixed(1)).join('L') + (o.layer ? 'Z' : '');
  function inside(p, poly) {
    let r = false;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      const a = poly[i], b = poly[j];
      if ((a[1] > p[1]) !== (b[1] > p[1]) && p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]) r = !r;
    }
    return r;
  }
  const length = l => l.reduce((s, q, i) => i ? s + dist(q, l[i - 1]) : 0, 0);

  /** Paints shapes into a bitmap, k cells a metre. */
  function bitmap(m, k, paint) {
    const c = document.createElement('canvas');
    c.width = m.size[0] * k; c.height = m.size[1] * k;
    const g = c.getContext('2d', { willReadFrequently: true });
    g.scale(k, k); g.lineCap = g.lineJoin = 'round';
    paint(g);
    const d = g.getImageData(0, 0, c.width, c.height).data, out = new Uint8Array(c.width * c.height);
    for (let i = 0; i < out.length; i++) out[i] = d[i * 4 + 3] > 127 ? 1 : 0;
    return { w: c.width, h: c.height, k, a: out };
  }
  const fill = (g, o) => g.fill(new Path2D(path(o)));
  const stroke = (g, o, w) => { g.lineWidth = w; g.stroke(new Path2D(path(o))); };
  const walkway = w => w.kind !== 'creek' && w.kind !== 'ferry';
  const open = (w, tide, freed) => walkway(w) && (!w.tide || w.tide === tide || (w.tide === 'freed' && freed));

  function rng(str) { // the same way always gets the same houses, so the rest of town holds still while one street moves
    let h = 2166136261;
    for (const c of str) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
    return () => { h = Math.imul(h ^ (h >>> 15), 2246822507) + 0x6D2B79F5 | 0; return ((h ^ (h >>> 13)) >>> 0) / 4294967296; };
  }
  const corners = (x, y, w, d, a) => [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([i, j]) =>
    [x + Math.cos(a) * i * w / 2 - Math.sin(a) * j * d / 2, y + Math.sin(a) * i * w / 2 + Math.cos(a) * j * d / 2]);

  /** Houses along both sides of every way and round every space, on land, clear of paths and each other. */
  function houses(m) {
    const K = 2;
    const b = bitmap(m, K, g => {
      for (const s of m.shapes) if (['water', 'space', 'pond', 'cliff'].includes(s.layer)) fill(g, s);
      g.globalCompositeOperation = 'source-over';
      for (const w of m.ways) stroke(g, w, w.w + .6);
      for (const p of m.pins) if (p.kind === 'building') g.fill(new Path2D('M' + corners(p.x, p.y, p.w + 1, p.d + 1, p.a * Math.PI / 180).join('L') + 'Z'));
    });
    const hit = (x, y, w, d, a, mark) => {
      for (let u = -w / 2; u <= w / 2 + .01; u += .45) for (let v = -d / 2; v <= d / 2 + .01; v += .45) {
        const px = (x + Math.cos(a) * u - Math.sin(a) * v) * K | 0, py = (y + Math.sin(a) * u + Math.cos(a) * v) * K | 0;
        if (px < 0 || py < 0 || px >= b.w || py >= b.h) return true;
        if (mark) b.a[py * b.w + px] = 1; else if (b.a[py * b.w + px]) return true;
      }
      return false;
    };
    const out = [];
    for (const o of [...m.ways, ...m.shapes.filter(s => s.layer === 'space')]) {
      const dens = o.houses ?? (o.layer ? .5 : 0);
      if (!dens) continue;
      const l = line(o); if (o.layer) l.push(l[0]);
      const at = [0]; for (let i = 1; i < l.length; i++) at.push(at[i - 1] + dist(l[i], l[i - 1]));
      const L = at[at.length - 1];
      const pt = s => { let i = 1; while (i < at.length - 1 && at[i] < s) i++; const t = (s - at[i - 1]) / (at[i] - at[i - 1] || 1); return [l[i - 1][0] + (l[i][0] - l[i - 1][0]) * t, l[i - 1][1] + (l[i][1] - l[i - 1][1]) * t]; };
      for (const side of o.side ? [o.side] : [1, -1]) { // `side`: houses on one side of it only
        const R = rng(o.id + side);
        for (let s = 1 + R() * 3; s < L - 2;) {
          const w = 6 + R() * 4, d = 6 + R() * 2.5, gap = [.6, .6, .8, 1.2, 4][R() * 5 | 0], keep = R() < dens, off0 = .5 + R() * 1.3, tw = (R() - .5) * .17;
          if (keep) {
            const p = pt(s), q = pt(Math.min(s + w, L)), c = pt(Math.min(s + w / 2, L)), a = Math.atan2(q[1] - p[1], q[0] - p[0]);
            const off = ((o.w || 0) / 2 + d / 2 + off0) * side, x = c[0] - Math.sin(a) * off, y = c[1] + Math.cos(a) * off;
            if (!hit(x, y, w + .7, d + .7, a + tw)) { hit(x, y, w, d, a + tw, true); out.push(corners(x, y, w, d, a + tw)); }
          }
          s += w + gap;
        }
      }
    }
    return out;
  }

  /** What is walkable, flat. A raised way passes over the rest, so it is a link between its two ends instead. */
  const ground = (m, tide, freed) => Object.assign(bitmap(m, 1, g => {
    for (const s of m.shapes) if (s.layer === 'space') fill(g, s);
    for (const w of m.ways) if (open(w, tide, freed) && !w.up) stroke(g, w, w.w);
  }), { over: m.ways.filter(w => w.up && open(w, tide, freed)).map(line) });

  /** Every walk from one spot, over what is walkable: distances and the way back. */
  function walks(b, from) {
    const { w, h, a } = b, N = w * h, D = new Float32Array(N).fill(Infinity), prev = new Int32Array(N).fill(-1);
    const near = p => { let best = -1, bd = 64; const X = Math.round(p[0]), Y = Math.round(p[1]);
      for (let y = Math.max(0, Y - 8); y < Math.min(h, Y + 9); y++) for (let x = Math.max(0, X - 8); x < Math.min(w, X + 9); x++) {
        const d = (x - p[0]) ** 2 + (y - p[1]) ** 2; if (a[y * w + x] && d < bd) { bd = d; best = y * w + x; } } return best; };
    const s = near(from);
    // buckets a tenth of a metre wide: quicker than a heap, and near enough for seconds
    const B = [];
    const put = (i, d) => { const k = d * 10 | 0; (B[k] || (B[k] = [])).push(i); };
    const links = (b.over || []).flatMap(l => { const p = near(l[0]), q = near(l[l.length - 1]), n = length(l); return p < 0 || q < 0 ? [] : [[p, q, n, l], [q, p, n, l.slice().reverse()]]; });
    if (s >= 0) { D[s] = 0; put(s, 0); }
    for (let k = 0; k < B.length; k++) for (let q = 0; B[k] && q < B[k].length; q++) {
      const i = B[k][q]; if ((D[i] * 10 | 0) < k) continue;
      for (const [p, j, n] of links) if (p === i && D[i] + n < D[j] - 1e-4) { D[j] = D[i] + n; prev[j] = i; put(j, D[j]); }
      const x = i % w, y = i / w | 0;
      for (let dy = -1; dy < 2; dy++) for (let dx = -1; dx < 2; dx++) {
        const X = x + dx, Y = y + dy; if ((!dx && !dy) || X < 0 || Y < 0 || X >= w || Y >= h) continue;
        const j = Y * w + X; if (!a[j]) continue;
        const d = D[i] + (dx && dy ? 1.41421 : 1); if (d < D[j] - 1e-4) { D[j] = d; prev[j] = i; put(j, d); }
      }
    }
    const clear = (p, q) => { const n = Math.ceil(dist(p, q) * 2); for (let i = 1; i < n; i++) { const t = i / n; if (!a[Math.round(p[1] + (q[1] - p[1]) * t) * w + Math.round(p[0] + (q[0] - p[0]) * t)]) return false; } return true; };
    return { to(p) { // the walk to p, with the grid's corners pulled straight; null if there is none
      let i = near(p); if (s < 0 || i < 0 || D[i] === Infinity) return null;
      const o = [], pull = c => { // a stretch on the flat
        o.push(c[0]); let u = 0;
        while (u < c.length - 1) { let v = u + 1; for (let st = 32; st; st >>= 1) while (v + st < c.length && clear(c[u], c[v + st])) v += st; o.push(c[v]); u = v; }
      };
      let c = [];
      for (; i >= 0; i = prev[i]) {
        c.push([i % w, i / w | 0]);
        const k = links.find(k => k[1] === i && k[0] === prev[i] && Math.abs(D[i] - D[k[0]] - k[2]) < .01);
        if (k) { pull(c); o.push(...k[3].slice().reverse()); c = []; }
      }
      pull(c); o.reverse(); return { pts: o, m: length(o), s: length(o) / RUN };
    } };
  }

  /** Ends of other ways, and exits, that sit on a shape: they follow it when it is pulled about. */
  function attached(m, o) {
    const l = line(o), out = [], r = o.layer ? 0 : o.w / 2 + 2.5;
    const test = (q, set) => {
      let bi = 0; l.forEach((c, i) => { if (dist(c, q) < dist(l[bi], q)) bi = i; });
      if (o.layer ? inside(q, l) : dist(l[bi], q) <= r) out.push({ i: bi, off: [q[0] - l[bi][0], q[1] - l[bi][1]], set });
    };
    if (o.layer && o.layer !== 'space') return out;
    for (const w of m.ways) if (w !== o && w.kind !== 'creek') for (const e of [0, w.pts.length - 1]) test(w.pts[e], q => w.pts[e] = q);
    if (!o.layer) for (const p of m.pins) if (p.kind === 'exit') test([p.x, p.y], q => { p.x = q[0]; p.y = q[1]; });
    return out;
  }

  /** What makes a town dull or broken. Notes, never a block. */
  function warnings(m, times) {
    const out = [], ws = m.ways.filter(walkway);
    for (const [n, t] of times) if (!t) out.push(`${n} can't be reached from the road in just now.`);
    for (const w of ws) {
      const l = line(w), L = length(l), J = [0, l.length - 1];
      let run = 0, worst = 0;
      const dir = i => Math.atan2(l[i][1] - l[i - 1][1], l[i][0] - l[i - 1][0]);
      let start = 1;
      for (let i = 2; i < l.length; i++) {
        let da = Math.abs(dir(i) - dir(start)); if (da > Math.PI) da = 2 * Math.PI - da;
        if (da < .1) run += dist(l[i], l[i - 1]); else { run = 0; start = i; }
        worst = Math.max(worst, run);
      }
      if (worst > 40) out.push(`${w.name} runs dead straight for ${Math.round(worst)} m.`);
      l.forEach((c, i) => { if (ws.some(v => v !== w && ((dist(c, v.pts[0]) < w.w / 2 + 2.5) || (dist(c, v.pts[v.pts.length - 1]) < w.w / 2 + 2.5)))) J.push(i); });
      J.sort((a, b) => a - b);
      let gap = 0; for (let i = 1; i < J.length; i++) gap = Math.max(gap, length(l.slice(J[i - 1], J[i] + 1)));
      if (gap / RUN > 15) out.push(`${w.name} goes ${Math.round(gap / RUN)} seconds with nowhere to turn off.`);
    }
    for (const s of m.shapes.filter(x => x.layer === 'space')) {
      const l = line(s), c = [0, 1].map(j => l.reduce((t, q) => t + q[j], 0) / l.length), A = [];
      for (const w of ws) { const n = w.pts.length; for (const [e, f] of [[0, 1], [n - 1, n - 2]]) if (inside(w.pts[e], l) || l.some(q => dist(q, w.pts[e]) < 3)) A.push(Math.atan2(w.pts[f][1] - c[1], w.pts[f][0] - c[0])); }
      if (A.length < 4) continue;
      A.sort((a, b) => a - b); const g = A.map((a, i) => (i ? a - A[i - 1] : a + 2 * Math.PI - A[A.length - 1]) * A.length / (2 * Math.PI));
      if (Math.max(...g) < 1.45) out.push(`The roads out of ${s.name} are spaced evenly, like Wickwater's.`);
    }
    return out;
  }
  return { RUN, dist, curve, line, path, inside, length, houses, ground, walks, attached, warnings, corners, walkway, open };
})();
