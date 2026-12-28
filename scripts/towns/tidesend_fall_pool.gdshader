shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The pool where a fall lands (town_fall.gd): it boils white at the foot, and broken rings of foam spread from there and thin out.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec2 middle;
uniform float reach = 5.0;
uniform float body = 1.5;       // half as wide as the fall
uniform vec3 foam : source_color = vec3(0.97, 0.98, 0.93);

varying vec2 at;

void vertex() {
	at = VERTEX.xz - middle;
}

void fragment() {
	float n = texture(paint, at * 0.16 + vec2(TIME * 0.010, 0.0)).r;
	float fine = texture(paint, at * 0.47 - vec2(0.0, TIME * 0.03)).g;
	float r = max(length(at) - body * 0.55, 0.0) + (n - 0.5) * 1.1;
	float out_ = clamp(r / (reach - body * 0.55), 0.0, 1.0);
	float wave = fract(r * 0.62 - TIME * 0.55);
	float ring = smoothstep(0.0, 0.05, wave) * (1.0 - smoothstep(mix(0.50, 0.20, out_), mix(0.56, 0.26, out_), wave));
	ring *= step(mix(0.36, 0.50, out_), fine);
	float boil = 1.0 - smoothstep(0.55, 0.75, r + (fine - 0.5) * 1.6);
	ALBEDO = foam;
	ALPHA = max(boil * 0.92, ring * 0.9 * (1.0 - out_ * out_));
}
