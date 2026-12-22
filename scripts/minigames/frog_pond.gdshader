shader_type spatial;
// The frog duet's pond: flat painted water, lighter round the stage, with slow bands and a ring that runs out from
// a lily pad each time its frog croaks or Pip answers it (scripts/minigames/frog_duet.gd sets `rings`).
render_mode unshaded, shadows_disabled;

uniform vec4 near_colour : source_color = vec4(0.36, 0.62, 0.62, 1.0);
uniform vec4 far_colour : source_color = vec4(0.13, 0.33, 0.42, 1.0);
uniform vec4 glint : source_color = vec4(0.72, 0.9, 0.84, 1.0);
// One ring per frog: its middle on the water (x, z) and its age in seconds (negative = none).
uniform vec3 rings[4];

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec3 c = mix(near_colour.rgb, far_colour.rgb, smoothstep(1.0, 9.5, length(at * vec2(1.0, 1.25))));
	float wave = sin(at.x * 1.3 + sin(at.y * 2.1 + TIME * 0.35) * 1.4) * sin(at.y * 3.4 - TIME * 0.5 + sin(at.x * 0.9) * 1.2);
	c = mix(c, glint.rgb, smoothstep(0.86, 0.9, wave) * 0.22);
	for (int i = 0; i < 4; i++) {
		float age = rings[i].z;
		if (age >= 0.0 && age < 1.4) {
			float d = abs(distance(at, rings[i].xy) - (0.8 + age * 1.3));
			c = mix(c, glint.rgb, (1.0 - smoothstep(0.03, 0.06, d)) * (1.0 - age / 1.4) * 0.8);
		}
	}
	ALBEDO = c;
}
