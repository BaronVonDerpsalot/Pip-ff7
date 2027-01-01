// Tidesend's night (THE-429): three depths of stars, some of them twinkling, the Milky Way and a shooting star now and then. Shared by the skies and by
// the water that mirrors them. All of it is worked out but the Milky Way, one strip of picture (tools/night_sky/milky.py). TownDusk turns it up.
uniform float stars : hint_range(0.0, 1.0) = 0.0;       // 0 skips all of it
uniform float star_depth : hint_range(0.0, 1.0) = 1.0;  // 0 leaves out the smallest stars, for slow machines
uniform sampler2D milky_way : filter_linear, repeat_enable;
uniform vec3 shoot_from = vec3(0.0, 1.0, 0.0);
uniform vec3 shoot_to = vec3(0.0, 1.0, 0.1);
uniform float shoot = -1.0;                             // how far a shooting star has got, 0 to 1; under 0 there is none

const vec3 BAND_POLE = vec3(0.79771, -0.53960, 0.26924);    // square to the Milky Way, which leans up out of the north-east
const vec3 BAND_HEART = vec3(0.49861, 0.33905, -0.79777);   // where it is brightest: low, ahead of whoever walks in along the causeway

vec4 star_dice(vec3 p) {
	vec4 q = fract(vec4(p.xyzx) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// Thick here and thin there, about 1: stars come in drifts.
float drift(vec3 d) {
	return 1.0 + 0.55 * sin(d.x * 9.1 + 2.0 * sin(d.z * 5.3)) * sin(d.y * 11.3 + 2.0 * sin(d.x * 4.1)) + 0.35 * sin(d.z * 17.0 + 3.0 * sin(d.y * 13.0));
}

// Each sheet of stars is turned its own odd way, so no two have their squares in line, nor any square with the picture.
const mat3 TURN_A = mat3(vec3(0.9029, 0.3871, -0.1878), vec3(-0.3002, 0.8747, 0.3804), vec3(0.3115, -0.2876, 0.9056));
const mat3 TURN_B = mat3(vec3(0.6124, -0.7891, 0.0474), vec3(0.6597, 0.4779, -0.5799), vec3(0.4349, 0.3863, 0.8133));
const mat3 TURN_C = mat3(vec3(0.5536, 0.4192, 0.7195), vec3(-0.7679, 0.5810, 0.2692), vec3(-0.3052, -0.6975, 0.6483));

// The dome as the six sides of a box, with `cells` squares along each and at most one star in a square. `wide` is a pixel, in radians.
vec3 star_sheet(vec3 way, mat3 turn, float cells, float share, float small, float big, float wide, float time) {
	vec3 dir = turn * way;
	vec3 a = abs(dir);
	vec3 p = a.x > a.y && a.x > a.z ? vec3(dir.yz / a.x, dir.x > 0.0 ? 1.0 : 2.0) : (a.y > a.z ? vec3(dir.xz / a.y, dir.y > 0.0 ? 3.0 : 4.0) : vec3(dir.xy / a.z, dir.z > 0.0 ? 5.0 : 6.0));
	vec2 cell = floor(atan(p.xy) * (4.0 / PI) * cells);
	vec4 h = star_dice(vec3(cell + 200.0, p.z * 17.0 + cells));
	if (h.z > share * drift(way)) {
		return vec3(0.0);
	}
	float rank = fract(h.z * 37.0);                  // most are small and faint
	rank *= rank;
	rank *= rank;
	vec2 at = tan((cell + 0.1 + 0.8 * h.xy) / cells * (PI * 0.25));
	float reach = inversesqrt(1.0 + dot(at, at));
	float off = length(vec3(p.xy, 1.0) * inversesqrt(1.0 + dot(p.xy, p.xy)) - vec3(at, 1.0) * reach);
	float size = mix(small, big, rank);
	float drawn = max(size, wide * 0.9);             // never thinner than the picture can show: it goes faint instead of flickering
	float lit = (1.0 - smoothstep(drawn * 0.35, drawn, off)) * min(1.0, (size * size) / (drawn * drawn) * 1.6) * (0.22 + 0.9 * rank + 0.35 * h.w * h.w);
	float room = 0.15 / cells;                       // the biggest have a glow round them, which ends inside the square
	lit += rank * rank * 0.22 * exp(-off * off / (big * big * 3.5)) * (1.0 - smoothstep(room * 0.4, room, off));
	float restless = step(0.62, fract(h.w * 7.0));   // about a third of them twinkle
	float pace = 1.5 + 5.0 * h.x;
	lit *= 1.0 - restless * 0.75 * smoothstep(-0.2, 1.0, sin(time * pace + h.y * 50.0) * sin(time * pace * 0.37 + h.x * 30.0));
	vec3 hue = h.w < 0.22 ? vec3(1.0, 0.80, 0.58) : (h.w < 0.6 ? vec3(1.0, 0.97, 0.92) : vec3(0.70, 0.83, 1.0));
	return hue * lit;
}

vec3 shooting(vec3 dir, float wide) {
	vec3 way = shoot_to - shoot_from;
	float head = smoothstep(0.0, 1.0, shoot);
	float along = clamp(dot(dir - shoot_from, way) / dot(way, way), max(0.0, head - 0.45), head);
	float tail = clamp(1.0 - (head - along) / 0.45, 0.0, 1.0);
	float off = length(dir - normalize(shoot_from + way * along));
	float thick = max(0.0028 * tail, wide);
	float alive = smoothstep(0.0, 0.12, shoot) * (1.0 - smoothstep(0.7, 1.0, shoot));
	return (vec3(0.80, 0.90, 1.0) * (1.0 - smoothstep(thick * 0.3, thick, off)) * tail * tail * 1.3
			+ vec3(0.45, 0.65, 1.0) * 0.35 * tail * exp(-off * off / 0.00009)) * alive;
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float MILK = 0.62;    // sums its colours as the screen shows them, so a faint glow needs more
const vec3 MILK_EDGE = vec3(0.13, 0.21, 0.50);
const vec3 MILK_HEART = vec3(0.42, 0.40, 0.56);
#else
const float MILK = 0.31;
const vec3 MILK_EDGE = vec3(0.06, 0.13, 0.46);
const vec3 MILK_HEART = vec3(0.29, 0.32, 0.62);
#endif

// One thin streak of glowing gas along a piece of a great circle: `pole` is square to it, `mid` its middle, `half` how far it runs from there.
float streak(vec3 dir, vec3 pole, vec3 mid, float half_way, float thick) {
	float far = dot(normalize(dir - pole * dot(dir, pole)), mid);
	float ends = smoothstep(cos(half_way), 1.0, far);
	if (ends <= 0.0) {
		return 0.0;
	}
	float ripple = 0.035 * sin(dir.x * 7.0 + dir.y * 11.0) + 0.018 * sin(dir.z * 19.0 - dir.y * 23.0);
	float off = (dot(dir, pole) + ripple) / thick;
	float ragged = 0.62 + 0.38 * sin(dir.x * 23.0 + 3.0 * sin(dir.y * 17.0)) * sin(dir.z * 29.0 + 2.0 * sin(dir.x * 13.0));
	return exp(-off * off) * ends * ragged;
}

// A couple of faint streaks, one rose going to violet and one sea-green, away from the Milky Way.
vec3 nebula(vec3 dir) {
	return vec3(0.17, 0.05, 0.15) * streak(dir, vec3(0.2673, 0.9354, 0.2315), vec3(-0.6786, 0.3524, -0.6441), 1.0, 0.06)
			+ vec3(0.02, 0.11, 0.13) * streak(dir, vec3(-0.5534, 0.8302, -0.0671), vec3(0.4806, 0.3837, 0.7888), 0.9, 0.045);
}

// What the night adds to the sky's own colour `under` in the direction `dir`. `wide` is a pixel, in radians.
vec3 night_sky(vec3 under, vec3 dir, float wide, float time) {
	float low = smoothstep(0.0, 0.14, dir.y);         // they drown in the haze over the water
	float lat = dot(dir, BAND_POLE);
	vec3 milk = vec3(0.0);
	if (abs(lat) < 0.5) {
		float lon = atan(dot(dir, cross(BAND_POLE, BAND_HEART)), dot(dir, BAND_HEART)) / TAU;
		milk = textureLod(milky_way, vec2(lon, lat + 0.5), 0.0).rgb;
	}
	vec3 band = mix(MILK_EDGE, MILK_HEART, milk.r * milk.r) * milk.r;
	vec3 c = under * (1.0 - 0.35 * milk.g * stars * low) + band * (1.0 - 0.8 * milk.g) * MILK * stars * low;
	vec3 all = star_sheet(dir, TURN_A, 9.0, 0.34, 0.0026, 0.0062, wide, time) + star_sheet(dir, TURN_B, 26.0, 0.42 + 0.3 * milk.b, 0.0014, 0.0032, wide, time);
	if (star_depth > 0.0) {
		all += star_sheet(dir, TURN_C, 70.0, 0.30 + 0.62 * milk.b, 0.0007, 0.0018, wide, time) * (0.45 + 0.45 * milk.b) * star_depth;
	}
	c += (all + nebula(dir)) * stars * low;
	if (shoot >= 0.0) {
		c += shooting(dir, wide) * stars * low;
	}
	return c;
}

// A young moon where the light comes from: by day the sun is there, a disc as wide as a barn. The dark of it hides the stars behind.
vec3 moon(vec3 c, vec3 bare, vec3 dir, vec3 at, float wide) {
	const float R = 0.040;
	float off = length(dir - at);
	if (dot(dir, at) < 0.9) {
		return c;
	}
	float disc = 1.0 - smoothstep(R - wide, R + wide * 0.5, off);
	vec3 side = normalize(cross(at, vec3(0.0, 1.0, 0.0)));
	float bite = smoothstep(R * 0.90, R * 1.12, length(dir - at - (side * 0.55 + cross(side, at) * 0.35) * R));
	vec3 face = mix(bare + vec3(0.012, 0.016, 0.03), vec3(1.0, 0.95, 0.82), bite);
	return mix(c, face, disc * stars) + vec3(0.30, 0.34, 0.50) * 0.35 * exp(-off * off / 0.007) * (1.0 - disc) * stars;
}
