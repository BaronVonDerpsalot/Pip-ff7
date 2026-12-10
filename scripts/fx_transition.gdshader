shader_type canvas_item;
// Screen transitions (scripts/screen_changer.gd), drawn on its veil over the whole view. progress runs 0 (clear)
// to 1 (fully covered) on the way out and back to 0 on the way in.
//   mode 1  watercolour bleed: paper-coloured wash soaks in from blots, with darker pigment pooled at its edges
//   mode 2  murk swirl (into battle): the screen twists round the middle and drowns in murk ink
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform int mode = 1;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 paper : source_color = vec3(0.96, 0.93, 0.86);
uniform vec3 pigment : source_color = vec3(0.55, 0.47, 0.4);
uniform vec3 murk_colour : source_color = vec3(0.1, 0.05, 0.14);
uniform vec2 view = vec2(1920.0, 1080.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = uv * view;
	if (mode == 1) {
		// Where the wash has reached: a few big blots plus fine fibre noise, so the edge runs like wet paper.
		float blots = fbm(p * 0.0025);
		float fibre = fbm(p * 0.03) * 0.25;
		float field = blots * 0.8 + fibre;               // about 0.15 .. 0.95
		// The field is roughly normal (mean 0.525, sd 0.08), so place the front where `progress` of the screen
		// is below it: the wash then covers the screen evenly over time (logistic stand-in for the probit).
		float pc = clamp(progress, 0.001, 0.999);
		float front = 0.525 + 0.08 * log(pc / (1.0 - pc)) / 1.7;
		float wet = 1.0 - smoothstep(front - 0.015, front + 0.015, field);
		// Pigment pools along the drying edge.
		float edge = exp(-pow((field - front) / 0.025, 2.0)) * step(0.002, progress) * step(progress, 0.998);
		float granule = noise(p * 0.35) * 0.15;
		vec3 wash = paper * (1.0 - granule * 0.5);
		vec3 c = mix(wash, pigment, clamp(edge * 0.8, 0.0, 1.0));
		COLOR = vec4(c, clamp(wet + edge * 0.8, 0.0, 1.0));
	} else if (mode == 2) {
		// Twist round the middle, more at the centre, and drown in murk from the rim inward.
		vec2 centre = vec2(0.5);
		vec2 d = (uv - centre) * vec2(view.x / view.y, 1.0);
		float r = length(d);
		float twist = progress * progress * 9.0 * (1.0 - smoothstep(0.0, 1.1, r));
		float s = sin(twist);
		float co = cos(twist);
		vec2 rd = vec2(co * d.x - s * d.y, s * d.x + co * d.y);
		vec2 suv = rd / vec2(view.x / view.y, 1.0) + centre;
		vec3 c = texture(screen_tex, suv).rgb;
		float outside = step(0.0, -suv.x) + step(1.0, suv.x) + step(0.0, -suv.y) + step(1.0, suv.y);
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(c, mix(vec3(l), c, 0.3) * vec3(0.75, 0.6, 0.9), progress);
		// Ink spiral arms.
		float ang = atan(d.y, d.x);
		float arms = sin(ang * 3.0 + r * 14.0 - progress * 12.0) * 0.5 + 0.5;
		float ink = smoothstep(1.0 - progress * 1.3, 1.25 - progress * 1.3, r + arms * 0.25 * progress + (fbm(p * 0.01) - 0.5) * 0.2);
		ink = max(ink, smoothstep(0.7, 1.0, progress));
		ink = max(ink, min(outside, 1.0));  // twisted in from off the screen
		c = mix(c, murk_colour, ink);
		COLOR = vec4(c, 1.0);
	} else {
		COLOR = vec4(0.0);
	}
}
