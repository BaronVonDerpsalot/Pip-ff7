shader_type spatial;
render_mode specular_disabled;
// The floor of every square, street, lane and winding road in the 3D districts (THE-309). One surface instead of stacked
// discs and slabs: each patch knows all the roads and circles near it (scripts/road_ground.gd passes them in), measures how
// far a point is from the nearest stones and the nearest bare earth, and paints from that. So two patches that overlap paint
// the same picture, a road's mouth rounds off into its circle, stones come and go one whole stone at a time, and the earth
// frays into the same grass the land around it has (ground_common.gdshaderinc).

#include "res://scripts/ground_common.gdshaderinc"

const int MOST = 40;
uniform int road_n = 0;
uniform vec4 road_at[40];      // from (x, z) to (x, z), metres; a circle's two ends are the same point
uniform vec4 road_size[40];    // half width of the bare earth, of the stones (below 0: none), 0 circle / 1 street / 2 lane, 0
uniform vec4 earth_a[40] : source_color;
uniform vec4 earth_b[40] : source_color;
uniform vec4 stone_a[40] : source_color;
uniform vec4 stone_b[40] : source_color;
uniform vec4 grass_a : source_color = vec4(0.49, 0.61, 0.24, 1.0);
uniform vec4 grass_b : source_color = vec4(0.35, 0.54, 0.2, 1.0);
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;
uniform bool whole = false;    // paints the grass too, instead of leaving it to the land underneath (the stair climb's slope)

const float MOUTH_EARTH = 7.0; // how generously a road's mouth rounds off into a circle, metres
const float MOUTH_STONE = 6.0;
const float STONE_M = 0.47;    // one stone

varying vec3 wpos;
varying vec3 v_earth_a;
varying vec3 v_earth_b;
varying vec3 v_stone_a;
varying vec3 v_stone_b;

