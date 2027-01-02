shader_type spatial;
// A lily that opens when it is dark (NightLilies). UV2.x is the part: 0 the pad, .25 the outer petals, .5 the inner, 1 the light; UV2.y is which
// way round a petal grows. INSTANCE_CUSTOM: when it opens, how it bobs, where its bed is, how big it is.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque, shadows_disabled;

uniform float night = 0.0;
uniform float level = 0.0;
varying flat float part;
varying float open;
varying vec3 tint;

void vertex() {
	part = UV2.x;
	tint = COLOR.rgb;
	open = smoothstep(INSTANCE_CUSTOM.x * 0.6 + 0.1, INSTANCE_CUSTOM.x * 0.6 + 0.4, night);
	float afloat = step(INSTANCE_CUSTOM.z, level);
	float y = max(level, INSTANCE_CUSTOM.z) + 0.04 + afloat * 0.03 * sin(TIME * 0.9 + INSTANCE_CUSTOM.y * 40.0);
	vec3 v = VERTEX;
	if (part > 0.2 && part < 0.6) {
		float inner = step(0.4, part);
		float a = UV2.y;
		float lean_ = mix(0.10, 1.25 - 0.45 * inner, open);
		float curl = lean_ + UV.y * mix(-0.15, 0.25, open);
		float len = mix(0.55, 0.50, inner) * mix(0.8, 1.0, open);
		float wide = UV.x * mix(0.20, 0.27, open);
		vec3 out_ = vec3(cos(a), 0.0, sin(a));
		vec3 across = vec3(-sin(a), 0.0, cos(a));
		v = out_ * (sin(curl) * UV.y * len + 0.05) + across * wide + vec3(0.0, cos(curl) * UV.y * len + 0.03, 0.0);
	}
	VERTEX = v;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.y = y + (world.y - MODEL_MATRIX[3].y);
	vec4 eye = VIEW_MATRIX * world;
	if (part > 0.9) {
		vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].x, y + 0.25 * INSTANCE_CUSTOM.w, MODEL_MATRIX[3].z, 1.0);
		eye = mid + vec4(UV * INSTANCE_CUSTOM.w * 1.7 * (0.02 + open), 0.0, 0.0);
	}
	POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
	if (part < 0.2) {
		ALBEDO = mix(vec3(0.30, 0.44, 0.22), vec3(0.05, 0.10, 0.10), night) + tint * open * 0.22 * (1.0 - UV.y);
		ALPHA = 1.0;
	} else if (part < 0.6) {
		vec3 day = mix(vec3(0.42, 0.56, 0.30), tint, UV.y * 0.8 + 0.1);
		ALBEDO = mix(day, mix(vec3(1.0, 0.95, 0.75), tint, smoothstep(0.0, 0.8, UV.y)) * 1.15, max(open, 0.0)) * mix(1.0, mix(0.22, 1.0, open), night);
		ALPHA = 1.0;
	} else {
		float d = length(UV);
		ALBEDO = mix(tint, vec3(1.0, 0.95, 0.8), smoothstep(0.5, 0.0, d));
		ALPHA = pow(max(1.0 - d, 0.0), 2.2) * 0.62 * open;
	}
}
