shader_type spatial;
render_mode specular_disabled;
// 3D Market Square probe (THE-161 side probe): the world's toon fill. It takes real lights and real shadows, and
// bands them into flat tones (lit, mid, shade) so a lit 3D world reads as drawn. Patterns are procedural so the
// probe needs no new textures: cobbles, grass, dirt, roof tiles, plaster with timber beams, water.

// Nearest, no mipmaps: the Kenney kit's texture is a palette with one colour per face, and mipmaps blend it to mush.
uniform sampler2D tex : source_color, filter_nearest, repeat_enable, hint_default_white;
// THE-177: a painted tiling texture laid in world space (kind 8), pattern = metres per tile.
uniform sampler2D ground_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 colour : source_color = vec4(1.0);
uniform bool use_tex = false;
// 0 plain, 1 cobble, 2 grass, 3 dirt, 4 roof tiles, 5 plaster and beams, 6 water, 7 planks, 8 painted ground texture
// 0 plain, 1 cobble, 2 grass, 3 dirt, 4 roof tiles, 5 plaster and beams, 6 water, 7 planks, 8 painted ground texture, 9 painted ground texture without visible repeats
uniform int kind = 0;
uniform vec4 colour_b : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
// How bright a lamp's (point light's) pool is at its middle, before the light's own energy.
uniform float lamp_gain = 1.0;
uniform float emit = 0.0;
// A scale for the pattern in metres (cobble size and so on), so patterns hold their size whatever the mesh's scale.
uniform float pattern = 1.0;
// THE-ground polish: a ground piece's outline for the edge blend. x is the shape (0 none, 1 disc, 2 strip, 3 a bent
// strip whose UV.x is metres from its middle line), y the disc radius or the strip's half width, w how wide the blend is in metres. The ground kinds then fray into the ground
// next to them (cobbles into dirt, dirt into grass) instead of ending on a hard line. Set by `_mat_shaped`.
uniform vec4 shape = vec4(0.0);
uniform float ground_detail = 1.0;   // 0 turns the pebbles, tufts, grime and tint patches off (before/after shots)

// THE-227: thick turf faked on flat ground (adapted from "Flat Parallax Turf", CC0,
// https://godotshaders.com/shader/flat-parallax-turf/). Only the districts' grass turns it on.
uniform bool turf = false;
uniform sampler2D turf_shape : filter_linear_mipmap, repeat_enable;
uniform sampler2D turf_detail : filter_linear_mipmap, repeat_enable;
uniform int turf_layers = 12;
uniform float turf_depth = 0.6;

varying vec3 wpos;
varying vec3 lpos;
varying vec3 lscale;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
	if (shape.x > 2.5) {
		lpos.z = UV.x;
	}
	lscale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}


// The grass and dirt the ground kinds fade into (the same palette as DIRT_A/B and GRASS_A/B in market_square_3d.gd).
vec3 grass_at(vec2 p) {
	float n = vnoise(p * 0.35) * 0.6 + vnoise(p * 1.9) * 0.4;
	return mix(vec3(0.353, 0.541, 0.204), vec3(0.490, 0.612, 0.243), smoothstep(0.35, 0.75, n));
}

vec3 dirt_at(vec2 p) {
	float n = vnoise(p * 0.5) * 0.7 + vnoise(p * 3.1) * 0.3;
	return mix(vec3(0.780, 0.647, 0.447), vec3(0.663, 0.525, 0.333), smoothstep(0.3, 0.8, n));
}

// Slow, wide patches that tint grass and dirt so a big field never reads as one flat colour: warmer and drier in
// some places, cooler and lusher in others, a little darker where the ground is "damp".
vec3 patchy(vec2 p, vec3 c, float amount) {
	float a = vnoise(p * 0.021 + 11.0) * 0.65 + vnoise(p * 0.057 + 3.0) * 0.35;
	float b = vnoise(p * 0.033 + 41.0);
	c = mix(c, c * vec3(1.12, 1.0, 0.74), smoothstep(0.35, 0.8, a) * amount);       // sun-dried
	c = mix(c, c * vec3(0.78, 0.92, 0.84), smoothstep(0.4, 0.8, b) * amount);       // damp and lush
	return c;
}

