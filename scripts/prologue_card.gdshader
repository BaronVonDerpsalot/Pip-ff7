shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Painted foliage standing up in the Prologue's land (THE-241): a card that turns to face the camera and leans a little
// towards it, sways from the root and catches the sun on its crown. Instance colour tints it, and its alpha sets the
// card's own moment in the wind.

#include "res://scripts/grass_stir.gdshaderinc"

uniform sampler2D card : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 0.05;
uniform float bright = 1.0;
uniform vec3 crown : source_color = vec3(1.0, 0.95, 0.72);

uniform vec3 pip = vec3(0.0, -1000.0, 0.0);  // where he is: what stands between him and the camera thins out

varying vec4 tone;
varying float front;
varying float close;  // right up against the camera, where one tree would fill the screen

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.35));
	float gust = sin(TIME * 1.3 + root.x * 0.35 + root.z * 0.22 + COLOR.a * 6.0) + 0.5 * sin(TIME * 2.9 + root.x * 0.9);
	float lean = VERTEX.y * VERTEX.y * gust * sway;
	vec3 at = root + right * (VERTEX.x + lean) * wide + up * VERTEX.y * tall;
	at += stir_move(stir_lean(root.xz) * 0.78, at - root);   // a card laid quite flat is only a line
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	tone = COLOR;
	front = smoothstep(0.5, 2.0, distance(CAMERA_POSITION_WORLD, pip) - distance(CAMERA_POSITION_WORLD, at));
	close = smoothstep(5.5, 3.0, distance(CAMERA_POSITION_WORLD.xz, root.xz));
}

void fragment() {
	vec4 t = texture(card, UV);
	vec4 him = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pip, 1.0);
	vec2 off = (SCREEN_UV - (him.xy / him.w * 0.5 + 0.5)) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float hole = max(front * smoothstep(0.24, 0.10, length(off)) * step(0.0, him.w), close * 1.1);
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (t.a < 0.5 || grain < hole * 0.92) {
		discard;
	}
	// The cut-outs carry a pale fringe from their white paper: paint it with the colour of the leaves round it.
	vec4 around = textureLod(card, UV, 4.0);
	float pale = smoothstep(0.42, 0.62, min(t.r, min(t.g, t.b)));
	vec3 c = mix(t.rgb, around.rgb * 0.9, pale) * tone.rgb * bright;
	ALBEDO = mix(c, c * crown * 1.25, smoothstep(0.55, 0.0, UV.y) * 0.7);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.29;
}
