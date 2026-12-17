/* Overworld layout: the data model, default layout, road baking, landmark rolling and checks for the 3D overworld.
   Source of truth for `tools/map_board/specs/overworld.json` (format: docs/recipes/overworld-json.md). No dependencies, runs in
   the browser (board.html embeds a copy between the OVERWORLD-LIB markers) and in Node:
     node tools/map_board/overworld.js gen   [out.json]   write the default layout (default specs/overworld.json)
     node tools/map_board/overworld.js check [file.json]  check a file (default specs/overworld.json); exit 1 on problems
     node tools/map_board/overworld.js roll  <stretch> [file.json]   reroll a stretch's unpinned landmarks in place
     node tools/map_board/overworld.js embed             copy this file and overworld_view.html into board.html (embed-check compares) */
(function (root) {
  "use strict";
  const FORMAT = "pip-overworld-v1";
  const r1 = n => Math.round(n * 10) / 10;
  const hash = s => { let h = 2166136261; for (const c of String(s)) { h ^= c.charCodeAt(0); h = Math.imul(h, 16777619); } return h >>> 0; };
  const rng = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
  const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
  const clone = o => JSON.parse(JSON.stringify(o));

  /* compass degrees (0 north = -z, 90 east = +x) to a unit vector [x, z] */
  const dirOf = a => [Math.sin(a * Math.PI / 180), -Math.cos(a * Math.PI / 180)];

  function inPoly(p, poly) {
    let ins = false;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      const a = poly[i], b = poly[j];
      if ((a[1] > p[1]) !== (b[1] > p[1]) && p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]) ins = !ins;
    }
    return ins;
  }
  /* distance from a point to the nearest edge of a closed polygon */
  function edgeDist(p, poly) {
    let best = 1e9;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      const a = poly[j], b = poly[i], dx = b[0] - a[0], dz = b[1] - a[1], l2 = dx * dx + dz * dz || 1;
      const t = clamp(((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / l2, 0, 1);
      best = Math.min(best, Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dz));
    }
    return best;
  }
  const onLand = (doc, p) => inPoly(p, doc.land.outline) && !(doc.land.water || []).some(w => inPoly(p, w.poly));

  /* ---------- things by id ---------- */
  const regionOf = (doc, id) => doc.regions.find(r => r.id === id);
  const regionByChain = (doc, c) => doc.regions.find(r => r.chain === c);
  const chokeOf = (doc, id) => doc.chokepoints.find(c => c.id === id);
  const stretchOf = (doc, id) => doc.stretches.find(s => s.id === id);
  /* where a region's gate stands: on its ring, at the compass angle */
  function gatePos(reg, gate) { const d = dirOf(reg.gates[gate]); return [r1(reg.p[0] + d[0] * reg.radius), r1(reg.p[1] + d[1] * reg.radius)]; }

  /* ---------- roads: centripetal Catmull-Rom through the control points, resampled every `step` metres ---------- */
  function crSegment(P0, P1, P2, P3, n) {
    const tj = (ti, a, b) => ti + Math.pow(Math.max(dist(a, b), 1e-6), 0.5);
    const t0 = 0, t1 = tj(t0, P0, P1), t2 = tj(t1, P1, P2), t3 = tj(t2, P2, P3), out = [];
    const mix = (A, B, ta, tb, t) => { const w = (t - ta) / (tb - ta); return [A[0] * (1 - w) + B[0] * w, A[1] * (1 - w) + B[1] * w]; };
    for (let i = 0; i < n; i++) {
      const t = t1 + (t2 - t1) * i / n;
      const A1 = mix(P0, P1, t0, t1, t), A2 = mix(P1, P2, t1, t2, t), A3 = mix(P2, P3, t2, t3, t);
      const B1 = mix(A1, A2, t0, t2, t), B2 = mix(A2, A3, t1, t3, t);
      out.push(mix(B1, B2, t1, t2, t));
    }
    return out;
  }
  function curve(ctrl, outA, outB, step) {
    // phantom end points continue the way the road leaves and arrives
    const first = [ctrl[0][0] - outA[0] * 30, ctrl[0][1] - outA[1] * 30], last = [ctrl[ctrl.length - 1][0] - outB[0] * 30, ctrl[ctrl.length - 1][1] - outB[1] * 30];
    const P = [first, ...ctrl, last], dense = [];
    for (let i = 1; i < P.length - 2; i++) dense.push(...crSegment(P[i - 1], P[i], P[i + 1], P[i + 2], Math.max(4, Math.ceil(dist(P[i], P[i + 1]) / 2))));
    dense.push(ctrl[ctrl.length - 1]);
    // resample by arc length
    const out = [dense[0]]; let carry = 0, prev = dense[0];
    for (let i = 1; i < dense.length; i++) {
      let a = prev; const b = dense[i]; let seg = dist(a, b);
      while (carry + seg >= step) {
        const t = (step - carry) / seg, q = [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
        out.push(q); a = q; seg = dist(a, b); carry = 0;
      }
      carry += seg; prev = b;
    }
    const end = dense[dense.length - 1];
    if (dist(out[out.length - 1], end) > 0.5) out.push(end); else out[out.length - 1] = end;
    return out;
  }
  /* the stretch's control points: gate out, its nodes, gate in */
  function stretchCtrl(doc, st) {
    const a = regionOf(doc, st.from.region), b = regionOf(doc, st.to.region);
    const nodes = (st.path || []).map(n => n.ref ? chokeOf(doc, n.ref).p : n.p);
    return { ctrl: [gatePos(a, st.from.gate), ...nodes, gatePos(b, st.to.gate)], outA: dirOf(a.gates[st.from.gate]), outB: dirOf(b.gates[st.to.gate]) };
  }
  const STEP = 8, FALL = 70;
  /* rebuild everything derived: gate positions, chain, baked roads (with the walkable half width at each point) */
  function bake(doc) {
    doc.regions.forEach(r => { r.gatePos = { main: gatePos(r, "main"), second: gatePos(r, "second") }; });
    doc.chain = [];
    const roads = [], used = new Set();
    doc.stretches.forEach(st => {
      const { ctrl, outA, outB } = stretchCtrl(doc, st);
      const pts = curve(ctrl, outA, outB, STEP);
      const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + dist(pts[i - 1], pts[i]));
      const dips = (st.path || []).filter(n => n.ref).map(n => {
        const c = chokeOf(doc, n.ref); let bi = 0, bd = 1e9;
        pts.forEach((q, i) => { const d = dist(q, c.p); if (d < bd) { bd = d; bi = i; } });
        return { s: cum[bi], half: c.half };
      });
      const half = pts.map((q, i) => {
        let w = st.band;
        dips.forEach(d => { w = Math.min(w, d.half + (st.band - d.half) * smooth(0, FALL, Math.abs(cum[i] - d.s))); });
        return r1(w);
      });
      used.add(st.from.region + "." + st.from.gate); used.add(st.to.region + "." + st.to.gate);
      roads.push({ id: "road_" + st.id, kind: "route", stretch: st.id, from: st.from.region + "." + st.from.gate, to: st.to.region + "." + st.to.gate, len: r1(cum[cum.length - 1]), pts: pts.map(q => [r1(q[0]), r1(q[1])]), half });
    });
    // a region's gate that no stretch uses gets a short road to nowhere
    doc.regions.forEach(r => ["main", "second"].forEach(g => {
      if (used.has(r.id + "." + g)) return;
      const d = dirOf(r.gates[g]), a = gatePos(r, g), n = Math.max(2, Math.round((r.spurLength || 60) / STEP)), pts = [];
      for (let i = 0; i <= n; i++) pts.push([r1(a[0] + d[0] * STEP * i), r1(a[1] + d[1] * STEP * i)]);
      roads.push({ id: "spur_" + r.id + "_" + g, kind: "spur", region: r.id, gate: g, len: r1(n * STEP), pts });
    }));
    doc.roads = roads;
    // the story order Playthrough uses: region, then its stretch's chokepoints, then the next region
    doc.stretches.forEach((st, i) => {
      if (!i) doc.chain.push(regionOf(doc, st.from.region).chain);
      (st.path || []).forEach(n => { if (n.ref) doc.chain.push(n.ref); });
      doc.chain.push(regionOf(doc, st.to.region).chain);
    });
    return doc;
  }

  /* ---------- biomes: weight = (1 - d/r)^2 within r, normalised; nothing in range, nearest by d/r wins ---------- */
  function biomeWeights(doc, p) {
    const w = doc.biomes.map(b => { const d = dist(p, b.p) / b.r; return { id: b.id, w: d < 1 ? (1 - d) * (1 - d) : 0, d }; });
    const sum = w.reduce((a, b) => a + b.w, 0);
    if (sum <= 0) { const n = w.reduce((a, b) => (b.d < a.d ? b : a)); return { [n.id]: 1 }; }
    const out = {}; w.forEach(b => { if (b.w > 0) out[b.id] = b.w / sum; }); return out;
  }
  function biomeAt(doc, p) { const w = biomeWeights(doc, p); return Object.keys(w).reduce((a, b) => (w[b] > w[a] ? b : a)); }

  /* nearest point on a baked road: { i, t, p, d, s, half } */
  function onRoad(road, p) {
    let best = { d: 1e9 }, s = 0;
    for (let i = 0; i < road.pts.length - 1; i++) {
      const a = road.pts[i], b = road.pts[i + 1], dx = b[0] - a[0], dz = b[1] - a[1], l = Math.hypot(dx, dz) || 1, t = clamp(((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / (l * l), 0, 1);
      const q = [a[0] + dx * t, a[1] + dz * t], d = dist(p, q);
      if (d < best.d) best = { i, t, p: q, d, s: s + l * t, half: road.half ? road.half[i] * (1 - t) + road.half[i + 1] * t : 0 };
      s += l;
    }
    return best;
  }
  function roadAt(road, s) {
    let acc = 0;
    for (let i = 0; i < road.pts.length - 1; i++) {
      const a = road.pts[i], b = road.pts[i + 1], l = dist(a, b);
      if (acc + l >= s || i === road.pts.length - 2) {
        const t = clamp((s - acc) / (l || 1), 0, 1), dx = (b[0] - a[0]) / (l || 1), dz = (b[1] - a[1]) / (l || 1);
        return { p: [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t], n: [-dz, dx], half: road.half[i] * (1 - t) + road.half[i + 1] * t };
      }
      acc += l;
    }
  }

  /* ---------- landmarks: rolled from rules and a seed, pinned ones stay ---------- */
  const DEFAULT_RULES = [
    { kind: "windmill",  biomes: ["wickwater_meadow", "tendwell_fields"],                       perStretch: { A: 1, B: 1, C: 0 }, roadMin: 40, roadMax: 140, spacing: 110, scale: [1, 1.2] },
    { kind: "rock_arch", biomes: ["terraces", "swirl_meadow", "lowmere_slate", "marsh_flats"],  perStretch: { A: 0, B: 1, C: 1 }, roadMin: 30, roadMax: 160, spacing: 100, scale: [1, 1.5] },
    { kind: "ruin",      biomes: ["tidesend_bayou", "marsh_flats", "swirl_meadow", "lowmere_slate"], perStretch: { A: 1, B: 1, C: 2 }, roadMin: 25, roadMax: 130, spacing: 90, scale: [0.9, 1.3] },
    { kind: "lone_tree", biomes: [],                                                            perStretch: { A: 3, B: 3, C: 3 }, roadMin: 15, roadMax: 120, spacing: 45, scale: [1.2, 2] },
    { kind: "shrine",    biomes: ["wickwater_meadow", "terraces", "tendwell_fields"],           perStretch: { A: 1, B: 1, C: 0 }, roadMin: 20, roadMax: 90, spacing: 70, scale: [0.9, 1.1] },
    { kind: "signpost",  biomes: [],                                                            perStretch: { A: 2, B: 2, C: 2 }, roadMin: 4,  roadMax: 10, spacing: 60, scale: [1, 1] },
  ];
  /* Rolls stretch `sid`: drops its unpinned landmarks and places new ones from hash(seed, stretch, roll). `bump` moves to the
     next roll first (a reroll); without it the same roll gives the same layout again. Returns { placed, short: [kinds that
     found fewer spots than asked] }. */
  function roll(doc, sid, bump) {
    const st = stretchOf(doc, sid), road = doc.roads.find(r => r.id === "road_" + sid);
    if (bump) st.roll = (st.roll || 0) + 1;
    doc.landmarks = (doc.landmarks || []).filter(l => l.stretch !== sid || l.pinned);
    const R = rng(hash(doc.seed + "|" + sid + "|" + (st.roll || 0)));
    const taken = new Set(doc.landmarks.map(l => l.id)), short = []; let placed = 0;
    const len = road.len;
    doc.rules.forEach(rule => {
      const want = (rule.perStretch[sid] || 0) - doc.landmarks.filter(l => l.stretch === sid && l.kind === rule.kind && l.pinned).length;
      let got = 0;
      for (let tries = 0; got < want && tries < 80 * Math.max(1, want); tries++) {
        const rd = roadAt(road, R() * len), side = R() < .5 ? -1 : 1, hi = Math.min(rule.roadMax, rd.half - 4);
        if (hi < rule.roadMin) continue;
        const d = rule.roadMin + R() * (hi - rule.roadMin), p = [rd.p[0] + rd.n[0] * side * d, rd.p[1] + rd.n[1] * side * d];
        const yaw = Math.round(R() * 360), sc = rule.scale[0] + R() * (rule.scale[1] - rule.scale[0]);
        if (!okSpot(doc, p, rule)) continue;
        let k = 1; while (taken.has(rule.kind + "_" + sid + (st.roll || 0) + "_" + k)) k++;
        const id = rule.kind + "_" + sid + (st.roll || 0) + "_" + k; taken.add(id);
        doc.landmarks.push({ id, kind: rule.kind, p: [r1(p[0]), r1(p[1])], yaw, scale: Math.round(sc * 100) / 100, stretch: sid, pinned: false });
        got++; placed++;
      }
      if (got < want) short.push(rule.kind);
    });
    return { placed, short };
  }
  function okSpot(doc, p, rule) {
    if (!onLand(doc, p) || edgeDist(p, doc.land.outline) < 12) return false;
    if ((doc.land.water || []).some(w => edgeDist(p, w.poly) < 8)) return false;
    if (rule.biomes.length && !rule.biomes.includes(biomeAt(doc, p))) return false;
    if (doc.regions.some(r => dist(p, r.p) < r.radius + 35)) return false;
    if (doc.chokepoints.some(c => dist(p, c.p) < 25)) return false;
    if ((doc.sideSpots || []).some(s => dist(p, s.p) < 25)) return false;
    return !doc.landmarks.some(l => dist(p, l.p) < (l.kind === rule.kind ? rule.spacing : 30));
  }
  function rollAll(doc, bump) { const out = {}; doc.stretches.forEach(s => { out[s.id] = roll(doc, s.id, bump); }); return out; }

  /* ---------- the default layout ---------- */
  function defaults() {
    const doc = {
      format: FORMAT, seed: 11, units: "metres; x east, z south (Godot's z), origin at the land's centre, 0 degrees = north (-z), clockwise",
      land: {
        size: [1200, 800],
        outline: [[-580, -330], [-420, -385], [-200, -370], [0, -395], [220, -380], [420, -395], [590, -365], [595, -150], [570, 40], [590, 180], [520, 290], [480, 380], [300, 365], [100, 390], [-150, 380], [-350, 395], [-540, 350], [-595, 200], [-570, 60], [-595, -130]],
        water: [
          { id: "fork_pond_n", name: "Fork island, north water", poly: [[-305, 92], [-250, 88], [-232, 112], [-262, 138], [-305, 130]] },
          { id: "fork_pond_s", name: "Fork island, south water", poly: [[-325, 190], [-287, 192], [-272, 222], [-292, 255], [-337, 238]] },
          { id: "tidesend_flats", name: "Tidesend tide flats", poly: [[-20, 330], [60, 322], [150, 334], [235, 308], [270, 345], [200, 372], [90, 385], [-20, 372]] },
        ],
      },
      biomes: [
        { id: "wickwater_meadow", name: "Wickwater meadow", region: "wickwater", p: [-500, 200], r: 270, scatter: { trees: 6, grass: 90, rocks: 1, reeds: 0 } },
        { id: "marsh_flats", name: "Marsh and tide flats", region: "", p: [-280, 200], r: 210, scatter: { trees: 2, grass: 70, rocks: 1, reeds: 25 } },
        { id: "tidesend_bayou", name: "Tidesend bayou", region: "tidesend", p: [-70, 290], r: 260, scatter: { trees: 10, grass: 60, rocks: 1, reeds: 40 } },
        { id: "terraces", name: "Mud, then terraces", region: "", p: [80, 150], r: 230, scatter: { trees: 5, grass: 80, rocks: 4, reeds: 0 } },
        { id: "tendwell_fields", name: "Tendwell fields", region: "tendwell", p: [200, -60], r: 260, scatter: { trees: 7, grass: 100, rocks: 1, reeds: 0 } },
        { id: "swirl_meadow", name: "Swirl meadow", region: "", p: [360, -190], r: 210, scatter: { trees: 3, grass: 90, rocks: 2, reeds: 0 } },
        { id: "lowmere_slate", name: "Lowmere slate and smoke", region: "lowmere", p: [500, -280], r: 240, scatter: { trees: 2, grass: 30, rocks: 6, reeds: 8 } },
      ],
      regions: [
        { id: "wickwater", chain: "H1", name: "Wickwater", p: [-500, 230], radius: 28, gates: { main: 90, second: 300 }, spurLength: 50 },
        { id: "tidesend", chain: "H2", name: "Tidesend", p: [-70, 290], radius: 28, gates: { main: 270, second: 90 }, spurLength: 60 },
        { id: "tendwell", chain: "H3", name: "Tendwell", p: [200, -60], radius: 28, gates: { main: 225, second: 45 }, spurLength: 60 },
        { id: "lowmere", chain: "Lowmere", name: "Lowmere", p: [500, -280], radius: 22, gates: { main: 225, second: 45 }, spurLength: 60 },
      ],
      stretches: [
        { id: "A", name: "Wickwater to Tidesend", from: { region: "wickwater", gate: "main" }, to: { region: "tidesend", gate: "main" }, band: 120, scatterSeed: 1101, roll: 0,
          path: [{ ref: "A1" }, { p: [-335, 165] }, { ref: "A2" }, { p: [-228, 232] }, { ref: "A3" }, { ref: "A4" }] },
        { id: "B", name: "Tidesend to Tendwell", from: { region: "tidesend", gate: "second" }, to: { region: "tendwell", gate: "main" }, band: 120, scatterSeed: 1102, roll: 0,
          path: [{ ref: "B1" }, { p: [65, 235] }, { ref: "B2" }, { p: [72, 122] }, { ref: "B3" }, { p: [150, 40] }, { ref: "B4" }] },
        { id: "C", name: "Tendwell to Lowmere", from: { region: "tendwell", gate: "second" }, to: { region: "lowmere", gate: "main" }, band: 120, scatterSeed: 1103, roll: 0,
          path: [{ ref: "C1" }, { p: [292, -192] }, { ref: "C2" }, { p: [398, -196] }, { ref: "C3" }] },
      ],
      chokepoints: [
        { id: "A1", stretch: "A", name: "The map reveal", p: [-385, 215], half: 60 },
        { id: "A2", stretch: "A", name: "The turning signpost", p: [-275, 160], half: 14 },
        { id: "A3", stretch: "A", name: "The wrong lights", p: [-190, 258], half: 40 },
        { id: "A4", stretch: "A", name: "First sight of the stilts", p: [-130, 300], half: 50 },
        { id: "B1", stretch: "B", name: "The far sluice", p: [15, 265], half: 18 },
        { id: "B2", stretch: "B", name: "Mud to grass", p: [95, 175], half: 60 },
        { id: "B3", stretch: "B", name: "The sliding terraces", p: [110, 75], half: 20 },
        { id: "B4", stretch: "B", name: "The grey tunnel", p: [160, 3], half: 8 },
        { id: "C1", stretch: "C", name: "The road down", p: [250, -118], half: 24 },
        { id: "C2", stretch: "C", name: "The swirl meadow", p: [345, -222], half: 90 },
        { id: "C3", stretch: "C", name: "He's waiting", p: [448, -232], half: 30 },
      ],
      sideSpots: [],
      rules: clone(DEFAULT_RULES),
      landmarks: [],
    };
    bake(doc); rollAll(doc, false);
    return doc;
  }

  /* ---------- checks: what Godot may rely on ---------- */
  function validate(doc) {
    const bad = [], seen = {};
    const uniq = (what, list) => { const s = new Set(); list.forEach(x => { if (!x.id) bad.push(what + " without an id"); else if (s.has(x.id)) bad.push("duplicate " + what + " id " + x.id); s.add(x.id); }); };
    if (doc.format !== FORMAT) bad.push("format is " + doc.format + ", expected " + FORMAT);
    ["regions", "stretches", "chokepoints", "biomes", "rules"].forEach(k => { if (!Array.isArray(doc[k]) || !doc[k].length) bad.push("missing " + k); });
    if (bad.length) return bad;
    uniq("region", doc.regions); uniq("stretch", doc.stretches); uniq("chokepoint", doc.chokepoints); uniq("biome", doc.biomes); uniq("side spot", doc.sideSpots || []); uniq("landmark", doc.landmarks || []);
    const ptOk = p => Array.isArray(p) && p.length === 2 && p.every(Number.isFinite);
    const at = (what, id, p) => { if (!ptOk(p)) { bad.push(what + " " + id + " has no position"); return; } if (!onLand(doc, p)) bad.push(what + " " + id + " is not on land"); };
    if (!doc.land || !(doc.land.outline || []).length) return bad.concat("land has no outline");
    doc.land.outline.forEach((p, i) => { if (!ptOk(p)) bad.push("land outline point " + i + " is not [x, z]"); });
    (doc.land.water || []).forEach(w => w.poly.forEach((p, i) => { if (!inPoly(p, doc.land.outline)) bad.push("water " + w.id + " point " + i + " is outside the land"); }));
    doc.regions.forEach(r => { at("region", r.id, r.p); ["main", "second"].forEach(g => { if (!Number.isFinite(r.gates && r.gates[g])) bad.push("region " + r.id + " has no " + g + " gate angle"); }); });
    doc.chokepoints.forEach(c => { at("chokepoint", c.id, c.p); if (!stretchOf(doc, c.stretch)) bad.push("chokepoint " + c.id + " is in unknown stretch " + c.stretch); });
    (doc.sideSpots || []).forEach(s => at("side spot", s.id, s.p));
    doc.biomes.forEach(b => { if (!(b.r > 0)) bad.push("biome " + b.id + " has no radius"); });
    doc.stretches.forEach(st => {
      if (!regionOf(doc, st.from.region) || !regionOf(doc, st.to.region)) bad.push("stretch " + st.id + " has an unknown region");
      (st.path || []).forEach(n => { if (n.ref && !chokeOf(doc, n.ref)) bad.push("stretch " + st.id + " path names unknown chokepoint " + n.ref); else if (n.ref) seen[n.ref] = (seen[n.ref] || 0) + 1; });
    });
    doc.chokepoints.forEach(c => { if ((seen[c.id] || 0) !== 1) bad.push("chokepoint " + c.id + " must appear in exactly one stretch path (found " + (seen[c.id] || 0) + ")"); });
    (doc.landmarks || []).forEach(l => { at("landmark", l.id, l.p); if (!stretchOf(doc, l.stretch)) bad.push("landmark " + l.id + " is in unknown stretch " + l.stretch); if (!doc.rules.some(r => r.kind === l.kind)) bad.push("landmark " + l.id + " has kind " + l.kind + " with no rule"); });
    if (bad.length) return bad;
    // the baked roads must match what the control points give now
    const fresh = bake(clone(doc));
    if (JSON.stringify(fresh.roads) !== JSON.stringify(doc.roads)) bad.push("roads are stale: rebuild them (node tools/map_board/overworld.js gen, or export again from the board)");
    if (JSON.stringify(fresh.chain) !== JSON.stringify(doc.chain)) bad.push("chain is stale");
    fresh.roads.forEach(r => r.pts.forEach((q, i) => { if (!onLand(doc, q) && !bad.some(b => b.startsWith("road " + r.id))) bad.push("road " + r.id + " leaves the land or crosses water near " + q.join(", ") + " (point " + i + ")"); }));
    return bad;
  }

  const api = { FORMAT, defaults, bake, roll, rollAll, validate, biomeWeights, biomeAt, onRoad, roadAt, gatePos, dirOf, inPoly, edgeDist, onLand, dist, hash, rng, clone, DEFAULT_RULES, regionOf, chokeOf, stretchOf, STEP, FALL };
  if (typeof module !== "undefined" && module.exports) {
    module.exports = api;
    if (require.main === module) {
      const fs = require("fs"), path = require("path"), def = path.join(__dirname, "specs", "overworld.json");
      const [cmd, a, b] = process.argv.slice(2);
      if (cmd === "gen") { const out = a || def; fs.writeFileSync(out, JSON.stringify(defaults(), null, 1) + "\n"); console.log("wrote " + out); }
      else if (cmd === "check") { const f = a || def, doc = JSON.parse(fs.readFileSync(f, "utf8")), bad = validate(doc); bad.forEach(x => console.log("PROBLEM: " + x)); console.log(bad.length ? bad.length + " problem(s)" : "OK: " + doc.regions.length + " regions, " + doc.chokepoints.length + " chokepoints, " + (doc.sideSpots || []).length + " side spots, " + (doc.landmarks || []).length + " landmarks, " + doc.roads.length + " roads"); process.exit(bad.length ? 1 : 0); }
      else if (cmd === "roll") { const f = b || def, doc = JSON.parse(fs.readFileSync(f, "utf8")); const r = roll(doc, a, true); fs.writeFileSync(f, JSON.stringify(doc, null, 1) + "\n"); console.log("rolled " + a + ": " + r.placed + " placed" + (r.short.length ? ", short on " + r.short.join(", ") : "")); }
      else if (cmd === "embed" || cmd === "embed-check") {
        // board.html carries a copy of this file and overworld_view.html between the OVERWORLD markers
        const bf = path.join(__dirname, "board.html"), html = fs.readFileSync(bf, "utf8");
        const B = "<!-- OVERWORLD" + "-BEGIN -->", E = "<!-- OVERWORLD" + "-END -->", i = html.indexOf(B), j = html.indexOf(E);
        if (i < 0 || j < i) { console.log("board.html has no OVERWORLD markers"); process.exit(1); }
        const lib = fs.readFileSync(__filename, "utf8"), view = fs.readFileSync(path.join(__dirname, "overworld_view.html"), "utf8").replace(/^<!--[\s\S]*?-->\n/, "");
        const block = B + "\n<script>\n" + lib + "<" + "/script>\n" + view + E;
        if (cmd === "embed-check") { const same = html.slice(i, j + E.length) === block; console.log(same ? "OK: board.html matches overworld.js and overworld_view.html" : "STALE: run node tools/map_board/overworld.js embed"); process.exit(same ? 0 : 1); }
        fs.writeFileSync(bf, html.slice(0, i) + block + html.slice(j + E.length)); console.log("embedded into board.html");
      }
      else console.log("usage: overworld.js gen [out] | check [file] | roll <stretch> [file] | embed | embed-check");
    }
  } else root.OW = api;
})(typeof window !== "undefined" ? window : this);