// Pebbles on dirt: a jittered grid of small flat stones, light on top with a darker underside, plus a few specks.
vec3 pebbles(vec2 p, vec3 c) {
	vec2 q = p * 1.5;
	vec2 id = floor(q);
	vec2 f = fract(q);
	float r = h21(id + 17.0);
	vec2 centre = vec2(0.25 + 0.5 * h21(id + 5.0), 0.25 + 0.5 * h21(id + 9.0));
	float rad = 0.12 + 0.12 * h21(id + 23.0);
	vec2 d = (f - centre) * vec2(1.0, 1.25);
	float inside = 1.0 - smoothstep(rad - 0.03, rad, length(d));
	float rim = (1.0 - smoothstep(rad - 0.03, rad + 0.05, length(d - vec2(0.03, -0.045)))) - inside;
	float has = step(0.45, r);
	vec3 stone = mix(vec3(0.82, 0.78, 0.70), vec3(0.45, 0.42, 0.38), h21(id + 31.0));
	c = mix(c, c * 0.72, clamp(rim, 0.0, 1.0) * has * 0.7);
	c = mix(c, stone, inside * has);
	return c;
}

// How far inside this piece's outline the point is, in metres (large when no outline is set).
float edge_depth() {
	if (shape.x < 0.5) {
		return 99.0;
	}
	if (shape.x < 1.5) {
		return shape.y - length(lpos.xz);
	}
	return shape.y - abs(lpos.z);
}

// 0 in the middle of a piece, up to 1 at its rim, broken up by noise so the rim is ragged rather than a clean line.
float edge_wear(vec2 p) {
	float d = edge_depth();
	if (d > 50.0) {
		return 0.0;
	}
	float n = vnoise(p * 2.3) * 0.6 + vnoise(p * 6.5) * 0.4;
	float e = clamp(d / shape.w, 0.0, 1.0);
	return 1.0 - smoothstep(n * 0.7, n * 0.7 + 0.3, e);
}

vec3 cobble(vec2 p, vec3 base, vec3 alt) {
	vec2 q = p / (0.62 * pattern);
	float row = floor(q.y);
	q.x += mod(row, 2.0) * 0.5;
	vec2 id = floor(q);
	vec2 f = fract(q);
	float r = h21(id);
	vec3 c = mix(base, alt, r * 0.9);
	c *= 0.9 + 0.2 * h21(id + 3.7);
	float e = min(min(f.x, 1.0 - f.x) * 0.62, min(f.y, 1.0 - f.y) * 0.62);
	float fade = clamp((0.62 / max(fwidth(p.y), 1e-4) - 2.0) / 5.0, 0.0, 1.0);
	float gd = ground_detail;
	// grime: seams fatten and darken in patches, a green moss tint in the damp ones, and worn, sandy stones here and there
	float grime = vnoise(p * 1.7 + 5.0) * 0.6 + vnoise(p * 5.3) * 0.4;
	float seam = 1.0 - smoothstep(0.012, 0.03 + 0.05 * gd * grime, e);
	vec3 seam_col = mix(c * 0.62, mix(vec3(0.16, 0.14, 0.10), vec3(0.20, 0.27, 0.10), smoothstep(0.5, 0.8, grime)), gd * (0.35 + 0.5 * grime));
	vec3 worn = mix(c, c * vec3(1.06, 1.0, 0.88), gd * smoothstep(0.55, 0.85, vnoise(p * 0.8 + 2.0)));
	return mix(worn, seam_col, seam * fade);
}

