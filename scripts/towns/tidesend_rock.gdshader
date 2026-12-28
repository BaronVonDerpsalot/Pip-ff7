shader_type spatial;
render_mode cull_disabled, specular_disabled;
// A Tidesend cliff and the cave in it (THE-377, town_rock.gd): each facet's own colour, with level bands of darker stone and brush marks over it,
// moss where it faces up, and turf hanging over the lip (the corner's alpha is 0 there). The cave is lit by its jars, in the corners, not by lamps. `paint` is the ground's own picture.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec2 home = vec2(0.0);       // the town's own corner, as in tidesend_ground.gdshader
uniform vec3 moss : source_color = vec3(0.42, 0.47, 0.27);
uniform float band_mid = 0.08;
uniform float band_lit = 0.50;
uniform float lamp_gain = 1.0;

varying vec3 world;
varying float up;
varying float indoors;               // in the cave: 1, and up to 1 more by its jars
varying vec4 own;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(home.x, 0.0, home.y);
	up = NORMAL.y;
	indoors = UV.x;
	own = COLOR;
}

void fragment() {
	vec2 at = vec2((world.x + world.z) * 0.11, world.y * 0.16);
	float brush = texture(paint, at).g;
	float blot = texture(paint, world.xz * 0.04 + world.y * 0.03).r;
	vec3 c = pow(own.rgb, vec3(2.2));
	float band = abs(fract(world.y * 0.42 + blot * 0.9) - 0.5);
	c *= 1.0 - 0.22 * smoothstep(0.36, 0.44, band);
	c *= mix(0.86, 1.12, smoothstep(0.35, 0.65, brush));
	c = mix(c, moss, smoothstep(0.45, 0.62, up + (brush - 0.5) * 0.4) * 0.6 * own.a * (1.0 - min(indoors, 1.0)));
	c = mix(moss * mix(0.7, 1.1, brush), c, own.a);
	ALBEDO = c;
	float jar = max(indoors - 1.0, 0.0);
	jar = floor(jar * 5.0 + brush * 0.9) / 5.0;   // in steps, like the daylight
	EMISSION = c * (vec3(0.42, 0.42, 0.52) * min(indoors, 1.0) + vec3(6.0, 3.3, 1.3) * jar);
	ROUGHNESS = 1.0;
}

#include "res://scripts/toon_light.gdshaderinc"
