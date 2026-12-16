shader_type canvas_item;

// Plays one frame cell of a sprite sheet made by tools/flow/motion_overlay.py, blending into the next frame so a
// low frame rate (8 to 12 fps) still looks smooth. Used by scripts/motion_overlay.gd, which sets everything here.
// The sprite's region is cell 0; the other cells are found by moving UV by whole cells.
// Frames are blended premultiplied, because each frame carries its own alpha.

uniform vec2 cell_uv = vec2(1.0);       // one cell's size in texture UV
uniform int cols = 1;
uniform int frames = 1;
uniform float fps = 12.0;
uniform float clock = 0.0;              // seconds, advanced by the script so it can pause
uniform bool blend_frames = true;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

vec4 cell(sampler2D tex, vec2 uv, int i) {
	vec2 off = vec2(float(i % cols), float(i / cols)) * cell_uv;
	vec4 c = texture(tex, uv + off);
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	float f = clock * fps;
	int i0 = int(floor(f)) % frames;
	int i1 = (i0 + 1) % frames;
	float t = blend_frames ? fract(f) : 0.0;
	vec4 p = mix(cell(TEXTURE, UV, i0), cell(TEXTURE, UV, i1), t);
	COLOR = vec4(p.a > 0.0001 ? p.rgb / p.a : vec3(0.0), p.a * strength);
}
