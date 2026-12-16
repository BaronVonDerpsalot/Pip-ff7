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
	col = mix(col, vec3(0.06, 0.28, 0.42), edge * ink);
	COLOR = vec4(mix(p, col, mask), 1.0);
}
