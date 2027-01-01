shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
// Tidesend's water (THE-354): still and tea-brown where you look down into it, the morning sky where you look along it, darker by the banks
// where trees and houses would stand in it. UV.x is metres from the shore and UV.y the height of the bed; the depth comes from each spot's own
// height, so one part of a harbour can be drawn at another level than the rest. Works in every renderer and reads nothing from the screen.
#include "res://scripts/towns/tidesend_sky.gdshaderinc"
#include "res://scripts/towns/tidesend_ripples.gdshaderinc"
uniform float star_mirror = 1.0;      // the night sky in the water; 0 on slow machines
uniform float ripples = 0.0;          // light on the bed: only the clear ponds have it (TownEffects)
uniform vec3 sun_now = vec3(1.0);
uniform vec3 tea_shallow : source_color = vec3(0.60, 0.46, 0.26);
uniform vec3 tea_deep : source_color = vec3(0.27, 0.25, 0.14);
uniform vec3 bank_shade : source_color = vec3(0.35, 0.38, 0.23);
uniform vec3 lap : source_color = vec3(0.95, 0.91, 0.77);
uniform vec2 home = vec2(0.0);        // as in tidesend_ground.gdshader
uniform sampler2D wakes : filter_linear, repeat_disable;   // steps in the shallows, from above (TownTracks): r rings, g the light they wake
uniform vec3 wakes_at = vec3(0.0);    // its corner, and metres a side; 0 for none
uniform float glow_on = 0.0;          // whether the sea lights up at night
uniform vec3 glow_blue : source_color = vec3(0.10, 0.62, 1.0);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float depth = world.y - UV.y;
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	float off = length(world - CAMERA_POSITION_WORLD);
	float calm = 1.0 / (1.0 + off * 0.02);
	vec2 a = texture(sky_paint, world.xz * vec2(0.045, 0.07) + vec2(TIME * 0.006, TIME * 0.004)).rg;
	vec2 b = texture(sky_paint, world.zx * 0.11 - vec2(TIME * 0.009, 0.0)).gr;
	vec2 stir = (a + b - 1.0) * 0.11 * calm;
	vec3 mirror = reflect(look, normalize(vec3(stir.x, 1.0, stir.y)));
	vec3 up = normalize(vec3(mirror.x, abs(mirror.y) + 0.02, mirror.z));
	float pixel = clamp(length(fwidth(up)), 0.0004, 0.02);
	vec3 sky = morning(up, TIME);
	if (stars * star_mirror > 0.0) {
		sky = mix(sky, night_sky(sky, up, pixel, TIME), smoothstep(4.0, 26.0, off) * star_mirror);   // at his feet they were worms
	}
	// the bank and what grows on it, upside down and pulled into streaks
	float shore = UV.x + (a.g - 0.5) * 3.0;
	sky = mix(sky, bank_shade, (1.0 - smoothstep(0.5, 7.0, shore)) * 0.62);
	vec3 tea = mix(tea_shallow, tea_deep, smoothstep(0.1, 1.7, depth));
	if (ripples > 0.0) {   // laid on the bed, not on the water: it slides under as you walk
		vec2 bed = world.xz + look.xz * depth / max(-look.y, 0.25);
		tea += vec3(0.62, 0.66, 0.42) * sun_now * ripple_light(bed, TIME) * ripples * smoothstep(0.03, 0.3, depth) * (1.0 - 0.6 * smoothstep(0.6, 1.8, depth)) * calm;
	}
	float along = pow(1.0 - clamp(-look.y, 0.0, 1.0), 2.2);
	vec3 c = mix(tea, sky, clamp(0.10 + 0.86 * along, 0.0, 0.93));
	// slow rings of light, few and thin
	float ring = abs(a.r + b.g * 0.35 - 0.68);
	c = mix(c, lap, (1.0 - smoothstep(0.004, 0.012, ring)) * 0.28 * calm);
	// the edge laps at the mud
	float edge = depth + 0.02 * sin(TIME * 0.9 + world.x * 0.7 + world.z * 0.5) + (a.g - 0.5) * 0.05;
	c = mix(c, lap, (1.0 - smoothstep(0.035, 0.06, edge)) * 0.55);
	float solid = mix(0.62, 0.97, smoothstep(0.05, 0.9, depth + along * 0.4));
	float night = glow_on * stars;
	vec2 in_ = (world.xz - home - wakes_at.xy) / max(wakes_at.z, 0.01);
	vec2 wake = wakes_at.z > 0.0 && in_ == clamp(in_, 0.0, 1.0) ? textureLod(wakes, in_, 0.0).rg : vec2(0.0);
	c = mix(c, lap, wake.r * 0.62 * (1.0 - night));
	solid = max(solid, wake.r * 0.8);
	if (night > 0.0) {
		// specks that come and go in it, and the last of every wave lit up as it breaks on the sand
		float speck = smoothstep(0.55, 0.75, texture(sky_paint, world.xz * 0.9 + a * 0.3).b);
		float swell = texture(sky_paint, world.xz * 0.05 + vec2(TIME * 0.015, TIME * -0.011)).r;
		float line = abs(edge - 0.035 - 0.03 * sin(TIME * 0.45 + swell * 9.0));   // it runs up the sand and back
		float surf = (1.0 - smoothstep(0.004, 0.020, line)) * smoothstep(0.42, 0.62, swell) * (0.45 + 0.8 * speck) * step(0.0, depth);
		float g = wake.g * (0.75 + 0.9 * speck) + surf * 0.55;
		c = c * (1.0 - 0.5 * clamp(g, 0.0, 1.0)) + (glow_blue * g + vec3(0.35, 0.55, 0.6) * g * g * 0.7) * 2.2 * night;
		solid = max(solid, clamp(g, 0.0, 1.0));
	}
	ALBEDO = c;
	ALPHA = solid;
}
