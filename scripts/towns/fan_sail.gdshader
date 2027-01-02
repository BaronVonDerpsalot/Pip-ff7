shader_type spatial;
// A sail that opens like a fan as somebody comes by (Fleet). UV.x: along the batten from the pivot; UV.y: which batten, 0 the boom to 1 the mast. COLOR: its cloth.
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec3 pip;
uniform float clock = 0.0;
uniform float night = 0.0;
varying vec3 tint;
varying float shade;

void vertex() {
	vec3 here = MODEL_MATRIX[3].xyz;
	float far = distance(here.xz, pip.xz);
	float open_ = smoothstep(34.0, 15.0, far);
	open_ = open_ + 0.10 * sin(open_ * 3.14159 * 2.0);            // overshoots, and comes back
	float reach = 5.3 * UV.x * (1.0 - 0.10 * abs(sin(UV.y * 3.14159 * 6.0)) * step(0.9, UV.x) * open_);
	float shut = 1.50 + 0.02 * UV.y;                               // folded up the mast
	float wide = mix(0.12, 1.60, UV.y);                            // and spread from the boom to straight up
	float a = mix(shut, wide, clamp(open_, 0.0, 1.1));
	float belly = open_ * (0.55 + 0.12 * sin(clock * 0.9 + here.x)) * sin(UV.y * 3.14159) * sin(UV.x * 2.4);
	float fold = (1.0 - open_) * 0.14 * (mod(floor(UV.y * 6.0 + 0.5), 2.0) * 2.0 - 1.0) * UV.x;
	VERTEX = vec3(-cos(a) * reach, sin(a) * reach, belly + fold + VERTEX.z);
	tint = COLOR.rgb;
	shade = 0.80 + 0.2 * sin(UV.y * 6.28318 * 3.0 + 1.0) * (0.4 + 0.6 * open_) * 0.5 + 0.12 * UV.x;
}

void fragment() {
	float rib = step(abs(fract(UV.y * 6.0 + 0.5) * 2.0 - 1.0), 0.13);
	vec3 c = tint * shade;
	c = mix(c, vec3(0.43, 0.25, 0.20), rib * step(0.05, UV.x));
	c = mix(c, vec3(1.0, 0.78, 0.30) * 0.95, step(0.965, UV.x));
	ALBEDO = mix(c, c * vec3(0.24, 0.26, 0.44) + tint * vec3(0.16, 0.10, 0.04), night);
}
