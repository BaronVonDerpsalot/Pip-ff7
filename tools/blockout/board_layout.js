/* Scene blockout layout + sketch renderer: the planning board's embedded copy as of 2026-12-14, including
   repeats (row/grid), stall ring, seed, and the new shapes (stilt, pillar, oak, arch, bridge, bench, lowwall, shopfront, barn).
   New role label: "deck" (bridge deck), colour #a98558. Extra COLORS entries over the older repo copy: block, door, bank, log, stalk, cap, stump, heap, deck.
   Camera supports spec.camera.yaw. Locked layouts and exports use the same boxes format: {role, shape(box|cyl|ellipse|gable), x, y, z, w, d, h, yaw}. */
(function (root) {
  "use strict";
  const DEG = Math.PI / 180;
  const hash = s => { let h = 2166136261; for (const c of String(s)) { h ^= c.charCodeAt(0); h = Math.imul(h, 16777619); } return h >>> 0; };
  const rng = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
  const r1 = n => Math.round(n * 100) / 100;
  const norm = a => ((a % 360) + 360) % 360;
  const dirOf = a => [Math.sin(a * DEG), -Math.cos(a * DEG)];
  const KINDS = {
    plaza:    { rx: 14,  rz: 14, ring: true,  cam: { dist: 44, pitch: 38 }, exitW: 4.5 },
    junction: { rx: 10,  rz: 10, ring: true,  cam: { dist: 34, pitch: 38 }, exitW: 4.2 },
    yard:     { rx: 9,   rz: 9,  ring: true,  cam: { dist: 32, pitch: 38 }, exitW: 4 },
    lane:     { rx: 6.5, rz: 15, ring: true,  cam: { dist: 40, pitch: 38 }, exitW: 4.2 },
    clearing: { rx: 11,  rz: 11, ring: false, cam: { dist: 34, pitch: 38 }, exitW: 5 },
  };
  const DEFAULT_PROPS = {
    plaza: "fountain, stall x6, tree x3, barrel x4, crate x3, lamp x2",
    junction: "tree x2, barrel x2, crate x2, lamp x1",
    yard: "tree x2, crate x2, barrel x2",
    lane: "stall x2, barrel x3, crate x2, lamp x2",
    clearing: "tree x6, bush x5, rock x3",
  };
  function autoKind(input) {
    const n = (input.exits || []).length;
    if (input.central && n >= 3) return "plaza";
    if (n >= 3) return "junction";
    if (n === 2) return "lane";
    return "yard";
  }
  function buildSpec(input) {
    const kind = (input.kind && input.kind !== "auto" && KINDS[input.kind]) ? input.kind : autoKind(input);
    const K = KINDS[kind], rand = rng(hash((input.seed ? input.id + "#" + input.seed : input.id) || input.name || "x"));
    const exits = (input.exits || []).map((e, i) => ({ id: e.to || ("exit" + i), to: e.to || null, toName: e.toName || "", angle: norm(e.angle), oneway: !!e.oneway, width: K.exitW }))
      .sort((a, b) => a.angle - b.angle);
    const rot = kind === "lane" && exits.length ? exits[0].angle : 0;
    const ground = { shape: "ellipse", rx: K.rx, rz: K.rz, rot };
    const m = dirOf(rot), pp = [-m[1], m[0]];
    const radius = a => { const d = dirOf(a), du = d[0] * m[0] + d[1] * m[1], dv = d[0] * pp[0] + d[1] * pp[1]; return 1 / Math.sqrt((du / K.rz) ** 2 + (dv / K.rx) ** 2); };
    const at = (a, dist) => { const d = dirOf(a); return [d[0] * dist, d[1] * dist]; };
    const boxes = [];
    const add = b => { boxes.push(Object.assign({ x: 0, y: 0, z: 0, yaw: 0, shape: "box" }, b)); };
    add({ role: "outer", shape: "box", x: 0, y: -0.08, z: -24, w: 170, d: 90, h: 0.08 });
    add({ role: "ground", shape: "ellipse", x: 0, y: -0.0, z: 0, w: K.rx * 2, d: K.rz * 2, h: 0.06, yaw: -rot + 0 });
    if (kind === "plaza") add({ role: "paving", shape: "cyl", x: 0, y: 0.06, z: 0, w: 13, d: 13, h: 0.07 });
    exits.forEach(e => {
      const L = 30, c = at(e.angle, L / 2 + 1);
      add({ role: "path", x: r1(c[0]), y: 0.06, z: r1(c[1]), w: e.width, d: L, h: 0.03, yaw: r1(180 - e.angle) });
    });
    if (K.ring) {
      const blocked = exits.map(e => { const r = radius(e.angle), ha = Math.atan((e.width / 2 + 1.3) / r) / DEG; return [e.angle - ha, e.angle + ha]; });
      const isBlocked = a => blocked.some(([lo, hi]) => { const x = norm(a - lo); return x <= hi - lo; });
      const arcs = []; let start = null;
      for (let a = 0; a <= 360; a++) {
        const free = a < 360 && !isBlocked(a);
        if (free && start === null) start = a;
        if (!free && start !== null) { arcs.push([start, a]); start = null; }
      }
      if (arcs.length > 1 && arcs[0][0] === 0 && arcs[arcs.length - 1][1] === 360) { const last = arcs.pop(); arcs[0][0] = last[0] - 360; }
      arcs.forEach(([a0, a1]) => {
        let len = 0; for (let a = a0; a < a1; a += 1) len += radius(a) * DEG;
        if (len < 2.6) return;
        const n = Math.max(1, Math.round(len / 4.8));
        for (let i = 0; i < n; i++) {
          const lo = a0 + (a1 - a0) * i / n, hi = a0 + (a1 - a0) * (i + 1) / n, ac = (lo + hi) / 2;
          const south = Math.abs(((norm(ac) - 180) + 540) % 360 - 180);
          const low = south < 52;
          const north = south > 125;
          const depth = low ? 0.9 : 3.6 + rand() * 1.2;
          const rr = radius(ac) + depth / 2 + 0.25;
          const p = at(ac, rr);
          const a2 = at(lo, radius(lo)), b2 = at(hi, radius(hi));
          let w = Math.hypot(b2[0] - a2[0], b2[1] - a2[1]) - 0.15;
          const tx = b2[0] - a2[0], tz = b2[1] - a2[1];
          const yaw = r1(Math.atan2(-tz, tx) / DEG);
          const h = low ? 0.85 + rand() * 0.25 : (north ? 4.6 : 3.4) + rand() * 2.2;
          add({ role: low ? "fence" : "wall", x: r1(p[0]), y: 0, z: r1(p[1]), w: r1(w), d: r1(depth), h: r1(h), yaw });
          if (!low) add({ role: "roof", shape: "gable", x: r1(p[0]), y: r1(h), z: r1(p[1]), w: r1(w + 0.3), d: r1(depth + 0.5), h: r1(1.3 + rand() * 0.9), yaw });
        }
      });
    }
    const SHAPE_RE = /^(block|cyl|roof)\s+(\d+(?:\.\d+)?)\s*[x×]\s*(\d+(?:\.\d+)?)(?:\s*[x×]\s*(\d+(?:\.\d+)?))?(?:\s*@\s*(-?\d+(?:\.\d+)?)\s*:\s*(-?\d+(?:\.\d+)?))?(?:\s*\^\s*(\d+(?:\.\d+)?))?(?:\s+(row|grid)\s+(\d+(?:\s*[x×]\s*\d+)?)\s+step\s+(\d+(?:\.\d+)?)(?:\s+turn\s+(-?\d+(?:\.\d+)?))?)?$/;
    const custom = input.custom || {};
    const parseShapes = s => String(s).split(/[,;\n]/).map(t => t.trim().toLowerCase().match(SHAPE_RE)).filter(Boolean);
    const text0 = (input.props && input.props.trim()) ? input.props : DEFAULT_PROPS[kind];
    const shapes = parseShapes(text0);
    const text = String(text0).split(/[,;\n]/).filter(t => !SHAPE_RE.test(t.trim().toLowerCase())).join(",");
    const wants = []; String(text).split(/[,;\n]/).forEach(tok => { const mm = tok.trim().toLowerCase().match(/^([a-z ]+?)\s*(?:[x×*]\s*(\d+))?$/); if (mm && mm[1]) wants.push([mm[1].trim(), Math.min(12, +(mm[2] || 1))]); });
    const placed = [];
    const clearOfPaths = (x, z, pad) => exits.every(e => { const d = dirOf(e.angle), t = x * d[0] + z * d[1], perp = Math.abs(x * (-d[1]) + z * d[0]); return t < 0 || perp > e.width / 2 + pad; });
    const spot = (minR, maxR, pad, own) => {
      for (let tries = 0; tries < 80; tries++) {
        const a = rand() * 360, f = minR + rand() * (maxR - minR), rr = radius(a) * f, p = at(a, rr);
        if (!clearOfPaths(p[0], p[1], pad)) continue;
        if (placed.some(q => Math.hypot(q[0] - p[0], q[1] - p[1]) < (q[2] + own))) continue;
        placed.push([p[0], p[1], own]); return { x: r1(p[0]), z: r1(p[1]), a };
      }
      return null;
    };
    const putOne = (m, ox, oz, yw, noOff) => {
      const a = +m[2], b = +m[3], c = m[4] ? +m[4] : null, x = r1(ox + (noOff || !m[5] ? 0 : +m[5])), z = r1(oz + (noOff || !m[6] ? 0 : +m[6])), y = m[7] ? +m[7] : 0;
      if (m[1] === "block") add({ role: "block", x, z, y, yaw: yw || 0, w: a, d: b, h: c == null ? 1.5 : c });
      else if (m[1] === "cyl") add({ role: "block", shape: "cyl", x, z, y, yaw: yw || 0, w: a, d: a, h: b });
      else add({ role: "roof", shape: "gable", x, z, y, yaw: yw || 0, w: a, d: b, h: c == null ? 1.5 : c });
    };
    /* repeat: 'row N step S' or 'grid CxR step S' [turn DEG], centred on the shape's position (scene centre when no @) */
    const putShape = (m, ox, oz) => {
      if (!m[8]) return putOne(m, ox, oz, 0, false);
      const cs = String(m[9]).split(/[x×]/).map(s => Math.max(1, Math.round(+s.trim())));
      const cols = Math.min(m[8] === "row" ? 40 : 20, cs[0]);
      const rows = m[8] === "row" ? 1 : Math.max(1, Math.min(20, cs[1] || cs[0], Math.floor(200 / cols)));
      const step = +m[10], turn = m[11] ? +m[11] : 0;
      const cx = ox + (m[5] ? +m[5] : 0), cz = oz + (m[6] ? +m[6] : 0);
      for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
        const r = rotY((i - (cols - 1) / 2) * step, (j - (rows - 1) / 2) * step, turn);
        putOne(m, cx + r[0], cz + r[1], turn, true);
      }
    };
    wants.forEach(([kindName, count]) => {
      kindName = ({ stilts: "stilt", posts: "stilt", pillars: "pillar", oaks: "oak", "round tree": "oak", arches: "arch", bridges: "bridge", benches: "bench", walls: "lowwall", "low wall": "lowwall", shopfronts: "shopfront", shop: "shopfront", barns: "barn", cottage: "house", houses: "house", fences: "fence", ponds: "pond", logs: "log", mushrooms: "mushroom", stumps: "stump", heaps: "heap", rubbish: "heap", "trash heap": "heap" })[kindName] || kindName;
      if (custom[kindName]) { for (let i = 0; i < count; i++) { const p = spot(0.25, 0.8, 1.2, 2.6); if (!p) continue; parseShapes(custom[kindName]).forEach(m => putShape(m, p.x, p.z)); } return; }
      for (let i = 0; i < count; i++) {
        if (kindName === "fountain" || kindName === "well") { add({ role: "stone", shape: "cyl", w: 4.4, d: 4.4, h: 0.6, y: 0.1, kenney: "fountain", kw: 4.6 }); add({ role: "stone", shape: "cyl", w: 1.2, d: 1.2, h: 2.0, y: 0.1, kskip: true }); add({ role: "water", shape: "cyl", w: 2.6, d: 2.6, h: 0.1, y: 0.72, kskip: true }); add({ role: "stone", shape: "cyl", w: 2.2, d: 2.2, h: 0.3, y: 2.0, kskip: true }); placed.push([0, 0, 3.4]); break; }
        if (kindName === "stall") {
          let p = null;
          if (count >= 3) { /* stalls in a ring, one per sector, facing the centre */
            for (let t = 0; t < 270 && !p; t++) { const a = 360 * i / count + 30 + (t % 2 ? 1 : -1) * Math.ceil((t % 90) / 2) * 4, q = at(a, radius(a) * (t < 90 ? 0.62 : t < 180 ? 0.76 : 0.5)); if (clearOfPaths(q[0], q[1], 1.6) && !placed.some(o => Math.hypot(o[0] - q[0], o[1] - q[1]) < o[2] + 1.8)) { placed.push([q[0], q[1], 1.8]); p = { x: r1(q[0]), z: r1(q[1]), a }; } }
          }
          if (!p) p = spot(0.4, 0.78, 1.6, 1.8);
          if (!p) continue;
          const yaw = r1(Math.atan2(p.x, p.z) / DEG + 180);
          add({ role: "stall", x: p.x, z: p.z, w: 2.4, d: 1.2, h: 1.0, yaw, kenney: "stall", kw: 2.8 });
          add({ role: "awning", x: p.x, z: p.z, y: 2.1, w: 2.8, d: 2.0, h: 0.14, yaw, kskip: true });
          [-1, 1].forEach(s => add({ kskip: true, role: "post", x: r1(p.x + Math.cos(yaw * DEG) * 1.25 * s), z: r1(p.z - Math.sin(yaw * DEG) * 1.25 * s), w: 0.14, d: 0.14, h: 2.1, yaw }));
          continue;
        }
        if (kindName === "tree") { const p = spot(0.5, 0.9, 1.6, 1.8); if (!p) continue; add({ role: "trunk", shape: "cyl", x: p.x, z: p.z, w: 0.6, d: 0.6, h: 2.4, kenney: "tree", kw: 3.4 }); add({ role: "canopy", shape: "cyl", x: p.x, z: p.z, y: 1.9, w: 3.4 + rand() * 0.8, d: 3.4, h: 2.4, kskip: true }); continue; }
        if (kindName === "house") { const p = spot(0.5, 0.85, 1.6, 3.0); if (!p) continue; const yaw = r1(Math.atan2(p.x, p.z) / DEG + 180), sn = Math.sin(yaw * DEG), cs = Math.cos(yaw * DEG); add({ role: "wall", x: p.x, z: p.z, w: 4.4, d: 3.8, h: 2.8, yaw }); add({ role: "roof", shape: "gable", x: p.x, y: 2.8, z: p.z, w: 4.9, d: 4.3, h: 1.5, yaw }); add({ role: "door", x: r1(p.x + sn * 1.93), z: r1(p.z + cs * 1.93), w: 0.95, d: 0.1, h: 1.75, yaw }); continue; }
        if (kindName === "fence") { const p = spot(0.4, 0.88, 1.0, 2.2); if (!p) continue; const yaw = r1(rand() * 180), sn = Math.sin(yaw * DEG), cs = Math.cos(yaw * DEG); add({ role: "fence", x: p.x, z: p.z, y: 0.25, w: 4.2, d: 0.1, h: 0.12, yaw }); add({ role: "fence", x: p.x, z: p.z, y: 0.68, w: 4.2, d: 0.1, h: 0.12, yaw }); [-2, 0, 2].forEach(o => add({ role: "post", x: r1(p.x + cs * o), z: r1(p.z - sn * o), w: 0.16, d: 0.16, h: 0.95, yaw })); continue; }
        if (kindName === "pond") { const p = spot(0.3, 0.8, 1.2, 3.0); if (!p) continue; const yaw = r1(rand() * 180); add({ role: "bank", shape: "ellipse", x: p.x, y: 0.06, z: p.z, w: 5.4, d: 4.0, h: 0.06, yaw }); add({ role: "water", shape: "ellipse", x: p.x, y: 0.06, z: p.z, w: 4.4, d: 3.0, h: 0.11, yaw }); continue; }
        if (kindName === "log") { const p = spot(0.35, 0.9, 1.0, 1.5); if (!p) continue; add({ role: "log", x: p.x, z: p.z, w: 2.8, d: 0.6, h: 0.55, yaw: r1(rand() * 180) }); continue; }
        if (kindName === "mushroom") { const p = spot(0.35, 0.9, 1.0, 0.7); if (!p) continue; add({ role: "stalk", shape: "cyl", x: p.x, z: p.z, w: 0.3, d: 0.3, h: 0.6 }); add({ role: "cap", shape: "cyl", x: p.x, z: p.z, y: 0.55, w: 1.1, d: 1.1, h: 0.35 }); continue; }
        if (kindName === "stump") { const p = spot(0.35, 0.9, 1.0, 0.8); if (!p) continue; add({ role: "stump", shape: "cyl", x: p.x, z: p.z, w: 0.9, d: 0.9, h: 0.55 }); continue; }
        if (kindName === "heap" || kindName === "pile" || kindName === "trash") { const p = spot(0.0, 0.55, 1.5, 3.2); if (!p) continue; const w0 = 5 + rand() * 1.4; add({ role: "heap", shape: "cyl", x: p.x, z: p.z, w: w0, d: w0 * 0.88, h: 0.9 }); add({ role: "heap", shape: "cyl", x: r1(p.x + 0.3), z: r1(p.z - 0.2), y: 0.9, w: w0 * 0.68, d: w0 * 0.6, h: 0.9 }); add({ role: "heap", shape: "cyl", x: r1(p.x - 0.2), z: r1(p.z + 0.1), y: 1.8, w: w0 * 0.36, d: w0 * 0.34, h: 0.8 }); add({ role: "crate", x: r1(p.x + w0 * 0.42), z: r1(p.z + 1.2), w: 0.9, d: 0.9, h: 0.9, yaw: r1(rand() * 90) }); add({ role: "barrel", shape: "cyl", x: r1(p.x - w0 * 0.4), z: r1(p.z + 1.4), w: 0.9, d: 0.9, h: 0.95 }); add({ role: "crate", x: r1(p.x + 0.4), y: 2.6, z: r1(p.z), w: 0.8, d: 0.8, h: 0.7, yaw: r1(rand() * 90) }); continue; }
        /* extra premade shapes, built only from cyl / box / gable boxes so locks and exports are unchanged */
        {
          const put = (p, dx, dz, b) => { const r = rotY(dx, dz, p.yaw || 0); add(Object.assign({ x: r1(p.x + r[0]), z: r1(p.z + r[1]), yaw: p.yaw || 0 }, b)); };
          const face = p => r1(Math.atan2(p.x, p.z) / DEG + 180);
          if (kindName === "stilt") { const p = spot(0.3, 0.9, 0.8, 0.5); if (!p) continue; add({ role: "post", shape: "cyl", x: p.x, z: p.z, w: 0.5, d: 0.5, h: 3 }); continue; }
          if (kindName === "pillar") { const p = spot(0.3, 0.9, 1.0, 0.8); if (!p) continue; add({ role: "stone", shape: "cyl", x: p.x, z: p.z, w: 0.9, d: 0.9, h: 4 }); continue; }
          if (kindName === "oak") { const p = spot(0.5, 0.9, 1.6, 2.4); if (!p) continue; add({ role: "trunk", shape: "cyl", x: p.x, z: p.z, w: 0.7, d: 0.7, h: 2.4 }); [[2.8, 1.7, 0.8], [4.0, 2.4, 1.2], [3.0, 3.5, 0.8], [1.5, 4.2, 0.5]].forEach(c => add({ role: "canopy", shape: "cyl", x: p.x, z: p.z, y: c[1], w: c[0], d: c[0], h: c[2] })); continue; }
          if (kindName === "arch") { const p = spot(0.3, 0.8, 1.4, 2.4); if (!p) continue; p.yaw = r1(rand() * 180); [-1.4, 1.4].forEach(s => put(p, s, 0, { role: "stone", w: 0.8, d: 0.8, h: 2.6 })); put(p, 0, 0, { role: "stone", y: 2.6, w: 3.6, d: 0.8, h: 0.7 }); continue; }
          if (kindName === "bridge") { const p = spot(0.3, 0.8, 1.5, 3.4); if (!p) continue; p.yaw = r1(rand() * 180); put(p, 0, 0, { role: "deck", y: 0.7, w: 6.4, d: 2, h: 0.25 }); [-0.95, 0.95].forEach(s => put(p, 0, s, { role: "fence", y: 1.35, w: 6.4, d: 0.1, h: 0.12 })); [-2.8, 2.8].forEach(sx => [-0.8, 0.8].forEach(sz => put(p, sx, sz, { role: "post", shape: "cyl", w: 0.3, d: 0.3, h: 0.7 }))); [-3.1, 3.1].forEach(sx => [-0.95, 0.95].forEach(sz => put(p, sx, sz, { role: "post", w: 0.14, d: 0.14, h: 1.4 }))); continue; }
          if (kindName === "bench") { const p = spot(0.35, 0.9, 1.0, 1.2); if (!p) continue; p.yaw = r1(rand() * 180); put(p, 0, 0, { role: "log", y: 0.45, w: 2, d: 0.5, h: 0.15 }); [-0.8, 0.8].forEach(s => put(p, s, 0, { role: "log", w: 0.15, d: 0.45, h: 0.45 })); put(p, 0, -0.22, { role: "log", y: 0.6, w: 2, d: 0.1, h: 0.45 }); continue; }
          if (kindName === "lowwall") { const p = spot(0.35, 0.9, 1.0, 2.2); if (!p) continue; add({ role: "stone", x: p.x, z: p.z, w: 4, d: 0.5, h: 0.7, yaw: r1(rand() * 180) }); continue; }
          if (kindName === "shopfront") { const p = spot(0.5, 0.85, 1.6, 3.2); if (!p) continue; p.yaw = face(p); put(p, 0, 0, { role: "wall", w: 5, d: 3.2, h: 3 }); put(p, 0, 0, { role: "roof", shape: "gable", y: 3, w: 5.5, d: 4, h: 1.6 }); put(p, 0, 1.65, { role: "door", w: 1, d: 0.1, h: 2 }); put(p, 0, 2.2, { role: "awning", y: 2.3, w: 3.2, d: 1.2, h: 0.12 }); continue; }
          if (kindName === "barn") { const p = spot(0.5, 0.85, 1.8, 4.2); if (!p) continue; p.yaw = face(p); put(p, 0, 0, { role: "wall", w: 7, d: 5, h: 3.6 }); put(p, 0, 0, { role: "roof", shape: "gable", y: 3.6, w: 7.6, d: 6, h: 2.2 }); put(p, 0, 2.55, { role: "door", w: 2.6, d: 0.1, h: 2.8 }); continue; }
        }
        if (kindName === "bush") { const p = spot(0.35, 0.9, 1.0, 0.9); if (!p) continue; add({ role: "bush", shape: "cyl", x: p.x, z: p.z, w: 1.8, d: 1.8, h: 0.9 }); continue; }
        if (kindName === "barrel") { const p = spot(0.3, 0.88, 1.0, 0.6); if (!p) continue; add({ role: "barrel", shape: "cyl", x: p.x, z: p.z, w: 0.9, d: 0.9, h: 0.95 }); continue; }
        if (kindName === "crate") { const p = spot(0.3, 0.88, 1.0, 0.8); if (!p) continue; add({ role: "crate", x: p.x, z: p.z, w: 0.95, d: 0.95, h: 0.95, yaw: r1(rand() * 90) }); continue; }
        if (kindName === "rock") { const p = spot(0.4, 0.9, 1.0, 1.0); if (!p) continue; add({ role: "rock", x: p.x, z: p.z, w: 1.5, d: 1.1, h: 0.9, yaw: r1(rand() * 180) }); continue; }
        if (kindName === "lamp") { const p = spot(0.45, 0.85, 1.0, 0.5); if (!p) continue; add({ role: "lamp", shape: "cyl", x: p.x, z: p.z, w: 0.2, d: 0.2, h: 3.0 }); add({ role: "lamp", shape: "cyl", x: p.x, z: p.z, y: 2.9, w: 0.6, d: 0.6, h: 0.45 }); continue; }
        if (kindName === "sign") { const p = spot(0.4, 0.8, 1.0, 0.8); if (!p) continue; add({ role: "post", x: p.x, z: p.z, w: 0.14, d: 0.14, h: 1.3 }); add({ role: "crate", x: p.x, z: p.z, y: 1.2, w: 1.4, d: 0.12, h: 0.8, yaw: r1(rand() * 40 - 20) }); continue; }
        if (kindName === "hut") { const p = spot(0.45, 0.85, 1.4, 2.6); if (!p) continue; add({ role: "wall", x: p.x, z: p.z, w: 3.2, d: 3.0, h: 2.2, yaw: r1(rand() * 90) }); add({ role: "roof", shape: "gable", x: p.x, y: 2.2, z: p.z, w: 3.6, d: 3.5, h: 1.4, yaw: 0 }); continue; }
      }
    });
    shapes.forEach(m => { if (m[5] === undefined && !m[8]) { const p = spot(0.0, 0.75, 0.8, Math.max(+m[2], +m[3]) / 2 + 0.4); if (!p) return; putShape(m, p.x, p.z); } else putShape(m, 0, 0); });
    for (let i = 0; i < boxes.length - 1; i++) if (boxes[i].role === "wall" && boxes[i + 1].shape === "gable" && boxes[i].w === 3.2) boxes[i + 1].yaw = boxes[i].yaw;
    const cam = Object.assign({ fov: 32, target: [0, 0.4, -1.0] }, K.cam);
    cam.near = cam.dist - 22; cam.far = cam.dist + 34;
    return { version: 1, id: input.id || "scene", name: input.name || "", kind, ground, camera: cam,
      exits: exits.map(e => ({ to: e.to, toName: e.toName, angle: r1(e.angle), width: e.width, oneway: e.oneway })), boxes };
  }
  const rotY = (x, z, yaw) => { const c = Math.cos(yaw * DEG), s = Math.sin(yaw * DEG); return [x * c + z * s, -x * s + z * c]; };
  function facesOf(b) {
    const out = [], P = (lx, ly, lz) => { const r = rotY(lx, lz, b.yaw || 0); return [b.x + r[0], b.y + ly, b.z + r[1]]; };
    const N = (nx, ny, nz) => { const r = rotY(nx, nz, b.yaw || 0); return [r[0], ny, r[1]]; };
    const hw = b.w / 2, hd = b.d / 2, h = b.h;
    const face = (verts, n) => out.push({ v: verts, n, role: b.role });
    if (b.shape === "box") {
      face([P(-hw, h, -hd), P(hw, h, -hd), P(hw, h, hd), P(-hw, h, hd)], [0, 1, 0]);
      face([P(-hw, 0, hd), P(hw, 0, hd), P(hw, h, hd), P(-hw, h, hd)], N(0, 0, 1));
      face([P(hw, 0, -hd), P(-hw, 0, -hd), P(-hw, h, -hd), P(hw, h, -hd)], N(0, 0, -1));
      face([P(hw, 0, hd), P(hw, 0, -hd), P(hw, h, -hd), P(hw, h, hd)], N(1, 0, 0));
      face([P(-hw, 0, -hd), P(-hw, 0, hd), P(-hw, h, hd), P(-hw, h, -hd)], N(-1, 0, 0));
    } else if (b.shape === "cyl" || b.shape === "ellipse") {
      const n = b.shape === "ellipse" ? 48 : 12, rx = b.w / 2, rz = b.d / 2, top = [];
      for (let i = 0; i < n; i++) {
        const a0 = i / n * 2 * Math.PI, a1 = (i + 1) / n * 2 * Math.PI, am = (a0 + a1) / 2;
        face([P(Math.cos(a0) * rx, 0, Math.sin(a0) * rz), P(Math.cos(a1) * rx, 0, Math.sin(a1) * rz), P(Math.cos(a1) * rx, h, Math.sin(a1) * rz), P(Math.cos(a0) * rx, h, Math.sin(a0) * rz)], N(Math.cos(am), 0, Math.sin(am)));
        top.push(P(Math.cos(a0) * rx, h, Math.sin(a0) * rz));
      }
      face(top.reverse(), [0, 1, 0]);
    } else if (b.shape === "gable") {
      const rl = h;
      const A = P(-hw, 0, -hd), B = P(hw, 0, -hd), C = P(hw, 0, hd), D = P(-hw, 0, hd), R1 = P(-hw, rl, 0), R2 = P(hw, rl, 0);
      const sl = Math.hypot(hd, rl);
      face([D, C, R2, R1], N(0, hd / sl, rl / sl));
      face([B, A, R1, R2], N(0, hd / sl, -rl / sl));
      face([C, B, R2], N(1, 0, 0));
      face([A, D, R1], N(-1, 0, 0));
    }
    return out;
  }
  function camera(spec, W, H) {
    const c = spec.camera, p = c.pitch * DEG, t = c.target;
    const yw = (c.yaw || 0) * DEG, sy = Math.sin(yw), cy = Math.cos(yw);
    const pos = [t[0] + c.dist * Math.cos(p) * sy, t[1] + c.dist * Math.sin(p), t[2] + c.dist * Math.cos(p) * cy];
    const f = [-Math.cos(p) * sy, -Math.sin(p), -Math.cos(p) * cy], r = [cy, 0, -sy], u = [-Math.sin(p) * sy, Math.cos(p), -Math.sin(p) * cy];
    const ty = Math.tan(c.fov * DEG / 2), tx = ty * W / H;
    const view = P => { const d = [P[0] - pos[0], P[1] - pos[1], P[2] - pos[2]]; return [d[0] * r[0] + d[1] * r[1] + d[2] * r[2], d[0] * u[0] + d[1] * u[1] + d[2] * u[2], d[0] * f[0] + d[1] * f[1] + d[2] * f[2]]; };
    const proj = P => { const v = view(P); return [W / 2 + v[0] / v[2] / tx * W / 2, H / 2 - v[1] / v[2] / ty * H / 2, v[2]]; };
    return { pos, proj, view };
  }
  const COLORS = { outer: "#a9c18d", ground: "#d8d2a2", paving: "#cdc5b0", path: "#e8dcab", wall: "#f0e4cb", roof: "#b9634b", fence: "#8d7350", stall: "#c44d3c", awning: "#f3efe4", post: "#7a5a3a", trunk: "#7a5a3a", canopy: "#5f9a4a", bush: "#4f8a3f", barrel: "#8a6240", crate: "#b48f58", rock: "#8d8d8d", stone: "#a3adb3", water: "#7fb4c9", lamp: "#4a4a4a", heap: "#7d705c", block: "#c9b99a", door: "#5a3d28", bank: "#9a8a5e", log: "#8a6a44", stalk: "#f0e8d8", cap: "#c4503c", stump: "#8a6a44", deck: "#a98558" };
  const shade = (hex, k) => { const n = parseInt(hex.slice(1), 16), c = i => Math.max(0, Math.min(255, Math.round(((n >> i) & 255) * k))); return `rgb(${c(16)},${c(8)},${c(0)})`; };
  const LIGHT = (() => { const l = [-0.45, 0.8, 0.4], m = Math.hypot(...l); return l.map(v => v / m); })();
  function renderSketch(ctx, spec, W, H, opts) {
    opts = opts || {}; const depthMode = opts.mode === "depth";
    const cam = camera(spec, W, H), c = spec.camera;
    ctx.save(); ctx.fillStyle = depthMode ? "#000" : "#dfe9ee"; ctx.fillRect(0, 0, W, H);
    const gray = z => { const v = Math.max(0, Math.min(1, 1 - (z - c.near) / (c.far - c.near))); const g = Math.round(v * 255); return `rgb(${g},${g},${g})`; };
    let faces = [];
    spec.boxes.forEach((b, bi) => facesOf(b).forEach(f => { f.bi = bi; faces.push(f); }));
    faces.forEach(f => {
      const pts = f.v.map(cam.proj); f.pts = pts;
      const cen = f.v.reduce((a, p) => [a[0] + p[0], a[1] + p[1], a[2] + p[2]], [0, 0, 0]).map(x => x / f.v.length);
      const toCam = [cam.pos[0] - cen[0], cam.pos[1] - cen[1], cam.pos[2] - cen[2]];
      f.front = f.n[0] * toCam[0] + f.n[1] * toCam[1] + f.n[2] * toCam[2] > 0;
      f.z = cam.view(cen)[2]; f.layer = (f.role === "outer") ? 0 : (f.role === "ground" ? 1 : ((f.role === "paving" || f.role === "path") ? 2 : 3));
    });
    faces = faces.filter(f => f.front && f.pts.every(p => p[2] > 0.5));
    faces.sort((a, b) => a.layer - b.layer || (a.layer === 3 ? b.z - a.z : 0));
    faces.forEach(f => {
      const col = COLORS[f.role] || "#ccc", lit = Math.max(0, f.n[0] * LIGHT[0] + f.n[1] * LIGHT[1] + f.n[2] * LIGHT[2]);
      ctx.beginPath(); f.pts.forEach((p, i) => i ? ctx.lineTo(p[0], p[1]) : ctx.moveTo(p[0], p[1])); ctx.closePath();
      if (depthMode) {
        const q = f.pts, d0 = 1 / q[0][2], d1 = 1 / q[1][2], d2 = 1 / q[2][2];
        const det = (q[1][0] - q[0][0]) * (q[2][1] - q[0][1]) - (q[2][0] - q[0][0]) * (q[1][1] - q[0][1]);
        if (Math.abs(det) < 1e-6) { ctx.fillStyle = gray(f.z); ctx.fill(); return; }
        const gx = ((d1 - d0) * (q[2][1] - q[0][1]) - (d2 - d0) * (q[1][1] - q[0][1])) / det;
        const gy = ((d2 - d0) * (q[1][0] - q[0][0]) - (d1 - d0) * (q[2][0] - q[0][0])) / det;
        const gl = Math.hypot(gx, gy);
        if (gl < 1e-9) { ctx.fillStyle = gray(f.z); ctx.fill(); return; }
        const ux = gx / gl, uy = gy / gl, proj = p => p[0] * ux + p[1] * uy;
        let lo = 1e9, hi = -1e9; f.pts.forEach(p => { lo = Math.min(lo, proj(p)); hi = Math.max(hi, proj(p)); });
        const base = proj(q[0]), invAt = t => d0 + (t - base) * gl;
        const g = ctx.createLinearGradient(ux * lo, uy * lo, ux * hi, uy * hi);
        for (let i = 0; i <= 16; i++) { const t = lo + (hi - lo) * i / 16, iz = invAt(t); g.addColorStop(i / 16, gray(iz > 1e-4 ? 1 / iz : c.far)); }
        ctx.fillStyle = g; ctx.fill();
      } else {
        ctx.fillStyle = shade(col, 0.62 + 0.5 * lit); ctx.fill();
        if (f.layer >= 2) { ctx.strokeStyle = "rgba(30,45,42,.55)"; ctx.lineWidth = 1; ctx.stroke(); }
      }
    });
    if (opts.labels && !depthMode) {
      ctx.font = `600 ${Math.max(10, Math.round(H / 24))}px system-ui,sans-serif`; ctx.textAlign = "center"; ctx.textBaseline = "middle";
      spec.exits.forEach(e => {
        const d = dirOf(e.angle), reach = (spec.ground.rz + spec.ground.rx) / 2 + 7, p = cam.proj([d[0] * reach, 0.3, d[1] * reach]);
        const txt = (e.toName || "exit").slice(0, 22), w = ctx.measureText(txt).width + 14, h = Math.round(H / 18);
        const x = Math.max(w / 2 + 2, Math.min(W - w / 2 - 2, p[0])), y = Math.max(h / 2 + 2, Math.min(H - h / 2 - 2, p[1]));
        ctx.fillStyle = "rgba(232,130,42,.92)"; ctx.beginPath(); ctx.roundRect ? ctx.roundRect(x - w / 2, y - h / 2, w, h, h / 2) : ctx.rect(x - w / 2, y - h / 2, w, h); ctx.fill();
        ctx.fillStyle = "#2a1300"; ctx.fillText((e.oneway ? "→ " : "") + txt, x, y + 1);
      });
    }
    ctx.restore();
  }
  root.PipBlockout = { buildSpec, renderSketch, facesOf, camera, KINDS, DEFAULT_PROPS, autoKind };
})(typeof self !== "undefined" ? self : this);
