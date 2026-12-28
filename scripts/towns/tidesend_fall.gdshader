shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The brook on a cliff and the fall it makes (THE-377, town_rock.gd). UV.x is across it and UV.y metres along: long pale streaks that run with it,
// ragged at the sides, whiter and more broken the further it has come down.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform float falling = 0.0;
uniform vec3 deep : source_color = vec3(0.42, 0.58, 0.55);
uniform vec3 pale : source_color = vec3(0.86, 0.92, 0.86);
uniform vec3 foam : source_color = vec3(0.98, 0.98, 0.93);

void fragment() {
	float speed = mix(0.9, 7.0, falling);
	float slow = texture(paint, vec2(UV.x * 0.45, UV.y * 0.035 - TIME * speed * 0.035)).g;
	float quick = texture(paint, vec2(UV.x * 0.9 + 0.37, UV.y * 0.06 - TIME * speed * 0.075)).r;
	float streak = slow * 0.55 + quick * 0.45;
	float far = falling * smoothstep(1.0, 13.0, UV.y);
	vec3 c = mix(deep, pale, smoothstep(0.36, 0.52, streak + far * 0.12));
	c = mix(c, foam, smoothstep(0.52, 0.60, streak + far * 0.10));
	float side = min(UV.x, 1.0 - UV.x) * 2.0;
	float edge = smoothstep(0.0, 0.16, side - (streak - 0.35) * (0.25 + 0.5 * far));
	ALBEDO = c;
	ALPHA = edge * mix(0.82, 0.93, falling) * (1.0 - 0.35 * far * (1.0 - smoothstep(0.38, 0.5, streak)));
}