// Walks the view ray down through imaginary blade layers; the first one it hits gives the shade.
vec3 turf_at(vec3 p, vec3 cam, vec3 c) {
	vec3 to_cam = normalize(cam - p);
	vec2 uv = p.xz / 7.0;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 step_uv = to_cam.xz / max(to_cam.y, 0.25) * turf_depth / 7.0 / float(turf_layers);
	vec3 low = c * vec3(0.62, 0.72, 0.56);
	vec3 high = c * vec3(1.2, 1.18, 1.05);
	for (int i = 0; i < turf_layers; i++) {
		float r = float(i) / float(turf_layers);
		float n = mix(textureGrad(turf_shape, uv, dx, dy).r, textureGrad(turf_detail, uv * 4.0, dx * 4.0, dy * 4.0).r, 0.6);
		if (n > 0.7 * (1.0 - r)) {
			return mix(high, low, r);
		}
		uv -= step_uv;
	}
	return low;
}

void fragment() {
	vec3 c = colour.rgb;
	if (use_tex) {
		c *= texture(tex, UV).rgb;
	}
	if (kind == 1) {
		c = cobble(wpos.xz, colour.rgb, colour_b.rgb);
		float w = edge_wear(wpos.xz) * ground_detail;
		// dirt blown over the paving at its rim, a dark crack of grime where the stones end
		float d = edge_depth();
		// a paving disc's frayed rim is cut away (not painted over) so the street or dirt under it shows through, and a
		// street that arrives at the circle runs on into it
		if (shape.x > 0.5 && shape.x < 1.5 && smoothstep(0.35, 0.8, w) > 0.55) {
			discard;
		}
		c = mix(c, dirt_at(wpos.xz) * 0.97, smoothstep(0.35, 0.8, w));
		c *= 1.0 - 0.18 * w * (1.0 - smoothstep(0.0, 0.5, w));
		c *= mix(1.0, 0.86, ground_detail * (1.0 - smoothstep(0.0, 0.35, d)) * step(d, 50.0));
	} else if (kind == 2) {
		float n = vnoise(wpos.xz * 0.35) * 0.6 + vnoise(wpos.xz * 1.9) * 0.4;
		c = mix(colour.rgb, colour_b.rgb, smoothstep(0.35, 0.75, n));
		c *= 0.94 + 0.12 * vnoise(wpos.xz * 4.3);
		c = patchy(wpos.xz, c, 0.8 * ground_detail);
		if (turf) {
			c = turf_at(wpos, CAMERA_POSITION_WORLD, c);
		}
		// blades: short dark strokes and a few light seed-heads, so grass has grain close up
		vec2 gq = wpos.xz * 5.0;
		float gb = h21(floor(gq));
		float blade = step(0.86, gb) * (1.0 - smoothstep(0.1, 0.3, length(fract(gq) - 0.5)));
		c = mix(c, c * 0.78, blade * 0.6 * ground_detail);
		float seed = step(0.985, h21(floor(wpos.xz * 3.1 + 7.0))) * (1.0 - smoothstep(0.08, 0.2, length(fract(wpos.xz * 3.1 + 7.0) - 0.5)));
		c = mix(c, vec3(0.86, 0.84, 0.55), seed * 0.7 * ground_detail);
	} else if (kind == 3) {
		float n = vnoise(wpos.xz * 0.5) * 0.7 + vnoise(wpos.xz * 3.1) * 0.3;
		c = mix(colour.rgb, colour_b.rgb, smoothstep(0.3, 0.8, n));
		if (ground_detail > 0.0) {
			c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.0, 0.93, 0.8), 0.18);   // a little less sunny yellow
			c = patchy(wpos.xz, c, 1.0);
			// worn bare patches let the grass come through
			float creep = smoothstep(0.58, 0.8, vnoise(wpos.xz * 0.16 + 70.0) * 0.7 + vnoise(wpos.xz * 0.7) * 0.3);
			c = mix(c, grass_at(wpos.xz), creep * 0.75);
			// darker, packed ruts and a scatter of pebbles
			float rut = smoothstep(0.62, 0.9, vnoise(wpos.xz * vec2(0.9, 0.35) + 20.0));
			c = mix(c, c * 0.88, rut * 0.5);
			c = pebbles(wpos.xz, c);
			// dirt edges tuft into the grass around it
			float w = edge_wear(wpos.xz);
			// a winding road's rim is cut away instead, so the field's own grass shows and no pale band runs along it
			if (shape.x > 2.5 && smoothstep(0.3, 0.75, w) > 0.5) {
				discard;
			}
			c = mix(c, grass_at(wpos.xz), smoothstep(0.3, 0.75, w) * (shape.x > 2.5 ? 0.0 : 1.0));
			c *= 1.0 - 0.12 * w * (1.0 - smoothstep(0.0, 0.6, w));
		}
	} else if (kind == 4) {
		// UV.x along the eave (metres), UV.y up the slope (metres)
		vec2 q = UV / (vec2(0.34, 0.3) * pattern);
		float row = floor(q.y);
		q.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(q);
		vec2 id = floor(q);
		float edge = smoothstep(0.0, 0.12, f.y) * smoothstep(0.0, 0.08, min(f.x, 1.0 - f.x));
		c = mix(colour.rgb, colour_b.rgb, h21(id) * 0.8) * mix(0.68, 1.0, edge);
	} else if (kind == 5) {
		// plaster with dark timber beams at the corners and a rail mid-height (local coordinates, scaled to metres)
		c = colour.rgb * (0.94 + 0.08 * vnoise(wpos.xz * 2.0 + wpos.y * 1.7));
		float rail = 1.0 - smoothstep(0.05, 0.1, abs(fract(wpos.y / 2.4) - 0.0) * 2.4);
		c = mix(c, colour_b.rgb, clamp(rail, 0.0, 1.0));
	} else if (kind == 6) {
		float w = vnoise(wpos.xz * 1.3 + TIME * 0.35) * 0.5 + vnoise(wpos.xz * 3.7 - TIME * 0.5) * 0.5;
		c = mix(colour.rgb, colour_b.rgb, smoothstep(0.45, 0.7, w));
	} else if (kind == 8) {
		c = texture(ground_tex, wpos.xz / pattern).rgb * colour.rgb;
	} else if (kind == 9) {
		// THE-181: the same painted tile twice, the second turned and at another scale, mixed by slow noise, so a big
		// field of grass or dirt doesn't show the tile repeating.
		vec2 p = wpos.xz / pattern;
		vec2 q = mat2(vec2(0.87, 0.5), vec2(-0.5, 0.87)) * p * 0.63 + vec2(0.37, 0.61);
		float k = smoothstep(0.3, 0.7, vnoise(wpos.xz * 0.11) * 0.65 + vnoise(wpos.xz * 0.37) * 0.35);
		c = mix(texture(ground_tex, p).rgb, texture(ground_tex, q).rgb, k) * colour.rgb;
	} else if (kind == 7) {
		float plank = floor(wpos.x * 3.0 + wpos.z * 3.0);
		c = colour.rgb * (0.88 + 0.2 * h21(vec2(plank, 1.0)));
	}
	ALBEDO = c;
	EMISSION = c * emit;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float s = ATTENUATION;
	if (!LIGHT_IS_DIRECTIONAL) {
		// Lamps and other point lights: a soft pool that fades out with distance, not the sun's hard bands, which
		// turned every lamp into a flat, over-bright disc (THE-209). lamp_gain sets how bright the pool's middle is.
		// (No early return: Compatibility inlines light() into its light loop, so a return drops the other lights.)
		float face = smoothstep(-0.15, 0.45, ndl);
		DIFFUSE_LIGHT += LIGHT_COLOR * s * s * face * 0.318 * lamp_gain;
	} else {
		float lit = smoothstep(band_lit - 0.02, band_lit + 0.02, ndl * s);
		float mid = smoothstep(band_mid - 0.02, band_mid + 0.02, ndl * s);
		// the shade band takes a cool tint through the ambient; the mid band is half lit, the lit band full
		float k = mid * 0.55 + lit * 0.45;
		// Godot's light colour carries the energy times PI, so divide it back out: a lit band shows the albedo as painted.
		DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.318;
	}
}
