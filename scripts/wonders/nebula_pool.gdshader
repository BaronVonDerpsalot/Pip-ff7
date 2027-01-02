shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
// A nebula pool's surface. By night, black with thin bright threads of every colour in it and stars a long way down. By day, mother-of-pearl over
// deep blue, broken into facets that catch the sun as you walk (the big flashes are nebula_glint.gdshader). UV.x is metres in from the shore.
// One layer, no screen texture and no bloom: what it costs is this shader, once a pixel.
#include "res://scripts/wonders/nebula_paint.gdshaderinc"
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;   // ground_paint_base.png
uniform vec3 sun_way = vec3(-0.5, 0.55, 0.6);
uniform float glitter = 1.0;         // how bright the shards are; 0 takes them off
uniform float keep = 1.0;            // the share of the shards still there: fewer the faster the picture moves (NebulaPool)
uniform vec4 rings[8];               // where he has just stepped: x, z, seconds ago, how hard
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Few are lit at once, and they turn slowly: the glitter must never add up to fast flashing (docs/recipes/nebula-pools.md).
// Shards of mirror: each square of the grid cut corner to corner, both halves facing their own way. How squarely this one throws the light at us.
float facet(vec2 p, vec3 look) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float cut = hash12(cell + 5.1) > 0.5 ? f.x - f.y : f.x + f.y - 1.0;
	float a = hash12(cell + step(0.0, cut) * 71.7);
	float turn = a * 6.283;
	float swing = sin(dot(look.xz, vec2(cos(turn), sin(turn))) * 3.2 + look.y * 4.0 * a + TIME * (0.35 + 0.4 * fract(a * 7.0)) + a * 400.0);
	vec2 rim = min(f, 1.0 - f);
	float stays = smoothstep(0.0, 0.12, keep * 1.12 - fract(a * 53.0));
	return stays * smoothstep(0.95, 1.0, swing) * smoothstep(0.02, 0.10, min(min(rim.x, rim.y), abs(cut) * 0.7));
}

void fragment() {
	float deep = UV.x;
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	float off = length(world - CAMERA_POSITION_WORLD);
	vec2 at = world.xz;
	vec2 push = vec2(0.0);
	float crest = 0.0;
	for (int i = 0; i < 8; i++) {
		float t = rings[i].z;
		if (rings[i].w <= 0.0) { continue; }
		vec2 d = at - rings[i].xy;
		float r = length(d) + 0.001;
		float front = r - t * 0.9;
		float wave = exp(-front * front * 30.0) * exp(-t * 1.3) * rings[i].w;
		push += d / r * wave * 0.28 * sin(front * 16.0);
		crest += wave * 0.6;      // one crest to a ring: a train of them passes any spot faster than three a second
	}
	at += push;
	// slow smoke, folded into itself. Worked out, not read from a picture: a picture's 256 greys show as steps in lines this thin
	vec2 q = at * 0.34 + vec2(TIME * 0.020, TIME * 0.013);
	vec2 a = vec2(noise2(q), noise2(q + 31.7)) - 0.5;
	vec2 b = vec2(noise2(q * 1.9 + a * 2.6 - vec2(TIME * 0.022, 0.0)), noise2(q * 2.1 + a * 2.2 + 17.0)) - 0.5;
	vec2 fluff = texture(clouds, at * 0.11 + b * 0.22).rg - 0.5;
	float fold = a.x * 0.9 + b.y * 0.6;
	float hue = dot(at, vec2(0.040, 0.022)) + fold * 0.85 + b.x * 0.25 + TIME * 0.008;
	vec3 colour = rainbow(hue);

	vec3 c = vec3(0.0);
	if (night > 0.0) {
		float f = fold * 3.3 + b.x * 1.0 + fluff.x * 0.16 + TIME * 0.010;
		float thread = abs(fract(f) - 0.5) * 2.0;
		float px = fwidth(f) * 2.0;
		float fine = smoothstep(0.030 + px * 1.6, 0.0, thread) * min(1.0, 0.045 / (px + 0.02));
		float glow = exp(-thread * 7.5);
		float cloud = smoothstep(-0.12, 0.42, b.x + fluff.y * 0.9);      // here the gas is lit, there it is only black
		vec3 dark = vec3(0.003, 0.003, 0.009) + mix(colour, rainbow(hue + 0.17), 0.4) * cloud * cloud * 0.16;
		c = dark + colour * (glow * 0.22 + fine * 1.15) * (0.10 + 1.1 * cloud) + vec3(0.9, 0.95, 1.0) * fine * cloud * 0.22;
		// stars under it all: they slide as you walk, so it has no bottom
		vec2 under = world.xz + look.xz / max(-look.y, 0.12) * 1.6 + push * 2.0;
		for (int i = 0; i < 2; i++) {
			vec2 p = under * (i == 0 ? 3.1 : 6.3);
			vec2 cell = floor(p);
			float pick = hash12(cell + float(i) * 31.0);
			float near = length(fract(p) - 0.25 - 0.5 * vec2(hash12(cell + 3.3), hash12(cell + 9.1)));
			c += vec3(1.0, 0.95, 0.9) * step(0.80, pick) * smoothstep(0.09, 0.01, near) * (0.25 + pick * pick) / (1.0 + off * off * 0.006) * (1.0 - glow);
		}
		c += colour * exp(-deep * 5.0) * 0.95;      // it is brightest where it is thin, along the shore
		c += (colour * 0.6 + 0.08) * crest;
	}
	if (night < 1.0) {
		float slant = pow(1.0 - clamp(-look.y, 0.0, 1.0), 2.0);
		vec3 film = mix(vec3(dot(colour, vec3(0.3, 0.5, 0.2))), colour, 0.62);
		vec3 day = mix(vec3(0.010, 0.030, 0.120), vec3(0.020, 0.17, 0.29), smoothstep(-0.35, 0.35, fold));
		day += film * (0.13 + 0.34 * slant) * (0.30 + 0.9 * smoothstep(-0.2, 0.35, b.x + fluff.x * 0.5));
		// smashed mirror. Red, green and blue look from a hair apart, so each facet comes out with coloured edges
		vec2 split = look.xz * 0.16;
		float far = 1.0 / (1.0 + off * 0.05);
		for (int i = 0; i < 2; i++) {
			vec2 p = at * (i == 0 ? 6.5 : 15.0) * mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82));
			day += vec3(facet(p - split * 1.6, look), facet(p, look), facet(p + split * 1.6, look)) * (i == 0 ? 4.5 : 2.6) * far * glitter;
		}
		vec3 wave = normalize(vec3(b.y * 0.40 + push.x, 1.0, b.x * 0.40 + push.y));
		float flame = max(dot(reflect(look, wave), normalize(sun_way)), 0.0);
		day += vec3(1.0, 0.92, 0.78) * (pow(flame, 14.0) * 0.12 + pow(flame, 260.0) * 1.2);
		day += (film + 0.3) * crest * 0.7;
		day += vec3(1.0, 0.98, 0.92) * smoothstep(0.10, 0.02, deep + (noise2(at * 5.0 + TIME * 0.2) - 0.5) * 0.12) * 0.5;
		c = mix(day, c, night);
	}
	ALBEDO = shown(c, OUTPUT_IS_SRGB);
	ALPHA = smoothstep(0.0, mix(0.35, 0.10, night), deep) * 0.96;
}
