shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
// Steam and smoke (THE-317, scripts/town_steam.gd): every puff in town in one draw call. A puff is a quad that works out where it
// is from the clock alone, so nothing is stepped in script. Per puff: INSTANCE_CUSTOM = where in its life it starts, lives a
// second, metres it rises, metres the wind takes it. COLOR = how white (1 steam, 0 smoke), strength, first size / 16, last size / 16.
// The instance's own scale is how far off it can be seen (x) and how near it is gone (y), in metres.

uniform vec3 steam : source_color = vec3(1.0);
uniform float gain = 1.4;   // over 1 by day, or the tone curve turns white grey
uniform vec3 smoke : source_color = vec3(0.6);
uniform vec2 wind = vec2(0.85, 0.35);
uniform sampler2D curls : repeat_enable, filter_linear_mipmap;

varying vec3 tint;
varying float strength;
varying float over_ground;
varying vec2 at;
varying float lit;   // 1 at the top of the puff, 0 underneath
varying vec2 curl_at;

void vertex() {
	float seed = fract(INSTANCE_CUSTOM.x * 37.7);
	float age = fract(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x);
	vec3 from = MODEL_MATRIX[3].xyz;
	float reach = length(MODEL_MATRIX[0].xyz);
	float near = length(MODEL_MATRIX[1].xyz);
	float size = mix(COLOR.b, COLOR.a, sqrt(age)) * 16.0;
	vec3 mid = from;
	mid.y += INSTANCE_CUSTOM.z * (1.0 - (1.0 - age) * (1.0 - age) * 0.6 - 0.4 * (1.0 - age));
	mid.xz += wind * INSTANCE_CUSTOM.w * age * age;
	mid.xz += vec2(sin(age * 5.0 + seed * 40.0), cos(age * 4.3 + seed * 23.0)) * size * 0.16 * age;
	vec4 view = VIEW_MATRIX * vec4(mid, 1.0);
	float off = -view.z;
	strength = COLOR.g * smoothstep(0.0, 0.14, age) * min(1.0, (1.0 - age) * 1.7);
	strength *= smoothstep(near, near * 1.7 + 4.5, off - size * 0.4) * (1.0 - smoothstep(reach * 0.8, reach, off));
	tint = mix(smoke, steam * gain, COLOR.r) * mix(0.9, 1.0, seed);
	float turn = seed * 6.283 + (seed - 0.5) * age * 2.5;
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	lit = corner.y + 0.5;
	view.xy += corner * size * step(0.004, strength);   // a puff nobody can see is no pixels at all
	over_ground = (INV_VIEW_MATRIX * view).y - from.y;
	at = VERTEX.xy * 2.0;
	curl_at = VERTEX.xy * 0.45 + vec2(seed * 7.0, seed * 3.0);
	VERTEX = view.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(at);
	float lump = texture(curls, curl_at).r;
	// the noise eats into the rim, so it is a cloud and not a disc
	float body = 1.0 - smoothstep(0.35, 0.95, r + (0.5 - lump) * 0.8);
	body *= 1.0 - smoothstep(0.8, 1.0, r);
	ALBEDO = tint * mix(vec3(0.74, 0.79, 0.88), vec3(1.05), smoothstep(0.15, 0.85, lit * 0.7 + lump * 0.3));   // a cool underside, so white shows on pale ground
	ALPHA = body * strength * smoothstep(-0.05, 0.7, over_ground);   // no hard line where it meets the ground
}
