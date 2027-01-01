shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// A puddle in a lane that holds the town upside down (THE-453, docs/recipes/puddles.md). Nothing is drawn a second time for it: from each spot of the
// water a ray is walked up through the depth of the picture already on screen, and where it meets something that is what the water shows. What isn't
// on the screen is the sky, worked out as the harbour's water does it. The one late puddle leaves Pip himself out and lays `late` over the rest: him
// alone, from under the ground, as he was a second ago (TownLatePip).
// UV.x is metres in from the rim (negative outside it), UV.y the height the water lies at.
#include "res://scripts/towns/tidesend_sky.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform float mirror = 1.0;            // 0: sky only, no ray (Low, and the switch)
uniform float reach = 45.0;            // metres from the camera at which the last of them is gone
uniform vec3 mud : source_color = vec3(0.20, 0.155, 0.11);
uniform vec4 rings[6];                 // where he trod: x, z, when, how hard
uniform float now = 0.0;
uniform sampler2D late : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform float lates = 0.0;             // 1 in the late puddle while it is at work
uniform vec3 pip_at = vec3(0.0, -99.0, 0.0);

const int STEPS = 22;

varying vec3 world;
varying flat float lies;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lies = UV.y;
}

// How far off, in metres, the thing at `uv` on the screen is. Sky is very far.
float off_at(vec2 uv, mat4 inv) {
	float d = textureLod(depths, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	vec4 v = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / max(v.w, 0.000001);
}

vec2 on_screen(vec3 p, mat4 proj) {
	vec4 c = proj * vec4(p, 1.0);
	return c.xy / c.w * 0.5 + 0.5;
}

void fragment() {
	float off = length(VERTEX);
	float brush = texture(sky_paint, world.xz * 0.13).g;
	float blot = texture(sky_paint, world.xz * 0.055 + 0.37).r;
	float inside = UV.x + (brush - 0.5) * 0.45 + (blot - 0.5) * 1.3;
	float wet = smoothstep(-0.30, 0.02, inside) * (1.0 - smoothstep(reach * 0.75, reach, off));
	if (wet <= 0.003) {
		discard;
	}
	float water = smoothstep(0.0, 0.05, inside);

	// hardly stirred, but for where he treads
	vec2 a = texture(sky_paint, world.xz * 0.33 + vec2(TIME * 0.013, TIME * 0.009)).rg - 0.5;
	vec2 stir = a * 0.022;
	float crest = 0.0;
	for (int i = 0; i < 6; i++) {
		float age = now - rings[i].z;
		if (rings[i].w > 0.0 && age < 2.2) {
			vec2 d = world.xz - rings[i].xy;
			float r = length(d);
			float front = r - 0.08 - age * 0.95;
			float wave = sin(front * 26.0) * exp(-front * front * 22.0) * rings[i].w * exp(-age * 2.0);
			stir += d / max(r, 0.01) * wave * 0.16;
			crest += max(wave, 0.0);
		}
	}

	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 up = normalize(vec3(stir.x, 1.0, stir.y));
	vec3 way = reflect(look, up);
	way.y = abs(way.y) + 0.01;
	way = normalize(way);
	vec3 seen = morning(way, TIME);
	if (stars > 0.0) {
		seen = mix(seen, night_sky(seen, way, 0.004, TIME), stars);
	}

	if (mirror > 0.0 && water > 0.0) {
		vec3 ray = mat3(VIEW_MATRIX) * way;
		vec3 from = VERTEX + mat3(VIEW_MATRIX) * vec3(0.0, 0.03, 0.0);
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float t = 0.05;
		float stride = 0.16 * (0.75 + 0.5 * jitter);
		for (int i = 0; i < STEPS; i++) {
			float was = t;
			t += stride;
			stride *= 1.27;
			vec3 p = from + ray * t;
			if (p.z > -0.1) {
				break;
			}
			vec2 uv = on_screen(p, PROJECTION_MATRIX);
			if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
				break;
			}
			float behind = -p.z - off_at(uv, INV_PROJECTION_MATRIX);
			if (behind <= 0.0) {
				continue;
			}
			float lo = was;
			float hi = t;
			for (int k = 0; k < 5; k++) {
				float mid = (lo + hi) * 0.5;
				vec3 q = from + ray * mid;
				if (-q.z > off_at(on_screen(q, PROJECTION_MATRIX), INV_PROJECTION_MATRIX)) {
					hi = mid;
				} else {
					lo = mid;
				}
			}
			vec3 hit = from + ray * hi;
			vec2 at = on_screen(hit, PROJECTION_MATRIX);
			float gap = -hit.z - off_at(at, INV_PROJECTION_MATRIX);
			if (gap > 0.25 + hi * 0.06) {
				continue;   // it went by behind something nearer: look further
			}
			vec3 there = (INV_VIEW_MATRIX * vec4(hit, 1.0)).xyz;
			if (lates > 0.0 && length(there.xz - pip_at.xz) < 0.85 && there.y < pip_at.y + 2.4) {
				continue;   // he isn't there yet
			}
			vec2 edge = smoothstep(vec2(0.0), vec2(0.07, 0.10), at) * smoothstep(vec2(0.0), vec2(0.07, 0.10), 1.0 - at);
			seen = mix(seen, textureLod(screen, at, 0.6).rgb, edge.x * edge.y * mirror);
			break;
		}
	}
	if (lates > 0.0) {
		vec2 at = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
		vec4 him = texture(late, at + vec2(stir.x, stir.y) * 0.35);
		seen = mix(seen, him.rgb / max(him.a, 0.01), him.a * lates);
	}

	vec3 ground = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float along = pow(1.0 - clamp(-look.y, 0.0, 1.0), 1.6);
	float deep = smoothstep(0.0, 0.5, inside);
	vec3 bed = mix(ground * 0.55, mud * (0.25 + dot(ground, vec3(0.6))), 0.35 + 0.4 * deep);
	vec3 pool = mix(bed, seen * vec3(0.93, 0.95, 0.94), clamp(0.46 + 0.5 * along, 0.0, 0.93));
	pool += crest * 0.10 * seen;
	// the lip: a thin dark line of wet earth, which the ground round it fades out of
	vec3 c = mix(ground * mix(1.0, 0.62, wet), pool, water);
	ALBEDO = c;
	ALPHA = wet;
}
