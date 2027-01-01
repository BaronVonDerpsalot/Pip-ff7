shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Tidesend's bare ground and its lanes (THE-354): olive grass, lanes of trodden shell and sand with a ragged edge, banks that go from grass to
// weed to mud, and the marks the tide leaves. UV.x is metres inside the nearest lane (negative off it), so the lane and the grass beside it
// are one painting, on the ground and on the lane's own strip alike. `paint` is tools/plank_kit/ground_paint.py's.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec2 home = vec2(0.0);       // where the town's own corner is: the paint goes with the town when it is moved (tidesend.gd)
uniform float level = 0.0;           // where the water is now
uniform float high_tide = 0.75;
uniform vec3 grass_deep : source_color = vec3(0.32, 0.39, 0.25);
uniform vec3 grass_pale : source_color = vec3(0.50, 0.55, 0.34);
uniform vec3 grass_dry : source_color = vec3(0.63, 0.61, 0.39);
uniform vec3 lane_deep : source_color = vec3(0.56, 0.47, 0.36);
uniform vec3 lane_pale : source_color = vec3(0.75, 0.67, 0.53);
uniform vec3 stone_deep : source_color = vec3(0.47, 0.43, 0.37);
uniform vec3 stone_pale : source_color = vec3(0.74, 0.69, 0.59);
uniform vec3 mud : source_color = vec3(0.31, 0.24, 0.18);
uniform vec3 mud_pale : source_color = vec3(0.43, 0.35, 0.26);
uniform vec3 weed : source_color = vec3(0.27, 0.31, 0.15);
uniform vec3 crust : source_color = vec3(0.77, 0.70, 0.53);
uniform vec3 sand_dry : source_color = vec3(0.91, 0.82, 0.64);
uniform vec3 sand_warm : source_color = vec3(0.85, 0.74, 0.55);
uniform vec3 sand_wet : source_color = vec3(0.62, 0.52, 0.40);
uniform vec3 shine : source_color = vec3(0.86, 0.86, 0.76);
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float tracks_on = 0.0;      // dents (TownTracks)
uniform float glow_on = 0.0;        // the sea's light at night, and how much night there is
uniform float stars = 0.0;
uniform sampler2D wakes : filter_linear, repeat_disable;
uniform vec3 wakes_at = vec3(0.0);
uniform vec3 glow_blue : source_color = vec3(0.10, 0.62, 1.0);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;

#include "res://scripts/towns/tracks.gdshaderinc"

varying vec3 world;
varying float up;

// Gravel, near by: loose round stones, x how light the one here is and y how far in from its edge (below 0 is the dirt between them).
vec2 stones(vec2 p) {
	vec2 cell = floor(p);
	vec2 in_cell = fract(p);
	vec2 best = vec2(0.5, -1.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 at = vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(cell + at, vec2(127.1, 311.7)), dot(cell + at, vec2(269.5, 183.3)))) * 43758.5);
			vec2 off = at + 0.2 + h * 0.6 - in_cell;
			float turn = h.y * 6.28;
			off = vec2(off.x * cos(turn) - off.y * sin(turn), (off.x * sin(turn) + off.y * cos(turn)) * 1.35);   // longer than it is wide
			float in_stone = mix(0.30, 0.62, h.x * h.y + 0.25 * h.y) - length(off);
			best = in_stone > best.y ? vec2(fract(h.x * 7.0), in_stone) : best;
		}
	}
	return best;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(home.x, 0.0, home.y);
	up = abs(NORMAL.y);
}

