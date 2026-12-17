shader_type canvas_item;

// One reusable motion effect for ONE kind of painted object, drawn as a copy of the whole painting that only
// shows where that kind's mask is (docs/plans/object-effects.md). Put one Sprite2D per kind over the painting,
// same texture, one material each; all five effects live here so a new scene only picks `effect` and a mask.
//
// Mask texture (tools/object_fx/make_masks.py): R = the mask (soft edge), G = 0 at the top of each object to 1
// at its bottom, B = a random number per object (so two trees don't move in step).
// Pixels only ever borrow colour from other pixels inside the same mask, so nothing from behind leaks in;
// the price is that a moving silhouette can't move past its own edge (it needs a repainted background to do that).
//
//   0 WATER    wobble that drifts slowly, plus sun glints on the crests (the painting's own colour, brightened)
//   1 FOLIAGE  leaves shiver (fine wobble) and tilt a little in gusts, patches of light turn over
//   2 LANTERN  flame flicker: brightness and a warm halo that breathes (pass `halo`); can follow a clock (`pulse`)
//   3 CLOTH    awning or banner: a travelling wave along the cloth, pinned at the top edge, with shading
//   5 CANOPY  wind ripples rolling through the inner leaves: gust fronts cross the canopy and leaf clusters flip, light and dark, with a shimmer (no sway)
//   4 GRASS    wind ripples running across the tufts, pinned along each object's bottom edge
uniform int effect = 0;
uniform sampler2D mask : filter_linear;
uniform sampler2D halo : filter_linear;
uniform float amp = 2.0;      // pixels of movement at most
uniform float speed = 1.0;    // 1 = the effect's own tempo; the fluid pool test liked 0.2 for water
uniform float strength = 1.0; // 0 = off, fades the whole layer
uniform float scale = 1.0;    // pattern size: bigger = broader waves
uniform float glint = 0.5;    // brightness of glints (water), leaf flicker (foliage), flame depth (lantern)
uniform float pulse = -1.0;   // lantern only: 0..1 from a clock (e.g. the Organ's snore); < 0 = free-running flicker
uniform vec3 warm = vec3(1.0, 0.72, 0.35);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + 17.0;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 p = UV / px;                       // painting pixels
	vec3 mk = texture(mask, UV).rgb;
	float m = mk.r;
	float hl = texture(halo, UV).r;
	if (effect == 2) {
		m = max(m, hl * 0.85);  // the lantern's glow reaches past its box
	}
	if (m < 0.01 || strength <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		float t = TIME * speed;
		float id = mk.b;
		vec2 off = vec2(0.0);
		float bright = 0.0;
		vec3 add = vec3(0.0);

		if (effect == 0) {
			// Smaller waves further up the picture (the pond is seen at an angle).
			float persp = mix(0.55, 1.0, clamp((p.y - 260.0) / 160.0, 0.0, 1.0));
			vec2 q = p / (34.0 * scale) * vec2(1.0, 1.0 / persp);
			float nx = fbm(q + vec2(t * 0.35, t * 0.12)) - 0.5;
			float ny = fbm(q + vec2(41.0 - t * 0.28, 7.0 + t * 0.2)) - 0.5;
			off = vec2(nx, ny * 0.6) * 2.0 * amp * persp;
			// Glints: thin bright crests where two slow wave sets cross.
			float c = fbm(q * 1.6 + vec2(-t * 0.5, t * 0.3)) + fbm(q * 2.3 + vec2(t * 0.4, 5.0));
			float g = smoothstep(1.02, 1.12, c);
			bright = g * glint;
		} else if (effect == 1) {
			float tilt = (sin(t * 1.1 + id * 6.28) + 0.5 * sin(t * 0.7 + id * 11.0)) * (1.0 - mk.g) * 0.6;
			vec2 q = p / (9.0 * scale);
			vec2 w = vec2(fbm(q + vec2(t * 0.9, id * 9.0)) - 0.5, fbm(q + vec2(31.0, t * 0.8 + id * 5.0)) - 0.5);
			off = w * 2.0 * amp + vec2(tilt * amp, 0.0);
			float patch = fbm(p / (16.0 * scale) + vec2(t * 0.35, id * 7.0)) - 0.5;
			bright = patch * 1.4 * glint;
		} else if (effect == 5) {
			// Gust fronts travelling across the canopy (wind from the left, a little downward), each a band
			// about 90 px wide, warped so it isn't a straight line. Inside a band, leaf clusters (about 9 px)
			// flip over at their own pace: a flash of light, then shade, and a small shimmer.
			vec2 dir = normalize(vec2(1.0, 0.35));
			float warp = (fbm(p / (70.0 * scale) + vec2(0.0, t * 0.1)) - 0.5) * 0.9;
			float f = fract(dot(p, dir) / (230.0 * scale) - t * 0.16 + warp + id * 0.37);
			float band = smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.2, 0.55, f));
			float calm = 0.18;  // some flutter between gusts
			float k = calm + (1.0 - calm) * band;
			vec2 cq = p / (9.0 * scale);
			float r = vnoise(cq + id * 13.0);
			float r2 = vnoise(cq * 1.9 + vec2(7.0, id * 5.0));
			float flip = sin(t * 8.0 + r * 12.566) * (0.6 + 0.4 * sin(t * 3.1 + r2 * 6.28));
			bright = flip * k * 0.22 * glint * 2.0 + (fbm(p / (20.0 * scale) + vec2(-t * 0.3, 3.0)) - 0.5) * 0.25 * glint * 2.0 * band;
			off = vec2(flip, cos(t * 7.0 + r2 * 12.566)) * k * amp * 0.5;
		} else if (effect == 2) {
			float fl;
			if (pulse >= 0.0) {
				fl = pulse;
			} else {
				fl = 0.5 + 0.5 * (0.6 * sin(t * 7.0 + id * 40.0) + 0.4 * sin(t * 12.3 + id * 17.0 + 1.3 * sin(t * 2.1)));
				fl = mix(fl, vnoise(vec2(t * 3.0, id * 50.0)), 0.5);
			}
			bright = (fl - 0.5) * 0.7 * glint * 2.0;
			add = warm * hl * (1.0 - mk.r * 0.6) * (0.10 + 0.22 * fl) * glint * 2.0;
		} else if (effect == 3) {
			float h = mk.g;                                   // 0 at the pinned top edge
			float wave = sin(p.x / (18.0 * scale) - t * 2.2 + id * 6.0) + 0.5 * sin(p.x / (9.0 * scale) - t * 3.1);
			off = vec2(0.0, wave * amp * h * 0.9);
			off.x = sin(p.x / (30.0 * scale) - t * 1.6) * amp * 0.35 * h;
			bright = wave * 0.05 * h * glint * 2.0;
		} else {
			float h = 1.0 - mk.g;                             // 0 at the bottom edge (the roots)
			float gust = 0.55 + 0.45 * sin(t * 0.5 + p.x / 260.0);
			float wv = fbm(vec2(p.x / (22.0 * scale) - t * 1.3, p.y / (60.0 * scale))) - 0.5;
			off = vec2((wv * 2.0 * gust) * amp * (0.35 + h), 0.0);
		}

		// Only borrow colour from inside this mask: shore, reeds and neighbours never smear in.
		float m2 = texture(mask, UV + off * px).r;
		vec4 c = texture(TEXTURE, UV + off * px * step(0.5, m2));
		c.rgb *= 1.0 + bright;
		c.rgb += add + (effect == 0 ? bright * 0.8 * vec3(1.0, 0.95, 0.85) : vec3(0.0));
		COLOR = vec4(c.rgb, smoothstep(0.0, 1.0, m) * strength);
	}
}
