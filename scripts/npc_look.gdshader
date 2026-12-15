shader_type spatial;
// NPC look trial (stage 1, 2026-12-15): Pip's toon fill with switches, to see which make a Meshy body sit next
// to Pip and the paintings. Unshaded, light worked out by hand as pip_toon does.
render_mode unshaded, cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float tex_soften = 0.0;       // mip bias: blur the fine Meshy texture
uniform float tex_levels = 0.0;       // steps the texture's brightness into flat levels (0 = off)
uniform float tex_sat = 1.0;
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);
uniform int steps = 3;                // 2 or 3 flat bands, no specular
uniform float edge_a = 0.0;
uniform float edge_b = 0.3;
uniform float band_soft = 0.02;
uniform vec3 tone_dark : source_color = vec3(0.58, 0.50, 0.55);
uniform vec3 tone_mid : source_color = vec3(0.80, 0.76, 0.78);
uniform vec3 ambient_tint : source_color = vec3(1.0);   // multiplied over everything: the painting's colour of light
uniform float ambient_mix = 0.0;
uniform float flatten = 0.0;          // blend normals toward the body's own rounded shape
uniform vec3 flat_centre = vec3(0.0, 0.5, 0.0);
uniform float rim = 0.0;              // soft rim, a lighter edge
uniform vec3 rim_colour : source_color = vec3(1.0, 0.92, 0.8);
uniform float rim_power = 2.5;
uniform float paint_noise = 0.0;      // triplanar paint-dab noise across the body, ignoring the texture's UVs
uniform float paint_scale = 9.0;
uniform float grade_sat = 1.0;
uniform float grade_lift = 0.0;
uniform float oil = 0.0;              // tex smear: sample the texture along a swirl of noise

varying vec3 local_pos;
varying vec3 local_n;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void vertex() {
	local_pos = VERTEX;
	local_n = NORMAL;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (flatten > 0.0) {
		vec3 round_n = normalize(local_pos - flat_centre);
		vec3 round_view = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * round_n);
		n = normalize(mix(n, round_view, flatten));
	}
	vec3 l = normalize((VIEW_MATRIX * vec4(-normalize(light_dir), 0.0)).xyz);
	float ndl = dot(n, l);
	vec2 uv = UV;
	if (oil > 0.0) {
		vec3 q = local_pos * 6.0;
		uv += (vec2(vnoise3(q), vnoise3(q + 7.3)) - 0.5) * oil;
	}
	vec3 tex = textureLod(base_tex, uv, tex_soften).rgb;
	if (tex_levels > 0.0) {
		float lm = luma(tex);
		float q = floor(lm * tex_levels + 0.5) / tex_levels;
		tex *= q / max(lm, 0.03);
	}
	float tl = luma(tex);
	tex = mix(vec3(tl), tex, tex_sat);
	if (paint_noise > 0.0) {
		vec3 p = local_pos * paint_scale;
		float nn = vnoise3(p) * 0.5 + vnoise3(p * 2.3) * 0.3 + vnoise3(p * 5.1) * 0.2;
		nn = floor(nn * 4.0 + 0.5) / 4.0; // dabs: stepped
		tex *= 1.0 + (nn - 0.5) * paint_noise;
	}
	float t = smoothstep(edge_a - band_soft, edge_a + band_soft, ndl);
	vec3 tone = mix(tone_dark, tone_mid, t);
	if (steps >= 3) {
		tone = mix(tone, vec3(1.0), smoothstep(edge_b - band_soft, edge_b + band_soft, ndl));
	} else {
		tone = mix(tone_dark, vec3(1.0), t);
	}
	vec3 col = tex * tone;
	if (rim > 0.0) {
		float f = pow(1.0 - clamp(dot(n, vec3(0, 0, 1)), 0.0, 1.0), rim_power);
		f *= smoothstep(-0.3, 0.4, ndl);
		col = mix(col, col + rim_colour * 0.35, f * rim);
	}
	col *= mix(vec3(1.0), ambient_tint, ambient_mix);
	float g = luma(col);
	col = mix(vec3(g), col, grade_sat) + grade_lift;
	ALBEDO = col;
}
