shader_type canvas_item;
// Anime speed lines, round the point of impact.
uniform vec2 centre = vec2(0.7, 0.42);
uniform float power = 0.0;
uniform float seed = 0.0;

float hash(float n) { return fract(sin(n * 91.7 + seed * 17.3) * 43758.5453); }

void fragment() {
	vec2 d = (UV - centre) * vec2(1.78, 1.0);
	float slice = (atan(d.y, d.x) / TAU + 0.5) * 90.0;
	float len = 0.75 - 0.5 * power * hash(floor(slice));
	float spoke = step(abs(fract(slice) - 0.5), 0.42 * hash(floor(slice) + 3.0) * smoothstep(len, len + 0.5, length(d)));
	COLOR = vec4(1.0, 1.0, 1.0, spoke * power * step(0.4, hash(floor(slice) + 9.0)));
}
