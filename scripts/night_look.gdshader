shader_type spatial;
// The village after dark in three draws (scripts/night_look.gd): the lit panes, the lamps' halos, and the sky's stars and moon.
// Nothing here lights anything: it is all paint, laid over the picture. INSTANCE_CUSTOM.x says when in the evening a light comes on
// (0 first, 1 last), .y what kind of thing it is, .z a seed.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int part = 0;        // 0 panes, 1 lamp halos, 2 stars and the moon
uniform float share = 1.0;   // how much of it is lit now
uniform float strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float margin = 0.45; // metres of glow round a pane

// Forward+ adds light up before the picture's own curve, so the same glow comes out wider and paler there.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float WIDE_GLOW = 0.42;
const vec3 DEEPER = vec3(1.0);
#else
const float WIDE_GLOW = 0.2;
const vec3 DEEPER = vec3(1.0, 0.86, 0.6);
#endif

varying flat vec4 own;
varying flat vec3 col;
varying flat vec2 size;
varying float near;

void vertex() {
	own = INSTANCE_CUSTOM;
	col = COLOR.rgb;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	near = 1.0;
	if (part == 0) {
		float on = step(own.x, share - 0.001);
		vec2 grow = (size + 2.0 * margin) / size;
		VERTEX.xy *= grow * on;
		UV = (UV - 0.5) * grow + 0.5;
		// a shader that sets POSITION anywhere has to set it everywhere
		POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0)));
	} else if (part == 1) {
		vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
		near = smoothstep(2.5, 5.5, length(at));      // the post itself steps aside for the camera here
		at += normalize(-at) * 0.45;                  // in front of the lamp's own glass
		VERTEX = at + vec3(VERTEX.xy * size, 0.0);
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	} else {
		// a direction, not a place: always the same way off, behind everything
		vec3 at = mat3(VIEW_MATRIX) * MODEL_MATRIX[3].xyz;
		vec3 across = normalize(cross(at, vec3(0.0, 1.0, 0.0)));
		vec3 up = normalize(cross(across, at));
		VERTEX = at + across * VERTEX.x * size.x + up * VERTEX.y * size.y;
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
		// the far end of the depth range, which is -1 in Compatibility and 0 in Forward+
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		POSITION.z = POSITION.w * -0.999999;
#else
		POSITION.z = POSITION.w * 0.000001;
#endif
	}
}

float box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec3 light = vec3(0.0);
	float cover = 0.0;
	if (part == 0) {
		vec2 p = (UV - 0.5) * size;
		float soft = max(fwidth(p.x) + fwidth(p.y), 0.004);
		float d = box(p, size * 0.5);
		float inside = 1.0 - smoothstep(-soft, 0.0, d);
		// warmest low in the middle, where the lamp on the table would be
		float warm = 1.0 - 0.45 * clamp(length((p / size - vec2(0.0, 0.18)) * vec2(1.2, 1.0)) * 1.3, 0.0, 1.0);
		float bars = 0.0;
		float bar = clamp(size.x * 0.045, 0.02, 0.05);
		if (own.y < 0.5) {
			float cross_ = min(abs(p.x), abs(p.y + size.y * 0.08));
			if (size.x > size.y * 1.45) {
				cross_ = min(abs(abs(p.x) - size.x / 6.0), abs(p.y + size.y * 0.08));
			}
			bars = 1.0 - smoothstep(bar, bar + soft, cross_);
		} else if (own.y < 1.5) {
			bars = smoothstep(0.35, 0.55, abs(fract(p.y / 0.17) - 0.5) * 2.0);
			bars = max(bars, 1.0 - smoothstep(0.03, 0.03 + soft, abs(p.x)));
		} else if (own.y < 2.5) {
			bars = 0.55;    // an open shop: its shelves show through
			warm *= 0.8;
		} else {
			vec2 g = abs(fract(p / vec2(0.75, 0.6) + 0.5) - 0.5) * vec2(0.75, 0.6);
			bars = 1.0 - smoothstep(0.03, 0.03 + soft, min(g.x, g.y));
		}
		float breathe = 0.94 + 0.06 * sin(TIME * (0.8 + own.z * 1.7) + own.z * 40.0);
		cover = inside * (1.0 - bars);
		light = col * DEEPER * warm * breathe * 1.35 * cover;
		float out_ = pow(clamp(1.0 - max(d, 0.0) / margin, 0.0, 1.0), 2.5);
		light += col * DEEPER * 0.22 * out_ * breathe * (1.0 - cover);
		cover *= strength;
	} else if (part == 1) {
		float r = length(UV - 0.5) * 2.0;
		float a = max(0.0, 1.0 - r);
		light = col * DEEPER * (a * a * WIDE_GLOW + pow(a, 7.0) * 0.5) * near;
	} else if (own.y < 0.5) {
		float a = max(0.0, 1.0 - length(UV - 0.5) * 2.0);
		light = col * a * a * 2.2 * (0.72 + 0.28 * sin(TIME * (0.7 + own.z * 2.2) + own.z * 60.0)) * step(own.x, share);
	} else {
		// the moon: MOON of the card's half width across, the rest its haze
		const float MOON = 0.2;
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		float soft = fwidth(r) + 0.002;
		float disc = 1.0 - smoothstep(MOON - soft, MOON, r);
		vec2 q = p / MOON;
		float seas = smoothstep(0.42, 0.34, length((q - vec2(-0.3, -0.25)) * vec2(1.0, 1.25)));
		seas = max(seas, smoothstep(0.27, 0.2, length(q - vec2(0.3, -0.4))));
		seas = max(seas, smoothstep(0.34, 0.26, length((q - vec2(0.12, 0.35)) * vec2(0.8, 1.2))));
		seas = max(seas, smoothstep(0.13, 0.08, length(q - vec2(-0.5, 0.35))));
		float edge = smoothstep(0.55, 1.0, r / MOON);
		cover = disc;
		light = col * disc * (1.0 - 0.13 * seas - 0.1 * edge);
		float haze = clamp(1.0 - (r - MOON) / (1.0 - MOON), 0.0, 1.0);
		light += col * vec3(0.55, 0.68, 1.0) * (0.34 * pow(haze, 3.0)) * (1.0 - disc);
		cover *= strength;
	}
	ALBEDO = light * tint * strength;
	ALPHA = clamp(cover, 0.0, 1.0);
}
