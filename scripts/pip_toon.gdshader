shader_type spatial;
// Live 3D Pip's fill (trial): the sprite look's toon shading, rebuilt from pip_sketchtest.blend's
// sketch_body material. One sun, three hard tone bands, multiplied over his base colour (which has the
// lighter belly oval baked in). The watercolour blotch and paper grain are added later, in screen space
// (pip_ink.gdshader).
render_mode unshaded, cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 base_colour : source_color = vec4(1.0);
uniform bool use_texture = true;
// Direction the sun's light travels, in world space (Blender's ToonSun, converted to Godot's axes).
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);
// Band edges on N·L and the bands' tints (Blender's constant colour ramp; edges set lower than its 0.22 and 0.55 by eye, since Blender's world light lifts its shading).
uniform float edge_mid = 0.0;
uniform float edge_lit = 0.3;
uniform vec3 tone_dark : source_color = vec3(0.58, 0.50, 0.55);
uniform vec3 tone_mid : source_color = vec3(0.80, 0.76, 0.78);
// Flat parts (the eyes) skip the bands.
uniform bool flat_tone = false;
// Anything below this height (world units, the ground is 0) isn't drawn: Pip sinking into the marsh
// (pip_live3d.gd's escalating idles). Far below the ground unless he's sinking.
uniform float ground_cut = -1000.0;

// Just above the cut he's wet with marsh water: darker and muddier.
uniform float wet_band = 0.09;
uniform vec3 wet_tint : source_color = vec3(0.45, 0.40, 0.30);

varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (world_y < ground_cut) {
		discard;
	}
	vec3 col = base_colour.rgb;
	if (use_texture) {
		col *= texture(base_tex, UV).rgb;
	}
	if (!flat_tone) {
		vec3 l = normalize((VIEW_MATRIX * vec4(-light_dir, 0.0)).xyz);
		float ndl = dot(normalize(NORMAL), l);
		vec3 tone = ndl > edge_lit ? vec3(1.0) : (ndl > edge_mid ? tone_mid : tone_dark);
		col *= tone;
	}
	if (world_y < ground_cut + wet_band) {
		col *= wet_tint;
	}
	ALBEDO = col;
}
