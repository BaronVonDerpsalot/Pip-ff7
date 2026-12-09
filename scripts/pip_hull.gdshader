shader_type spatial;
// Live 3D Pip's lines, first way (trial): an inverted hull. A copy of the body pushed out along its
// normals and drawn back-faces only, so a dark rim shows round the silhouette and where parts overlap.
// Its thickness wobbles with a noise whose seed steps every few frames, so the line boils like the
// Line Art pencil (Blender: Noise factor 0.18, step 2).
render_mode unshaded, cull_front;

uniform vec4 ink : source_color = vec4(0.16, 0.10, 0.09, 1.0);
// Line thickness in model units (about 0.02 units per frame pixel at Pip's framing).
uniform float thickness = 0.022;
// How much the thickness varies (0 = steady), and how big the wobbles are along the line.
uniform float wobble = 0.6;
uniform float wobble_scale = 3.0;
// Stepped time: set by pip_live3d.gd, so the boil changes every 2 animation frames.
uniform float seed = 0.0;
uniform float active = 1.0;
// The creature kit's swell (KitCreature bloat): the same push as the fill's inflate, so the line stays outside it.
uniform float inflate = 0.0;
// As in pip_toon.gdshader: the line isn't drawn below this height, so it sinks with him.
uniform float ground_cut = -1000.0;

varying float world_y;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	float n = noise(VERTEX * wobble_scale + vec3(seed * 7.13, seed * 3.71, seed * 5.27));
	float t = thickness * (1.0 + wobble * (n * 2.0 - 1.0)) * active;
	VERTEX += normalize(NORMAL) * (t + inflate);
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (active < 0.5 || world_y < ground_cut) {
		discard;
	}
	ALBEDO = ink.rgb;
}
