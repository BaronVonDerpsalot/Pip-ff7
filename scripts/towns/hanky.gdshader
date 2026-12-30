shader_type spatial;
// A red spotted handkerchief: held up by somebody in trouble (InTrouble), and round their neck once they have been helped (KitOutfit).
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 red : source_color = vec3(0.80, 0.13, 0.10);
uniform vec3 spot : source_color = vec3(0.99, 0.95, 0.86);
uniform vec3 ink : source_color = vec3(0.23, 0.12, 0.08);
uniform float flap = 0.0;      // metres the far corner waves by; 0 for one that is worn
uniform float spots = 4.0;     // across the cloth, or to a metre of the model when worn
uniform bool worn = false;     // no UVs: the spots go by where on the body they are

varying vec2 cloth;
varying float lit;

void vertex() {
	float out_ = worn ? 0.0 : (UV.x + UV.y) * 0.5;
	float swing = sin(TIME * 11.0 - out_ * 6.0 + (UV.x - UV.y) * 1.5);
	VERTEX.z += swing * flap * out_;
	lit = worn ? 0.94 + 0.12 * NORMAL.y : 1.0 + 0.14 * cos(TIME * 11.0 - out_ * 6.0 + (UV.x - UV.y) * 1.5) * step(0.001, flap);
	cloth = worn ? vec2(VERTEX.x + VERTEX.z * 0.7, VERTEX.y) * spots : UV * spots;
}

void fragment() {
	vec2 cell = cloth + vec2(0.5 * mod(floor(cloth.y), 2.0), 0.0);
	float d = length(fract(cell) - 0.5);
	float aa = max(fwidth(d), 0.001);
	vec3 col = mix(spot, red, smoothstep(0.24 - aa, 0.24 + aa, d));
	if (!worn) {
		vec2 e = min(UV, 1.0 - UV);
		float hem = min(e.x, e.y);
		col = mix(ink, col, smoothstep(0.02, 0.035, hem));
	}
	ALBEDO = col * lit;
}
