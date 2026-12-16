shader_type canvas_item;
render_mode unshaded;
// Draws an animated pool over the painted one. The pool is found from the painting's own blue
// pixels, so the island, bridge and banks stay as painted.
uniform sampler2D paint : filter_linear, repeat_disable;
uniform sampler2D dye : filter_linear, repeat_disable;
uniform vec2 centre_px = vec2(672.0, 384.0);
uniform float half_ground_px = 330.0;
uniform float squash = 0.74;
uniform vec2 picture_px = vec2(1344.0, 768.0);
uniform vec4 pool_box = vec4(380.0, 270.0, 930.0, 580.0);
uniform vec2 texel;
uniform float foam_gain = 1.4;
uniform float ink = 0.35;
// Radiating arcs: short curved strokes that run round the centre, like pieces of ripple rings,
// in nested groups that travel outward. Drawn on the ground plane, then squashed to the painting.
uniform bool streaks_on = true;
uniform int streak_count = 10;         // arc groups round the circle
uniform float streak_speed = 60.0;     // ground px per second, outward
uniform float streak_width = 4.5;      // ground px
uniform float streak_length = 0.7;     // share of its slot of the circle that an arc fills
uniform float streak_gap = 16.0;       // ground px between the arcs of a group
uniform int streak_group = 3;          // arcs per group
uniform float streak_fade = 0.004;     // opacity lost per px of distance
uniform float streak_curl = 0.0;       // radians the groups drift round the circle per px outward
uniform float streak_opacity = 0.9;
uniform float feat_scale = 0.6;        // size of waves, arcs and ink lines: smaller reads as a smaller pool
uniform float water_opacity = 0.75;    // 1 hides the painted pool bottom, lower lets it show through
uniform vec4 streak_color : source_color = vec4(1.0, 0.88, 0.5, 1.0);
float hash11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float streak_alpha(vec2 gp) {
	float d = length(gp);
	float a = atan(gp.y, gp.x) - streak_curl * d + 3.14159265;
	float sector = 6.2831853 / float(streak_count);
	float idx = floor(a / sector);
	float local = a / sector - idx;
	float centre = 0.5 + (hash11(idx + 1.0) - 0.5) * (1.0 - streak_length) * 0.8;
	float u = abs(local - centre) / (0.5 * streak_length);     // 0 at the arc's middle, 1 at its ends
	if (u >= 1.0) return 0.0;
	float spd = streak_speed * (0.75 + 0.5 * hash11(idx + 7.0));
	float period = 190.0 * feat_scale * (0.8 + 0.5 * hash11(idx + 3.0));
	float front = mod(spd * TIME + hash11(idx + 5.0) * period, period);
	float x = mod(d - front, period);                          // distance behind this group's front
	float taper = 1.0 - u * u;
	float w = streak_width * feat_scale * (0.4 + 0.6 * taper);
	float best = 0.0;
	for (int k = 0; k < 4; k++) {
		if (k >= streak_group) break;
		float dist = abs(x - float(k) * streak_gap * feat_scale);
		float line = 1.0 - smoothstep(w * 0.5, w, dist);
		best = max(best, line * (1.0 - 0.3 * float(k)));      // the leading arc is the brightest
	}
	float start = smoothstep(40.0 * feat_scale, 100.0 * feat_scale, d);
	return best * start * exp(-streak_fade * d);
}
void fragment() {
	vec3 p = texture(paint, UV).rgb;
	vec2 px = UV * picture_px;
	float blue = smoothstep(0.12, 0.2, p.b - p.r) * smoothstep(0.03, 0.08, p.g - p.r);
	vec2 b0 = smoothstep(pool_box.xy - 6.0, pool_box.xy + 6.0, px);
	vec2 b1 = 1.0 - smoothstep(pool_box.zw - 6.0, pool_box.zw + 6.0, px);
	float mask = blue * b0.x * b0.y * b1.x * b1.y;
	vec2 g = vec2((px.x - centre_px.x) / (2.0 * half_ground_px) + 0.5, ((px.y - centre_px.y) / squash) / (2.0 * half_ground_px) + 0.5);
	vec3 d = texture(dye, g).rgb;
	float foam = clamp(dot(d, vec3(0.333)) * foam_gain, 0.0, 1.0);
	float gx = dot(texture(dye, g + vec2(texel.x, 0)).rgb - texture(dye, g - vec2(texel.x, 0)).rgb, vec3(0.333));
	float gy = dot(texture(dye, g + vec2(0, texel.y)).rgb - texture(dye, g - vec2(0, texel.y)).rgb, vec3(0.333));
	float edge = clamp(length(vec2(gx, gy)) * 5.0, 0.0, 1.0);
	// banks darker: use how far the painting is from blue neighbours (cheap: just the mask itself)
	vec3 base = mix(vec3(0.15, 0.50, 0.66), vec3(0.24, 0.66, 0.80), 0.5 + 0.5 * sin(px.x * 0.01 + px.y * 0.013 + TIME * 0.4));
	vec3 water = mix(base, vec3(0.20, 0.55, 0.72), smoothstep(0.08, 0.3, foam) * 0.6);
	vec3 res = mix(p, water, mask * water_opacity);              // the painted bottom shows through when < 1
	res = mix(res, vec3(0.86, 0.97, 1.0), smoothstep(0.38, 0.55, foam) * 0.92 * mask);   // foam stays solid
	if (streaks_on) {
		vec2 gp = vec2(px.x - centre_px.x, (px.y - centre_px.y) / squash);
		res = mix(res, streak_color.rgb, clamp(streak_alpha(gp) * streak_opacity, 0.0, 1.0) * mask);
	}
	res = mix(res, vec3(0.06, 0.28, 0.42), edge * ink * mask);
	COLOR = vec4(res, 1.0);
}
