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
// Creature kit states (KitCreature), all off by default so Pip is unchanged. inflate pushes the surface out
// along its normals in model units (the Clog bloated, or drained when negative; the hull takes the same value).
uniform float inflate = 0.0;
// A glow (the firefly's tail-light, Mistle): 0 = none, 1 = full. It lifts the bands and lightens toward
// glow_colour, over the whole body when glow_radius is 0, or fading out round glow_centre (model units).
uniform float glow = 0.0;
uniform vec3 glow_colour : source_color = vec3(0.85, 1.0, 0.45);
uniform vec3 glow_centre = vec3(0.0);
uniform float glow_radius = 0.0;

// Anything below this height (world units, the ground is 0) isn't drawn: Pip sinking into the marsh
// (pip_live3d.gd's escalating idles). Far below the ground unless he's sinking.
uniform float ground_cut = -1000.0;

// Just above the cut he's wet with marsh water: darker and muddier.
uniform float wet_band = 0.09;
uniform vec3 wet_tint : source_color = vec3(0.45, 0.40, 0.30);

// The painting's light, for characters drawn straight into a shared 3D layer over the painting (the market crowd
// test), where there is no sprite for pip_light.gdshader to work on. Both 0 by default, so Pip is unchanged.
// light_map is Pip.make_light_map's blurred painting; the layer covers the painting, so SCREEN_UV is a UV on it.
uniform sampler2D light_map : filter_linear, repeat_disable, hint_default_white;
// How far toward the light (as pip_light's strength), and how much it changes from the feet up (its spread).
uniform float light_strength = 0.0;
uniform float light_spread = 0.35;
// Where this character's feet are, as a UV on the light map (set every frame by the crowd).
uniform vec2 feet_uv = vec2(0.5);
// The ground's colour reflected up onto the lower part of the body (pip_light's bounce), over body_height.
uniform float bounce = 0.0;
uniform float body_height = 1.0;

varying vec3 local_pos;
varying float world_y;

void vertex() {
	VERTEX += normalize(NORMAL) * inflate;
	local_pos = VERTEX;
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
	if (glow > 0.0) {
		float g = glow;
		if (glow_radius > 0.0) {
			g *= 1.0 - smoothstep(glow_radius * 0.35, glow_radius, distance(local_pos, glow_centre));
		}
		col = mix(col, glow_colour + col * 0.35, g);
	}
	if (world_y < ground_cut + wet_band) {
		col *= wet_tint;
	}
	if (light_strength > 0.0 || bounce > 0.0) {
		vec3 at_feet = texture(light_map, feet_uv).rgb;
		vec3 light = mix(at_feet, texture(light_map, SCREEN_UV).rgb, light_spread);
		col *= mix(vec3(1.0), light, light_strength);
		vec3 ground = at_feet / max(dot(at_feet, vec3(0.333)), 0.001);
		float low = 1.0 - smoothstep(0.1, 0.55, world_y / body_height);
		col *= mix(vec3(1.0), ground, bounce * low * 0.6);
	}
	ALBEDO = col;
}
