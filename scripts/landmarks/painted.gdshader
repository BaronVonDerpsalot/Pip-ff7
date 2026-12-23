shader_type spatial;
render_mode specular_disabled;
// What stands still in a landmark (scripts/landmarks/): one mesh with its colours painted on its corners.

uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;

uniform float clear_to = 12.0;     // metres from the camera: nearer than Pip it would hide him, so it thins out there

void fragment() {
	if (!IN_SHADOW_PASS) {
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (smoothstep(clear_to - 1.8, clear_to, length(VERTEX)) <= grain) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb;
}

#include "res://scripts/toon_light.gdshaderinc"
