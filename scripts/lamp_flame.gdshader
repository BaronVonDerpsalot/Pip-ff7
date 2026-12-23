shader_type spatial;
// One cartoon flame on an upright quad that turns to the camera (scripts/lamp_flare.gd): ink line, green, and a pale middle, licking.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 outer : source_color = vec3(0.43, 0.86, 0.3);
uniform vec3 inner : source_color = vec3(1.0, 0.95, 0.65);
uniform vec3 ink : source_color = vec3(0.12, 0.2, 0.08);
instance uniform float seed = 0.0;

void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec2 way = normalize(to.xz + vec2(0.0001));
	vec3 across = vec3(way.y, 0.0, -way.x);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 at = MODEL_MATRIX[3].xyz + across * VERTEX.x * size.x + vec3(0.0, VERTEX.y * size.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

// How far inside a flame of half width `w` this is: under 0 is outside.
float flame(vec2 p, float w, float tall, float t) {
	float up = p.y / tall;
	if (up < 0.0 || up > 1.0) {
		return -1.0;
	}
	float sway = (sin(up * 5.0 - t * 13.0 + seed) * 0.09 + sin(up * 11.0 - t * 21.0 + seed * 2.0) * 0.045) * up;
	float body = w * sqrt(min(up * 5.0, 1.0)) * pow(1.0 - up, 0.75) * 1.25;
	body *= 1.0 + 0.16 * sin(up * 16.0 - t * 18.0 + seed);
	return body - abs(p.x - sway);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float d = flame(p, 0.33, 0.98, TIME);
	if (d < 0.0) {
		discard;
	}
	float core = flame(p - vec2(0.0, 0.06), 0.18, 0.55, TIME + 0.13);
	ALBEDO = d < 0.028 ? ink : (core > 0.0 ? inner : outer);
}
