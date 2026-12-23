shader_type spatial;
// A window at night with rain running down it (Room3D.window). Unlit: it is the outside.
render_mode unshaded;

uniform vec3 high : source_color = vec3(0.16, 0.22, 0.38);
uniform vec3 low : source_color = vec3(0.34, 0.40, 0.54);
uniform vec3 drop : source_color = vec3(0.72, 0.82, 0.95);
uniform float wet = 1.0;

float hash(float n) { return fract(sin(n * 91.7) * 4375.5); }

void fragment() {
	vec3 c = mix(high, low, smoothstep(0.0, 1.0, UV.y));
	// far lamps, out of focus
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		vec2 at = vec2(0.14 + 0.24 * f, 0.62 + 0.16 * hash(f + 3.0));
		c += vec3(0.95, 0.62, 0.28) * 0.42 * smoothstep(0.085, 0.03, length((UV - at) * vec2(1.3, 1.0)));
	}
	float run = 0.0;
	for (int k = 0; k < 2; k++) {
		float columns = 16.0 + float(k) * 11.0;
		float col = floor(UV.x * columns);
		float r = hash(col + float(k) * 40.0);
		float y = fract(UV.y * 0.9 - TIME * (0.22 + 0.5 * r) - r * 7.0);
		float x = abs(fract(UV.x * columns) - 0.5);
		run += smoothstep(0.16, 0.04, x) * smoothstep(0.72, 1.0, y) * (1.0 - smoothstep(0.985, 1.0, y));
	}
	ALBEDO = mix(c, drop, clamp(run * 0.55 * wet, 0.0, 0.8));
}
