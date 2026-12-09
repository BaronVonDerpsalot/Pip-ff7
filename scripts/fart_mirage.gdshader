shader_type canvas_item;

// A patch of heat haze (scripts/fart_mirage.gd): bends whatever is drawn behind it with a rising, wavering
// noise, strongest in the middle and gone at its soft edge, with the faintest green tint. Drawn on a square
// sprite; UV 0..1 across it.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength = 7.0;   // pixels the painting is pushed at most
uniform float fade = 1.0;       // 0..1, set by the script over the patch's life
uniform float seed = 0.0;
uniform float scale_px = 200.0; // the patch's size on screen, so the wobble keeps its grain as it grows
uniform vec4 tint : source_color = vec4(0.93, 1.0, 0.82, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	// A soft blob, a little taller than wide, its edge broken up so it isn't a clean circle.
	float edge = 0.75 + 0.25 * noise(vec2(atan(c.y, c.x) * 1.5, seed) + TIME * 0.4);
	float r = length(c * vec2(1.0, 0.85)) / edge;
	float mask = (1.0 - smoothstep(0.35, 1.0, r)) * fade;
	if (mask <= 0.001) {
		discard;
	}
	// Grain of about 40 screen pixels, rising.
	vec2 p = UV * scale_px / 40.0 + vec2(seed * 3.1, TIME * 1.6);
	vec2 q = UV * scale_px / 18.0 + vec2(seed * 1.7, TIME * 3.1);
	vec2 off = vec2(noise(p) - 0.5, noise(p + 9.2) - 0.5) * 1.6 + vec2(noise(q) - 0.5, 0.0) * 0.8;
	off *= strength * mask;
	vec3 col = texture(screen_tex, SCREEN_UV + off * SCREEN_PIXEL_SIZE).rgb;
	col = mix(col, col * tint.rgb * 1.04, mask * 0.6);
	COLOR = vec4(col, clamp(mask * 4.0, 0.0, 1.0));
}
