// The natural things a map has besides its big shapes: which houses give way to gravel, thickets and boulders, and the small scatter
// (0 stone, 1 tuft, 2 reed) laid thinly over open ground. Used by bake.js and drafts/bake_all.js; needs geo.js. The same map gives the same scatter.
const Wild = {
  has: m => m.shapes.some(s => s.layer === 'gravel' || s.layer === 'thicket') || m.pins.some(q => q.kind === 'boulder'),
  mid: c => [(c[0][0] + c[2][0]) / 2, (c[0][1] + c[2][1]) / 2],
  built(m) {
    if (!Wild.has(m)) return Geo.houses(m);
    return Geo.houses(m).filter(c => { const at = Wild.mid(c);
      return !m.shapes.some(s => (s.layer === 'gravel' || s.layer === 'thicket') && Geo.inside(at, Geo.line(s))) && !m.pins.some(q => q.kind === 'boulder' && Geo.dist([q.x, q.y], at) < q.r + 6); });
  },
  scatter(m, built) {
    const r = v => Math.round(v * 10) / 10;
    const free = (x, y, pad) => {
      for (const s of m.shapes) if (s.layer !== 'high' && !(s.layer === 'land' || (s.layer === 'mud' && m.id === 'sunken')) && Geo.inside([x, y], Geo.line(s))) return false;
      for (const w of m.ways) for (const q of Geo.line(w)) if (Geo.dist(q, [x, y]) < w.w / 2 + pad) return false;
      for (const q of m.pins) if (q.kind === 'building' && Geo.dist([q.x, q.y], [x, y]) < Math.hypot(q.w, q.d) / 2) return false;
      return true;
    };
    let seed = 7; const R = () => (seed = seed * 16807 % 2147483647) / 2147483647;
    const out = [];
    for (let i = 0; i < 900 && out.length < 110; i++) { const x = R() * m.size[0], y = R() * m.size[1];
      if (free(x, y, 2) && !built.some(c => Geo.dist(Wild.mid(c), [x, y]) < 7) && !out.some(q => Geo.dist(q, [x, y]) < 7)) out.push([r(x), r(y), i % 3]); }
    return out;
  },
};
