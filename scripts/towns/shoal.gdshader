shader_type spatial;
// Fish with nothing round them but air (Shoal). Each goes round the loop in `route` behind the one in front, and leaves room for Pip.
// INSTANCE_CUSTOM: where it is along the loop, its place in the shoal across and up, and its own beat. UV.x: 0 at the nose, 1 at the tail; UV.y: fin or body.
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D route : filter_linear, repeat_enable;      // the loop: where, as many metres
uniform float clock = 0.0;
uniform float long_ = 400.0;
uniform float night = 0.0;
uniform vec3 pip;
varying vec3 tint;
varying float flash;

vec3 at(float s) {
	return textureLod(route, vec2(s, 0.5), 0.0).xyz;
}

void vertex() {
	float beat = INSTANCE_CUSTOM.w * 6.28318;
	float s = fract(INSTANCE_CUSTOM.x + clock * 2.3 / long_);
	vec3 p = at(s);
	vec3 on = at(s + 3.0 / long_) - p;
	float turn_ = atan(on.x, on.z);
	vec3 along = vec3(sin(turn_), 0.0, cos(turn_));
	vec3 side = vec3(along.z, 0.0, -along.x);
	// the shoal breathes: draws in to a rope, and opens to a cloud
	float open_ = 0.55 + 0.45 * sin(s * 6.28318 * 5.0 - clock * 0.35);
	float x = (INSTANCE_CUSTOM.y - 0.5) * 7.0 * open_ + 0.5 * sin(clock * 0.9 + beat);
	float y = (INSTANCE_CUSTOM.z - 0.5) * 3.4 * open_ + 0.3 * sin(clock * 1.3 + beat * 2.0);
	p += side * x + vec3(0.0, y, 0.0);
	// and parts round him, as it would round a post
	vec3 off = p - (pip + vec3(0.0, 0.9, 0.0));
	float near = length(off);
	float room = smoothstep(5.0, 0.6, near);
	p += normalize(off + vec3(0.001, 0.3, 0.0)) * room * 2.6;
	p.y = max(p.y, pip.y * 0.0 + 0.35);
	vec3 v = VERTEX;
	v.x += sin(UV.x * 2.6 - clock * (7.0 + 5.0 * room) + beat) * 0.16 * UV.x * UV.x;
	float roll = 0.22 * sin(clock * 0.9 + beat) + room * 0.3;
	vec2 r = vec2(v.x * cos(roll) - v.y * sin(roll), v.x * sin(roll) + v.y * cos(roll));
	float big = length(MODEL_MATRIX[0].xyz);
	vec3 w = p + (side * r.x + vec3(0.0, r.y, 0.0) - along * v.z) * big;
	flash = pow(max(0.0, sin(s * 6.28318 * 9.0 + clock * 1.1 + INSTANCE_CUSTOM.y * 1.5)), 6.0);      // the sun runs down the side of the whole shoal at once
	tint = COLOR.rgb;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float belly = smoothstep(0.35, 0.75, UV.y);
	vec3 day = mix(tint * 0.78, mix(tint, vec3(1.0), 0.34), belly);
	day = mix(day, vec3(1.0, 1.0, 0.94), flash * 0.6);
	vec3 dark = day * vec3(0.16, 0.26, 0.42) + tint * (0.35 + 0.9 * flash);
	ALBEDO = mix(day, dark, night);
	if (UV.x < 0.16 && UV.y > 0.45 && UV.x > 0.07 && UV.y < 0.62) ALBEDO = vec3(0.10, 0.10, 0.16);
}
