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
// Radiating streaks: drawn dashes that run outward and sweep sideways, like sound waves.
uniform bool streaks_on = true;
uniform int streak_count = 24;
uniform float streak_speed = 70.0;     // ground px per second
uniform float streak_width = 5.0;      // ground px
uniform float streak_length = 120.0;    // ground px
uniform float streak_fade = 0.004;     // opacity lost per px of distance
uniform float streak_curl = 0.003;     // radians of sideways sweep per px
uniform float streak_opacity = 0.9;
uniform vec4 streak_color : source_color = vec4(1.0, 0.88, 0.5, 1.0);
float hash11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float streak_alpha(vec2 gp) {
	float d = length(gp);
	float a = atan(gp.y, gp.x) - streak_curl * d + 3.14159265;
	float sector = 6.2831853 / float(streak_count);
	float idx = floor(a / sector);
	float local = a / sector - idx;
	float centre = 0.25 + 0.5 * hash11(idx + 1.0);
	float perp = abs(local - centre) * sector * max(d, 1.0);
	float spd = streak_speed * (0.7 + 0.6 * hash11(idx + 7.0));
	float period = streak_length * (2.2 + 1.6 * hash11(idx + 3.0));
	float x = mod(d - spd * TIME + hash11(idx + 5.0) * period, period);
	float t = x / streak_length;
	float head = (t < 1.0) ? pow(t, 1.6) : 0.0;            // bright at the leading end, tapering behind
	float w = streak_width * (0.35 + 0.65 * t);
	float line = 1.0 - smoothstep(w * 0.5, w, perp);
	float start = smoothstep(30.0, 90.0, d);                // none right at the centre
	return line * head * start * exp(-streak_fade * d * 1.0) * (1.0 - smoothstep(0.0, 1.0, d * streak_fade * 0.5));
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
	vec3 col = base;
	col = mix(col, vec3(0.20, 0.55, 0.72), smoothstep(0.08, 0.3, foam) * 0.6);
	col = mix(col, vec3(0.86, 0.97, 1.0), smoothstep(0.38, 0.55, foam) * 0.92);
	if (streaks_on) {
		vec2 gp = vec2(px.x - centre_px.x, (px.y - centre_px.y) / squash);
		col = mix(col, streak_color.rgb, clamp(streak_alpha(gp) * streak_opacity, 0.0, 1.0));
	}
	col = mix(col, vec3(0.06, 0.28, 0.42), edge * ink);
	COLOR = vec4(mix(p, col, mask), 1.0);
}