float round_min(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float along(vec2 p, vec4 s) {
	vec2 ab = s.zw - s.xy;
	vec2 ap = p - s.xy;
	return length(ap - ab * clamp(dot(ap, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0));
}

// x: metres past the edge of the bare earth (negative on it), y: metres from the middle of the nearest lane
vec2 earth_field(vec2 p) {
	float circle = 1e3;
	float road = 1e3;
	float lane = 1e3;
	for (int i = 0; i < road_n; i++) {
		float d = along(p, road_at[i]);
		if (road_size[i].z < 0.5) {
			circle = min(circle, d - road_size[i].x);
		} else {
			road = min(road, d - road_size[i].x);
			if (road_size[i].z > 1.5) {
				lane = min(lane, d);
			}
		}
	}
	return vec2(round_min(circle, road, MOUTH_EARTH), lane);
}

// metres past the edge of the stones
float stone_field(vec2 p) {
	float circle = 1e3;
	float road = 1e3;
	for (int i = 0; i < road_n; i++) {
		if (road_size[i].y > 0.0) {
			float d = along(p, road_at[i]) - road_size[i].y;
			if (road_size[i].z < 0.5) {
				circle = min(circle, d);
			} else {
				road = min(road, d);
			}
		}
	}
	return round_min(circle, road, MOUTH_STONE);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// each road brings its district's colours, and where two meet they run into each other
	float we = 1e-5;
	float ws = 1e-5;
	v_earth_a = earth_a[0].rgb * we;
	v_earth_b = earth_b[0].rgb * we;
	v_stone_a = stone_a[0].rgb * ws;
	v_stone_b = stone_b[0].rgb * ws;
	for (int i = 0; i < road_n; i++) {
		float w = exp(-0.55 * clamp(along(wpos.xz, road_at[i]) - road_size[i].x, -24.0, 24.0));
		we += w;
		v_earth_a += earth_a[i].rgb * w;
		v_earth_b += earth_b[i].rgb * w;
		if (road_size[i].y > 0.0) {
			ws += w;
			v_stone_a += stone_a[i].rgb * w;
			v_stone_b += stone_b[i].rgb * w;
		}
	}
	v_earth_a /= we;
	v_earth_b /= we;
	v_stone_a /= ws;
	v_stone_b /= ws;
	// the edge lies down on the land, so no step shows where the grass takes over
	VERTEX.y -= 0.085 * smoothstep(-1.5, 1.2, earth_field(wpos.xz).x);
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 field = earth_field(p);
	float ragged = (vnoise(p * 0.42 + 9.0) - 0.5) * 2.0 + (vnoise(p * 1.7) - 0.5) * 1.0;
	float tufts = (vnoise(p * 5.5 + 3.0) - 0.5) * 0.55 + (vnoise(p * 13.0) - 0.5) * 0.35;
	float out_m = field.x + ragged;           // metres past the frayed edge of the earth
	if (!whole && out_m > 1.4) {
		discard;
	}

	// bare earth: broad worn patches, paler where feet have packed it
	float n = vnoise(p * 0.5) * 0.65 + vnoise(p * 3.1) * 0.35;
	vec3 earth = mix(v_earth_a, v_earth_b, smoothstep(0.25, 0.85, n));
	earth = mix(earth, vec3(dot(earth, vec3(0.33))) * vec3(1.0, 0.93, 0.8), 0.22);
	earth = patchy(p, earth, 0.7);
	earth *= 0.95 + 0.1 * vnoise(p * 9.0);
	earth = pebbles(p, earth, smoothstep(-3.5, -0.4, out_m));

	// a country lane: two cart tracks, and grass coming up between them
	float on_lane = 1.0 - smoothstep(4.0, 5.0, field.y);
	float wander = (vnoise(p * 0.2 + 30.0) - 0.5) * 0.9;
	float track = 1.0 - smoothstep(0.25, 0.75, abs(field.y - 1.75 + wander) + (vnoise(p * 2.3) - 0.5) * 0.35);
	earth *= 1.0 - 0.13 * track * on_lane;
	float middle = smoothstep(0.52, 0.6, (1.0 - smoothstep(0.3, 1.3, field.y + wander)) * 0.75 + vnoise(p * 0.33 + 60.0) * 0.55 - 0.32 + tufts * 0.6);

	// grass: closes in from the edge in tufts, thin and trodden first
	vec3 grass = grass_ground(wpos, CAMERA_POSITION_WORLD, grass_a.rgb, grass_b.rgb, dx, dy, out_m > -4.6 || field.y < 5.0);
	float trodden = smoothstep(-2.4, 0.2, out_m + tufts);
	vec3 c = mix(earth, mix(earth, grass, 0.5), trodden * 0.55);
	float green = max(smoothstep(-0.12, 0.12, out_m + tufts * 1.6), middle * on_lane * step(field.x, -1.0) * 0.8);
	float stray = smoothstep(0.62, 0.68, vnoise(p * 1.1 + 80.0) + tufts * 0.45 + 0.22 * smoothstep(-3.5, -0.5, out_m) - 0.12);
	green = max(green, stray * smoothstep(-4.5, -1.0, out_m) * 0.9);

	// stones: each is wholly there or not, by where its own middle lies
	Stone st = stone_at(p / STONE_M);
	st.edge *= STONE_M;
	vec2 mid = st.mid * STONE_M;
	float in_m = stone_field(mid) + (vnoise(mid * 0.5 + 15.0) - 0.5) * 1.6;
	float there = step(smoothstep(-1.7, 1.1, in_m), 0.02 + 0.96 * st.id);
	float worn = smoothstep(-2.6, 0.6, in_m);
	float fade = clamp((STONE_M / max(abs(dx.x) + abs(dx.y) + abs(dy.x) + abs(dy.y), 1e-4) - 2.5) / 6.0, 0.0, 1.0);
	float gap = 0.024 + 0.035 * worn + 0.02 * vnoise(p * 1.7 + 5.0);
	float body = smoothstep(gap, gap + 0.03, st.edge);
	vec3 stone = stone_colour(p, st, mid, STONE_M, v_stone_a, v_stone_b, fade);
	stone = mix(stone, earth, 0.28 * worn + 0.12 * smoothstep(0.55, 0.9, vnoise(p * 0.7 + 44.0)));   // earth trodden over them
	// what lies between: dark earth, moss where it is damp, grass blades at the road's edge
	float damp = smoothstep(0.45, 0.8, vnoise(p * 0.23 + 21.0) * 0.7 + vnoise(p * 1.9) * 0.3);
	vec3 between = mix(mix(earth, stone, 0.35) * 0.66, grass * 0.8, clamp(damp * 0.75 + worn * 0.35, 0.0, 0.85));
	float stony = there * (1.0 - smoothstep(-0.6, 0.5, out_m));

	c = mix(c, grass, green * (1.0 - stony));
	c = mix(c, c * 0.8, stony * (1.0 - body) * worn);
	vec3 paved = mix(between, stone, body);
	paved = mix(mix(between, stone, 0.86), paved, fade);
	// deep in a road the gaps are the road's own; at its edge a loose stone just sits in whatever is there
	c = mix(c, paved, stony * mix(1.0, body, worn));

	ALBEDO = c;
}

#include "res://scripts/toon_light.gdshaderinc"
