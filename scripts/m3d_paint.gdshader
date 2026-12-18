shader_type canvas_item;
// 3D Market Square probe: an optional paint pass over the finished 3D frame, to test the "hybrid" idea (3D world,
// painted finish). A Kuwahara filter for broad brush patches (the same filter Pip's look uses, pip_light.gdshader), the
// watercolour blotch and the paper grain of Pip's ink pass (pip_ink.gdshader), and a light vignette. Reads the screen.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D grain_tex : filter_linear, repeat_enable, hint_default_white;
uniform int radius : hint_range(0, 6) = 3;
uniform float grain_strength = 0.16;
uniform float grain_norm = 0.95;
uniform vec2 grain_tiles = vec2(6.0, 3.375);
uniform float blotch_scale = 9.0;
uniform vec3 blotch_low = vec3(0.88, 0.85, 0.86);
uniform vec3 blotch_high = vec3(1.04, 1.02, 1.0);
uniform float saturation = 1.08;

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

vec3 kuwahara(vec2 uv, vec2 px, int r) {
	vec3 best = texture(screen_tex, uv).rgb;
	float best_var = 1e9;
	for (int q = 0; q < 4; q++) {
		vec2 dir = vec2(q % 2 == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
		vec3 sum = vec3(0.0);
		vec3 sum2 = vec3(0.0);
		float n = 0.0;
		for (int j = 0; j <= r; j++) {
			for (int i = 0; i <= r; i++) {
				vec3 c = texture(screen_tex, uv + dir * vec2(float(i), float(j)) * px).rgb;
				sum += c;
				sum2 += c * c;
				n += 1.0;
			}
		}
		vec3 m = sum / n;
		vec3 v = sum2 / n - m * m;
		float var = v.r + v.g + v.b;
		if (var < best_var) {
			best_var = var;
			best = m;
		}
	}
	return best;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 col = radius > 0 ? kuwahara(SCREEN_UV, px, radius) : texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	float blotch = smoothstep(0.3, 0.7, fbm(SCREEN_UV * blotch_scale * 2.0 + vec2(3.1, 7.7)));
	col *= mix(blotch_low, blotch_high, blotch);
	float g = texture(grain_tex, SCREEN_UV * grain_tiles).r;
	col *= (1.0 - grain_strength * (1.0 - g)) / grain_norm;
	float vig = smoothstep(1.15, 0.45, length((SCREEN_UV - 0.5) * vec2(1.3, 1.0)));
	col *= mix(0.9, 1.0, vig);
	COLOR = vec4(col, 1.0);
}
