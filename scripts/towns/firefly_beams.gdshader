// Firefly's light hanging in the mist (THE-452, firefly_light.gd): one box round her, drawn from the inside, that adds up her light along each line
// of sight. What stands in the way is looked up in `blocked`, a strip holding how far she can see in every direction round her, so the trunks cut
// it into beams without asking the real shadows. No volumetric fog: a handful of steps, one look-up each. All in the box's own metres, her at 0.
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D blocked : filter_nearest, repeat_enable;   // r this direction, g the next one round
uniform vec3 colour = vec3(1.0, 0.8, 0.45);
uniform float strong = 0.0;
uniform float reach = 12.0;
uniform float ground = -1.7;   // how far below her the ground is
uniform int steps = 14;
const float TOP = 4.5;         // metres of mist over the ground
varying flat vec3 eye;
varying vec3 at;

void vertex() {
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	at = VERTEX;
}

void fragment() {
	vec3 way = normalize(at - eye);
	float z = texture(scene_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float b = dot(eye, way);
	float h = b * b - dot(eye, eye) + reach * reach;
	vec2 slab = (vec2(ground - 0.6, ground + TOP) - eye.y) / (abs(way.y) < 0.0001 ? 0.0001 : way.y);
	float from = max(max(-b - sqrt(max(h, 0.0)), 0.0), min(slab.x, slab.y));
	float to = min(min(-b + sqrt(max(h, 0.0)), length(seen.xyz / seen.w)), max(slab.x, slab.y));
	float sum = 0.0;
	if (h > 0.0 && to > from) {
		float stride = (to - from) / float(steps);
		float round_ = float(textureSize(blocked, 0).x);
		float t = from + stride * fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < steps; i++) {
			vec3 p = eye + way * t;
			float off = length(p);
			float turn = atan(p.z, p.x);
			float x = turn / TAU * round_ - 0.5;
			vec2 wall = textureLod(blocked, vec2((floor(x) + 0.5) / round_, 0.5), 0.0).rg;
			vec2 open = step(vec2(length(p.xz)), wall);
			float fade = 1.0 - off / reach;
			float ray = 0.5 + 0.5 * sin(turn * 13.0 + TIME * 0.21 + 1.7 * sin(turn * 4.0 - TIME * 0.13));
			float streak = mix(1.0, 0.72 + 0.55 * ray * ray, smoothstep(0.5, 3.5, off));   // rays of her own, where no trunk makes them
			float low = max(1.0 - max(p.y - ground, 0.0) / TOP, 0.0);
			float drift = 0.8 + 0.2 * sin(p.x * 0.8 + TIME * 0.35) * sin(p.z * 0.7 - TIME * 0.27);
			sum += mix(open.x, open.y, fract(x)) * max(fade, 0.0) * fade * low * low * (0.25 + 0.75 * smoothstep(0.0, 3.0, off)) / (1.0 + 0.03 * off * off) * streak * drift;
			t += stride;
		}
		sum *= stride;
	}
	ALBEDO = colour * sum * strong;
}
