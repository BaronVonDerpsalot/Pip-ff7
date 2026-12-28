shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The brook on a cliff (THE-377, town_rock.gd). UV.x is across it and UV.y metres along: long pale streaks that run with it, ragged at the sides.
// The fall it makes is town_fall.gd's.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.42, 0.58, 0.55);
uniform vec3 pale : source_color = vec3(0.86, 0.92, 0.86);
uniform vec3 foam : source_color = vec3(0.98, 0.98, 0.93);

void fragment() {
	float slow = texture(paint, vec2(UV.x * 0.45, UV.y * 0.035 - TIME * 0.0315)).g;
	float quick = texture(paint, vec2(UV.x * 0.9 + 0.37, UV.y * 0.06 - TIME * 0.0675)).r;
	float streak = slow * 0.55 + quick * 0.45;
	vec3 c = mix(deep, pale, smoothstep(0.36, 0.52, streak));
	float side = min(UV.x, 1.0 - UV.x) * 2.0;
	ALBEDO = mix(c, foam, smoothstep(0.52, 0.60, streak));
	ALPHA = smoothstep(0.0, 0.16, side - (streak - 0.35) * 0.25) * 0.82;
}
