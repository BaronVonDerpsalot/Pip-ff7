shader_type canvas_item;
// The picked row of a menu: a signpost arm with the lamp on it. It is laid over the row and reads the screen behind it, so
// whatever is written there shows on the wood in dark ink.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 extent = vec2(300.0, 54.0);   // the arm, in pixels
uniform float margin = 18.0;               // room round it for the glow
uniform float flash = 0.0;
uniform vec4 keep = vec4(0.0);              // a picture in the row, left as it is: x, y, wide, tall
uniform vec4 wood : source_color = vec4(0.93, 0.62, 0.34, 1.0);
uniform vec4 ink : source_color = vec4(0.20, 0.12, 0.07, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.70, 0.27, 1.0);

varying vec2 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float outside(vec2 p) {
	vec2 h = extent * 0.5;
	vec2 v = p - h;
	vec2 q = abs(v) - h + 4.0;
	float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 4.0;
	float tip = (v.x - h.x + abs(v.y) / h.y * min(extent.y * 0.42, 34.0)) * 0.77;
	return max(box, tip) + 1.0 + 2.0 * (noise(p * 0.05) - 0.5) + 1.2 * (noise(p * 0.2) - 0.5);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local - margin;
	float d = outside(p);
	float a = 1.0 - smoothstep(-0.6, 0.6, d);
	float grain = noise(vec2(p.x * 0.011 + 3.0, p.y * 0.16)) * 0.55 + noise(vec2(p.x * 0.033, p.y * 0.43)) * 0.45;
	vec3 col = wood.rgb * 1.06;
	col = mix(col, wood.rgb * 0.94, smoothstep(0.44, 0.48, grain));
	col = mix(col, wood.rgb * 0.84, smoothstep(0.62, 0.66, grain));
	col = mix(col, vec3(1.0, 0.95, 0.75), flash * 0.7);
	vec3 under = texture(screen, SCREEN_UV).rgb;
	float written = smoothstep(0.42, 0.78, dot(under, vec3(0.30, 0.59, 0.11)));
	col = mix(col, ink.rgb, written * 0.96);
	col = mix(col, col * 0.75, smoothstep(-8.0, -2.0, d));
	col = mix(col, ink.rgb, smoothstep(-3.0, -1.9, d));
	vec2 in_keep = step(keep.xy, p) * step(p, keep.xy + keep.zw);
	col = mix(col, under, in_keep.x * in_keep.y);
	float halo = (0.5 + 0.4 * flash) * pow(clamp(1.0 - d / margin, 0.0, 1.0), 2.0);
	COLOR = vec4(mix(glow.rgb, col, a), max(a, halo) * COLOR.a);
}
