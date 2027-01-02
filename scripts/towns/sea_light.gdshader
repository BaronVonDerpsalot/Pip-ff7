shader_type spatial;
// The light that lies on a sea floor, on streets the sea has left (SeaLight). UV: metres. COLOR.r: how much of it there is here.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 p = mod(UV * 0.42, 6.28318) - 250.0;
	vec2 i = p;
	float c = 1.0;
	for (int n = 0; n < 3; n++) {
		float t = clock * 0.45 * (1.0 - 3.5 / float(n + 1));
		i = p + vec2(cos(t - i.x) + sin(t + i.y), sin(t - i.y) + cos(t + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + t) / 0.005), p.y / (cos(i.y + t) / 0.005)));
	}
	c = 1.17 - pow(c / 3.0, 1.4);
	float lines = smoothstep(0.35, 0.95, pow(abs(c), 8.0));
	ALBEDO = mix(vec3(1.0, 0.97, 0.78) * 0.30, vec3(0.16, 0.66, 0.90) * 0.62, night) * lines * COLOR.r;
}
