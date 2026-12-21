shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
// 3D Market Square probe: the ink line round every prop, an inverted hull like Pip's (pip_hull.gdshader) but pushed
// out in world metres, so a big house and a small barrel get the same line, and on a mesh whose normals have been
// smoothed (the script builds that twin) so the corners of boxes don't open gaps.

uniform vec4 ink : source_color = vec4(0.16, 0.10, 0.09, 1.0);
uniform float width = 0.045;
// Thicker with distance, so the line holds about the same width on screen.
uniform float width_per_metre = 0.0011;
// The debug menu's live levers (ViewPrefs): a multiplier on both widths, and how dark the line is (1 = the ink, 0 = a soft warm grey).
uniform float width_scale = 1.0;
uniform float strength = 1.0;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float dist = length((VIEW_MATRIX * vec4(wp, 1.0)).xyz);
	wp += wn * (width + dist * width_per_metre) * width_scale;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}

void fragment() {
	ALBEDO = mix(vec3(0.62, 0.58, 0.5), ink.rgb, strength);
}
