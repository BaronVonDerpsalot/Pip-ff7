shader_type canvas_item;
// The market crowd's finish (market_crowd_test.gd): the whole crowd is rendered into one transparent layer the
// size of the painting, and this draws that layer over it with the look Pip and the mole get from shader lab B
// (pip_light.gdshader's painterly and sun rim) and Pip's paper (pip_ink.gdshader's grain and watercolour
// blotch), once for everyone instead of once per character. Their light tint and ground bounce are done per
// character in pip_toon.gdshader, which knows where each one's feet are.

// The painting's light (Pip.make_light_map); the layer covers the painting, so UV is a UV on it.
uniform sampler2D light_map : filter_linear, repeat_disable, hint_default_white;

// painterly: a Kuwahara filter, radius in layer pixels (0 = off), as pip_light's.
uniform int painterly : hint_range(0, 6) = 2;
// sun_rim: a thin bright edge on the side facing the painting's sun (a screen direction).
uniform float sun_rim : hint_range(0.0, 1.0) = 1.0;
uniform vec2 sun_dir = vec2(-0.3, -0.35);
// How far in (layer pixels) the rim looks for open background: pip_light's 3 frame pixels.
uniform float rim_px = 3.0;

// Paper grain: Pip's 320px grain, at his strength, normalised by its median; tiled grain_tiles times across.
uniform sampler2D grain_tex : filter_linear, repeat_enable, hint_default_white;
uniform float grain_strength = 0.15;
uniform float grain_norm = 1.0;
uniform vec2 grain_tiles = vec2(6.0, 3.375);
// Watercolour blotch, as pip_ink's, at blotch_scale across the layer.
uniform float blotch_scale = 13.0;
uniform vec3 blotch_low = vec3(0.86, 0.82, 0.84);
uniform vec3 blotch_high = vec3(1.04, 1.02, 1.0);

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		p *= 2.0;
		a *= 0.55;
	}
	return s;
}

// Kuwahara, as pip_light's: of the four squares around the pixel, the mean colour of the one that varies least,
// skipping the empty layer around the characters.
vec3 kuwahara(sampler2D tex, vec2 uv, vec2 px, int r, vec3 fallback) {
	vec3 best = fallback;
	float best_var = 1e9;
	for (int q = 0; q < 4; q++) {
		vec2 dir = vec2(q % 2 == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
		vec3 sum = vec3(0.0);
		vec3 sum2 = vec3(0.0);
		float n = 0.0;
		for (int j = 0; j <= r; j++) {
			for (int i = 0; i <= r; i++) {
				vec4 c = texture(tex, uv + dir * vec2(float(i), float(j)) * px);
				if (c.a < 0.5) {
					continue;
				}
				sum += c.rgb;
				sum2 += c.rgb * c.rgb;
				n += 1.0;
			}
		}
		if (n > 0.0) {
			vec3 m = sum / n;
			vec3 v = sum2 / n - m * m;
			float var = v.r + v.g + v.b;
			if (var < best_var) {
				best_var = var;
				best = m;
			}
		}
	}
	return best;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a <= 0.0) {
		discard;  // most of the layer: nobody there
	}
	if (painterly > 0) {
		col.rgb = kuwahara(TEXTURE, UV, TEXTURE_PIXEL_SIZE, painterly, col.rgb);
	}
	float blotch = smoothstep(0.3, 0.7, fbm(UV * blotch_scale * 2.0 + vec2(3.1, 7.7)));
	col.rgb *= mix(blotch_low, blotch_high, blotch);
	float g = texture(grain_tex, UV * grain_tiles).r;
	col.rgb *= (1.0 - grain_strength * (1.0 - g)) / grain_norm;
	if (sun_rim > 0.0 && col.a > 0.5) {
		// Lit edge: this pixel is someone, the one a few pixels toward the sun isn't.
		vec2 d = normalize(sun_dir) * TEXTURE_PIXEL_SIZE * rim_px;
		float open = 1.0 - texture(TEXTURE, UV + d).a;
		float open2 = 1.0 - texture(TEXTURE, UV + d * 0.5).a;
		float edge = max(open, open2 * 0.6);
		vec3 light = texture(light_map, UV).rgb;
		vec3 sun = max(light, vec3(1.0)) * vec3(1.0, 0.93, 0.78);
		col.rgb = mix(col.rgb, sun * 1.15, edge * sun_rim * 0.8);
	}
	COLOR = col;
}
