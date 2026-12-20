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
	lscale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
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
	float seam = 1.0 - smoothstep(0.012, 0.03, e);
	return mix(c, c * 0.62, seam * fade);
}

void fragment() {
	vec3 c = colour.rgb;
	if (use_tex) {
		c *= texture(tex, UV).rgb;
	}
	if (kind == 1) {
		c = cobble(wpos.xz, colour.rgb, colour_b.rgb);
	} else if (kind == 2) {
		float n = vnoise(wpos.xz * 0.35) * 0.6 + vnoise(wpos.xz * 1.9) * 0.4;
		c = mix(colour.rgb, colour_b.rgb, smoothstep(0.35, 0.75, n));
		float tuft = step(0.78, h21(floor(wpos.xz * 2.2)));
		c *= 1.0 - 0.12 * tuft;
	} else if (kind == 3) {
		float n = vnoise(wpos.xz * 0.5) * 0.7 + vnoise(wpos.xz * 3.1) * 0.3;
		c = mix(colour.rgb, colour_b.rgb, smoothstep(0.3, 0.8, n));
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
