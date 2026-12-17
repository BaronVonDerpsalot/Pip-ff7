shader_type canvas_item;
render_mode unshaded;
uniform sampler2D dye : filter_linear, repeat_disable;
uniform vec2 texel;
uniform float neon = 0.0;
uniform float bloom = 0.3;
uniform float bloom_threshold = 0.6;
uniform vec3 bg_color : source_color = vec3(0.03, 0.03, 0.05);
void fragment() {
	vec3 c = texture(dye, UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	// neon: bright outlines where the dye changes quickly
	float gx = dot(texture(dye, UV + vec2(texel.x, 0)).rgb - texture(dye, UV - vec2(texel.x, 0)).rgb, vec3(0.333));
	float gy = dot(texture(dye, UV + vec2(0, texel.y)).rgb - texture(dye, UV - vec2(0, texel.y)).rgb, vec3(0.333));
	float edge = clamp(length(vec2(gx, gy)) * 6.0, 0.0, 1.0);
	vec3 outc = c + neon * edge * (vec3(1.0) * 0.8 + c);
	// cheap bloom: 8 taps, thresholded
	vec3 b = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982;
		vec3 s = texture(dye, UV + vec2(cos(a), sin(a)) * texel * 6.0).rgb;
		b += max(s - vec3(bloom_threshold), vec3(0.0));
	}
	outc += b * 0.125 * bloom * 3.0;
	outc = bg_color + outc;
	COLOR = vec4(outc, 1.0);
}