void fragment() {
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// Where he has trodden the whole painting is looked up at the bottom of the dent, so that the sand goes down into it.
	vec2 spot = world.xz;
	float off = length(VERTEX);
	float fine = tracks_on > 0.0 && UV.x < 0.0 ? track_fine(spot, off) : 0.0;
	vec4 trod = fine > 0.0 ? track(spot) : vec4(0.0);
	bool dented = trod.b > 0.004;
	float dent_h = 0.0;
	vec2 dent_slope = vec2(0.0);
	float dent_sun = 1.0;
	if (dented) {
		spot = track_hit(spot, to_eye, fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))));
		trod = track(spot);
		dent_h = track_height(spot);
		const float NIB = 0.014;
		dent_slope = vec2(track_height(spot + vec2(NIB, 0.0)) - track_height(spot - vec2(NIB, 0.0)), track_height(spot + vec2(0.0, NIB)) - track_height(spot - vec2(0.0, NIB))) / (2.0 * NIB);
		dent_sun = track_sun(spot, dent_h);
	}
	float blot = texture(paint, world.xz * 0.019).r;
	vec3 near = texture(paint, spot * 0.12).rgb;
	float speck = texture(paint, spot * 0.31).b;
	float brush = near.g;
	float mix_up = blot * 0.65 + brush * 0.35;

	vec3 grass = mix(grass_deep, grass_pale, smoothstep(0.30, 0.52, mix_up));
	grass = mix(grass, grass_dry, smoothstep(0.62, 0.78, mix_up) * 0.75);

	float in_lane = UV.x - 0.3 + (brush - 0.5) * 1.3 + (blot - 0.5) * 0.8;
	vec3 lane = mix(lane_deep, lane_pale, smoothstep(0.32, 0.6, mix_up) * 0.75 + 0.25 * smoothstep(0.6, 2.2, UV.x));
	lane = mix(lane, crust * 1.12, step(0.86, speck) * 0.7);            // bits of shell
	lane = mix(lane, lane_deep * 0.82, step(speck, 0.06) * 0.6);
	vec3 c = mix(grass, grass_deep * 0.80, smoothstep(-0.45, 0.0, in_lane));   // the turf's dark lip
	c = mix(c, lane, smoothstep(0.0, 0.12, in_lane));

	float h = world.y + (brush - 0.5) * 0.16;
	vec3 bank = mix(mud, mud_pale, smoothstep(0.35, 0.65, mix_up));
	bank = mix(bank, crust, smoothstep(high_tide + 0.06, high_tide + 0.12, h) * (1.0 - smoothstep(high_tide + 0.17, high_tide + 0.22, h)) * 0.75);
	bank = mix(bank, weed, smoothstep(high_tide - 0.42, high_tide - 0.25, h) * (1.0 - smoothstep(high_tide - 0.02, high_tide + 0.04, h)) * 0.8);
	float line = abs(fract(h * 3.3 + blot) - 0.5);                      // older tides, fainter, all the way down
	bank *= 1.0 - 0.13 * smoothstep(0.40, 0.48, line);
	float wet = 1.0 - smoothstep(level + 0.05, level + 0.22, h);
	bank *= 1.0 - 0.25 * wet;
	float grazing = pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 3.0);
	bank = mix(bank, shine, grazing * 0.45 * smoothstep(0.45, 0.7, blot) * (1.0 - smoothstep(0.1, 0.5, h)));   // pools left on the mud
	c = mix(bank, c, smoothstep(high_tide + 0.30, high_tide + 0.42, h));

	// A beach (UV2.x is metres inside one, and 2 more; 0 where a town has none): pale and dry at the top, dark where the sea has just been.
	float in_sand = UV2.x - 2.0 + (brush - 0.5) * 1.8 + (blot - 0.5) * 1.4;
	if (UV2.x > 0.0 && in_sand > -0.3) {
		vec3 sand = mix(sand_warm, sand_dry, smoothstep(0.30, 0.62, mix_up));
		sand = mix(sand, crust * 1.15, step(0.90, speck) * 0.55);
		float ripple = sin((world.z + (brush - 0.5) * 1.6 + sin(world.x * 0.35) * 0.8) * 5.2);   // what the last tide combed into it
		sand *= 1.0 - 0.07 * smoothstep(0.35, 0.8, ripple) * (1.0 - smoothstep(high_tide - 0.5, high_tide, h));
		sand = mix(sand, weed * 1.25, smoothstep(high_tide + 0.02, high_tide + 0.05, h) * (1.0 - smoothstep(high_tide + 0.08, high_tide + 0.12, h)) * step(0.52, speck) * 0.7);
		float damp = 1.0 - smoothstep(level + 0.04, level + 0.5, h);
		sand = mix(sand, sand_wet, damp * 0.75);
		sand = mix(sand, shine, grazing * 0.5 * damp * smoothstep(0.42, 0.7, blot));
		c = mix(c, sand, smoothstep(-0.3, 0.3, in_sand) * (1.0 - smoothstep(0.0, 0.12, in_lane)));
	}

	float in_gravel = UV.y - 2.0 + (brush - 0.5) * 1.6 + (blot - 0.5) * 1.2;
	if (UV.y > 0.0 && in_gravel > -0.25) {
		float far = smoothstep(9.0, 22.0, length(VIEW));   // too small to draw from there: their average
		vec3 dirt = mix(lane_deep, stone_deep, 0.5) * 0.86;
		vec3 stone = mix(dirt, mix(stone_deep, stone_pale, 0.45 + (mix_up - 0.5) * 0.8), 0.72);
		if (far < 1.0) {
			vec2 st = stones(world.xz * 6.5);
			vec3 near_by = mix(stone_deep, stone_pale, 0.2 + floor(st.x * 4.0) * 0.2) * mix(0.80, 1.0, smoothstep(0.02, 0.10, st.y));
			stone = mix(mix(dirt, near_by, smoothstep(-0.02, 0.03, st.y)), stone, far);
		}
		stone *= 1.0 - 0.25 * wet;
		c = mix(c, stone, smoothstep(-0.05, 0.08, in_gravel) * (1.0 - smoothstep(-0.2, 0.0, in_lane)));
	}

	vec3 lit = vec3(0.0);
	float on_soft = 1.0 - smoothstep(-0.25, 0.0, in_lane);
	if (tracks_on > 0.0 && on_soft > 0.0) {
		float over = world.y - level;
		if (fine < 1.0) {   // too far off for holes: darker spots, and a paler rim
			vec4 t = track_far(world.xz) * (1.0 - fine);
			c *= 1.0 - on_soft * 0.55 * clamp(t.r * 1.6, 0.0, 1.0);
			c *= 1.0 + on_soft * 0.25 * t.g;
		}
		if (dented) {
			float keep = on_soft * fine;
			float deep = trod.r * keep;
			// it is damper the further down you go, and trodden sand is darker than loose
			vec3 under = mix(c * vec3(0.66, 0.59, 0.55), sand_wet * 0.74, 0.5 * (1.0 - smoothstep(0.1, 0.8, over)));
			c = mix(c, under, smoothstep(0.0, 0.42, deep));
			c *= mix(1.0, 1.10, trod.g * keep);
			c *= mix(1.0, mix(0.55, 1.0, dent_sun), keep);
			// the sea is not far down: it comes up in the heel first
			float pool = smoothstep(0.004, -0.008, dent_h * keep + over - 0.045) * keep * smoothstep(0.02, 0.10, deep);
			c = mix(c, mix(sand_wet * 0.62, shine, 0.25 + 0.5 * grazing), pool * 0.85);
			dent_slope *= keep * (1.0 - pool) * smoothstep(0.10, 0.45, length(dent_slope));
		}
	}
	if (glow_on * stars > 0.0) {
		vec2 in_ = (world.xz - wakes_at.xy) / max(wakes_at.z, 0.01);
		float g = wakes_at.z > 0.0 && in_ == clamp(in_, 0.0, 1.0) ? textureLod(wakes, in_, 0.0).g : 0.0;
		float over = world.y - level;
		lit = glow_blue * g * (0.35 + 1.5 * step(0.62, speck) * brush) * 2.0 * (1.0 - smoothstep(0.2, 0.5, over)) * glow_on * stars;
	}
	EMISSION = lit;
	ALBEDO = c * mix(0.72, 1.0, smoothstep(0.35, 0.8, up));
	ROUGHNESS = 1.0;
	if (up > 0.6) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));   // gentle slopes stay in one band of light
		if (dented) {
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-dent_slope.x, 0.0, -dent_slope.y, 0.0)).xyz * 1.15);
		}
	}
}

#include "res://scripts/toon_light.gdshaderinc"
