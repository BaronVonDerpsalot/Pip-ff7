shader_type spatial;
render_mode specular_disabled;
// The masts, tubs, baskets and reed bundles of Washing Lane (scripts/washing_lane.gd), one mesh with its colours painted on its corners.

uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb;
}

#include "res://scripts/toon_light.gdshaderinc"
