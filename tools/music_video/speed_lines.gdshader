shader_type canvas_item;
// Cartoon speed lines, thin at the middle of the picture and drawn anew `steps` times a second.
uniform float amount = 0.0;
uniform float now = 0.0;
uniform vec2 centre = vec2(0.5, 0.45);
uniform float clear_to = 0.34;
uniform float steps = 12.0;

float rand(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 d = (UV - centre) * vec2(1.7778, 1.0);
	float a = (atan(d.y, d.x) / TAU + 0.5) * 150.0;
	float k = floor(a);
	float s = floor(now * steps);
	float r = rand(k + s * 17.0);
	float from = clear_to + rand(k * 3.1 + s * 7.0) * 0.5;
	float across = abs(fract(a) - 0.5) * 2.0;
	float width = smoothstep(from, from + 0.9, length(d)) * 1.3;
	COLOR = vec4(1.0, 0.99, 0.94, step(0.62, r) * smoothstep(width, width - 0.25, across) * step(0.001, width) * amount);
}
