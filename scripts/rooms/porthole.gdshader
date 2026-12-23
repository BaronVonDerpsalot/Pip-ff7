shader_type spatial;
render_mode unshaded;
// What a porthole of the beached cabin looks out on: the beach, or once it is off, the sea. The horizon stays level while the
// room tips.
uniform float tilt = 0.0;
uniform float afloat = 0.0;
uniform float along = 0.0;   // which porthole, so the waves run on from one to the next

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (length(p) > 1.0) {
		discard;
	}
	float c = cos(tilt);
	float s = sin(tilt);
	vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	q.x += along;
	q.y += along * tan(tilt) * 1.0;
	vec3 sky = mix(vec3(0.99, 0.86, 0.66), vec3(0.45, 0.74, 0.86), smoothstep(0.15, -0.95, q.y));
	float puff = sin(q.x * 2.3 + TIME * 0.06) * 0.12 + sin(q.x * 5.1 - 1.0) * 0.05;
	sky = mix(sky, vec3(1.0, 0.97, 0.9), step(abs(q.y + 0.42 - puff * 0.4), 0.09 + puff * 0.6));
	float sand_top = 0.22 + sin(q.x * 1.7) * 0.05;
	vec3 col = sky;
	col = mix(col, vec3(0.36, 0.62, 0.7), step(0.12, q.y));                       // the far sea
	vec3 sand = mix(vec3(0.93, 0.8, 0.56), vec3(0.8, 0.64, 0.42), step(0.55 + 0.05 * sin(q.x * 9.0), q.y));
	float wave = 0.2 + 0.07 * sin(q.x * 4.0 + TIME * 1.4) + 0.03 * sin(q.x * 9.0 - TIME * 2.1);
	vec3 sea = mix(vec3(0.3, 0.62, 0.72), vec3(0.18, 0.46, 0.6), step(wave + 0.32, q.y));
	sea = mix(sea, vec3(0.95, 0.99, 1.0), step(abs(q.y - wave), 0.03));
	col = mix(col, mix(sand, sea, afloat), step(mix(sand_top, wave, afloat), q.y));
	col = mix(col, vec3(0.2, 0.16, 0.15), step(0.95, length(p)));
	ALBEDO = col;
}
