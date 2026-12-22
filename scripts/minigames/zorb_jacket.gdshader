shader_type spatial;
// The ski jacket: shell-suit blocks of teal, purple and hot pink, drawn from where each point sits on Pip at rest
// (UV2 = his rest x and y), with a zip nobody has ever got to the top.
render_mode unshaded, cull_disabled;

varying vec2 rest;
varying vec3 n;

void vertex() {
	rest = UV2;
	n = NORMAL;
}

void fragment() {
	// Cut to size: a straight hem and a round collar, whatever the triangles do.
	if (rest.y < 1.42 || rest.y > 2.98 + abs(rest.x) * 0.4) {
		discard;
	}
	vec3 teal = vec3(0.03, 0.55, 0.55);
	vec3 purple = vec3(0.36, 0.09, 0.55);
	vec3 pink = vec3(1.0, 0.17, 0.48);
	vec3 lime = vec3(0.68, 0.95, 0.12);
	float ax = abs(rest.x);
	vec3 col = teal;
	// The great V across the chest, and its lime piping.
	float v = rest.y - (1.95 + ax * 0.75);
	if (v > 0.0) col = purple;
	if (abs(v) < 0.07) col = lime;
	if (v > 0.45 && v < 0.75) col = pink;
	// Sleeves: more blocks, then a purple cuff.
	if (ax > 0.95) col = ax > 1.2 ? (ax > 1.38 ? purple : teal) : pink;
	if (abs(ax - 0.95) < 0.04 || abs(ax - 1.2) < 0.03) col = lime;
	if (rest.y < 1.6 && ax < 1.0) col = purple; // waistband
	if (ax < 0.04) col = vec3(0.93, 0.93, 0.85); // zip
	vec3 normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float light = dot(normal, normalize(vec3(-0.4, 0.6, 0.7)));
	col *= light > 0.3 ? 1.0 : (light > -0.1 ? 0.8 : 0.62);
	// Quilting.
	col *= 1.0 - 0.18 * step(0.93, fract(rest.y * 2.6));
	ALBEDO = col;
}
