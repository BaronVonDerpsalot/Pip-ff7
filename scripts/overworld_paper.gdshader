shader_type canvas_item;
// The overworld's inked paper map (THE-145): drawn from one baked picture of the land (R height, G road, B trees,
// A whether the land was mapped) and a fog image that fills in as Pip walks. Contours, water hatching, roads and
// tree stipple are made here, so they stay sharp however far the map is zoomed. Unseen land is blank paper.

uniform sampler2D data : filter_linear, repeat_disable;
uniform sampler2D wash : filter_linear, repeat_disable;
uniform sampler2D fog : filter_linear, repeat_disable;
uniform vec2 view_centre = vec2(0.5);
uniform vec2 view_span = vec2(1.0);
uniform vec2 map_px = vec2(300.0, 200.0);
uniform float metres_per_px = 4.0;
uniform float round_map = 0.0;
uniform vec3 paper : source_color = vec3(0.93, 0.87, 0.73);
uniform vec3 ink : source_color = vec3(0.17, 0.12, 0.09);
uniform vec3 water_ink : source_color = vec3(0.22, 0.40, 0.52);
uniform vec3 road_ink : source_color = vec3(0.62, 0.34, 0.16);
uniform vec3 tree_ink : source_color = vec3(0.22, 0.38, 0.22);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 17.3)); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 q = UV - 0.5;
	vec2 m = view_centre + q * view_span;
	vec2 world = m * map_px * metres_per_px;
	float pn = vnoise(world * 0.12) * 0.5 + vnoise(world * 0.6) * 0.5;
	vec3 base = paper * (0.93 + 0.1 * pn);
	vec4 d = texture(data, m);
	float h = d.r * 33.0 - 3.0;
	vec2 e = 1.0 / map_px;
	float hx = texture(data, m + vec2(e.x, 0.0)).r - texture(data, m - vec2(e.x, 0.0)).r;
	float hy = texture(data, m + vec2(0.0, e.y)).r - texture(data, m - vec2(0.0, e.y)).r;
	float shade = clamp(-(hx + hy) * 6.0, -0.5, 0.5);
	vec3 col = base * mix(vec3(1.0), texture(wash, m).rgb * 1.2, 0.42);
	col *= 1.0 + shade * 0.45;
	// contours every two metres, fainter than the roads
	float hc = h * 0.5;
	float fw = max(fwidth(hc), 0.002);
	float f = fract(hc);
	float cd = min(f, 1.0 - f);
	float contour = 1.0 - smoothstep(0.0, fw * 1.3, cd);
	// water: below the flat, with hatching and a shore line
	float sea = 1.0 - smoothstep(-0.1, 0.1, h);
	float hatch = 1.0 - smoothstep(0.1, 0.22, abs(fract(world.y * 0.18 + pn * 0.8) - 0.5));
	vec3 wcol = mix(col, water_ink * 1.5 + 0.25, 0.5);
	wcol = mix(wcol, water_ink, hatch * 0.4);
	col = mix(col, wcol, sea);
	float shore = 1.0 - smoothstep(0.0, max(fwidth(h), 0.01) * 1.4, abs(h));
	col = mix(col, ink, contour * 0.22 * (1.0 - sea));
	col = mix(col, ink, shore * 0.6);
	// roads: an ink outline round a brown fill
	float g = d.g;
	float outline = smoothstep(0.38, 0.45, g) * (1.0 - smoothstep(0.5, 0.58, g));
	float fill = smoothstep(0.5, 0.58, g);
	col = mix(col, ink, outline * 0.75);
	col = mix(col, road_ink, fill * 0.8);
	// trees: stipple dots on a 9 m grid wherever the baked tree weight is high
	vec2 tp = world / 9.0;
	vec2 cell = floor(tp);
	vec2 jitter = hash2(cell) * 0.5 + 0.25;
	float tb = texture(data, (cell + 0.5) * 9.0 / (map_px * metres_per_px)).b;
	float dot_r = length(fract(tp) - jitter);
	float tree = (1.0 - smoothstep(0.17, 0.24, dot_r)) * step(0.3, tb) * (1.0 - sea) * (1.0 - fill);
	col = mix(col, tree_ink, tree * 0.85);
	// unseen land stays blank paper, with a ragged edge
	float seen = texture(fog, m).r;
	float reveal = smoothstep(0.42, 0.58, seen + (pn - 0.5) * 0.3) * smoothstep(0.2, 0.6, d.a);
	col = mix(base * 0.97, col, reveal);
	float alpha = 1.0;
	if (round_map > 0.5) {
		float r = length(q) * 2.0;
		alpha = 1.0 - smoothstep(0.985, 1.0, r);
		col = mix(col, ink, smoothstep(0.93, 0.945, r) * (1.0 - smoothstep(0.975, 0.985, r)));
		col = mix(col, ink, smoothstep(0.975, 0.985, r) * 0.0);
	} else {
		float b = max(abs(q.x), abs(q.y)) * 2.0;
		col = mix(col, ink, smoothstep(0.985, 0.99, b));
	}
	COLOR = vec4(col, alpha);
}
