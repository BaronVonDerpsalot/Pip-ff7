shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, cull_disabled, depth_draw_never;
// Two rings opening on still water, then nothing for a while (TitleWorld).

uniform float wait = 0.0;
uniform float every = 9.0;

void fragment() {
	float t = mod(TIME + wait, every) / 3.6;
	float r = length(UV - 0.5) * 2.0;
	float a = smoothstep(0.045, 0.0, abs(r - t)) + 0.6 * smoothstep(0.035, 0.0, abs(r - t + 0.22)) * step(0.22, t);
	ALBEDO = vec3(1.0, 0.92, 0.8);
	ALPHA = a * 0.38 * (1.0 - smoothstep(0.35, 1.0, t)) * step(r, 1.0);
}
