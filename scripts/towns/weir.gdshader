shader_type spatial;
// Water coming over a sill (Weir). UV.x across it, UV.y down it, UV2.x how steep it is there; or, with UV2.y 1, the rainbow in its spray.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	if (UV2.y > 0.5) {
		float across = UV.y;
		vec3 bow = clamp(abs(mod(across * 0.82 * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
		ALBEDO = mix(bow, vec3(0.75, 0.9, 1.0), night * 0.7);
		ALPHA = sin(across * 3.14159) * smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * mix(0.34, 0.12, night) * (0.85 + 0.15 * sin(clock * 0.8 + UV.x * 9.0));
	} else {
		float run = UV.y - clock * (0.5 + 1.1 * UV2.x);
		float long_ = noise(vec2(UV.x * 46.0, run * 1.4)) * 0.6 + noise(vec2(UV.x * 110.0, run * 2.6)) * 0.4;
		float foam = smoothstep(0.56, 0.62, long_ + UV2.x * 0.16) ;
		float shade = smoothstep(0.35, 0.42, long_);
		vec3 water = mix(vec3(0.22, 0.52, 0.53), vec3(0.42, 0.75, 0.70), shade);
		vec3 col = mix(water, vec3(0.96, 0.98, 0.94), foam * (0.35 + 0.65 * UV2.x));
		ALBEDO = mix(col, col * vec3(0.20, 0.42, 0.62) + vec3(0.0, 0.10, 0.13) * (0.5 + shade) * UV2.x, night);
		ALPHA = 1.0;
	}
}
