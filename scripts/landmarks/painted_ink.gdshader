shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
// The town's ink line (m3d_hull.gdshader) for the landmarks: it thins out with them where they come between the camera and Pip.

uniform vec4 line : source_color = vec4(0.16, 0.10, 0.09, 1.0);
uniform float width = 0.03;
// Thicker with distance, so the line holds about the same width on screen.
uniform float width_per_metre = 0.0011;
// The debug menu's live levers (ViewPrefs): a multiplier on both widths, and how dark the line is (1 = the ink, 0 = a soft warm grey).
uniform float width_scale = 1.0;
uniform float strength = 1.0;

uniform float clear_to = 12.0;
varying float off;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float dist = length((VIEW_MATRIX * vec4(wp, 1.0)).xyz);
	off = dist;
	wp += wn * (width + dist * width_per_metre) * width_scale;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}

void fragment() {
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (smoothstep(clear_to - 1.8, clear_to, off) <= grain) {
		discard;
	}
	ALBEDO = mix(vec3(0.62, 0.58, 0.5), line.rgb, strength);
}
