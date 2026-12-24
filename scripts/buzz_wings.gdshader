shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// One see-through copy of a pair of wings, part way through a beat (BuzzWings). Several copies a little behind one another
// in the beat run together into the blur of a hummingbird's wings.

uniform sampler2D base_tex : source_color, filter_linear_mipmap;
uniform vec3 root = vec3(0.05, 0.0, -0.1);  // where the right wing joins the back, in model units (x is mirrored)
uniform float lift = 0.0;                   // how far the wings are held up from the way they were modelled, radians
uniform float sweep = 0.5;                  // half the arc of a beat, radians
uniform float back = 0.0;                   // how far the wings point behind the body instead of out to the sides, radians
uniform float fore_sweep = 0.45;            // the forward and back part of a beat, as a share of `sweep`
uniform float rate = 9.0;                   // beats a second
uniform float phase = 0.0;
uniform float strength = 0.3;
uniform float power = 1.0;                  // 0 the wings hang still, 1 a full beat
uniform vec3 tint : source_color = vec3(1.0);

void vertex() {
	float side = VERTEX.x < 0.0 ? -1.0 : 1.0;
	vec3 hinge = vec3(root.x * side, root.y, root.z);
	vec3 p = VERTEX - hinge;
	float beat = TIME * rate * TAU + phase;
	float up = (lift + sin(beat) * sweep * power) * side;
	p.xy = mat2(vec2(cos(up), sin(up)), vec2(-sin(up), cos(up))) * p.xy;
	float fore = cos(beat) * sweep * fore_sweep * power * side;  // a shallow figure of eight, not a hinge
	p.xz = mat2(vec2(cos(fore), sin(fore)), vec2(-sin(fore), cos(fore))) * p.xz;
	float away = back * side;
	p.xz = mat2(vec2(cos(away), sin(away)), vec2(-sin(away), cos(away))) * p.xz;
	VERTEX = hinge + p;
}

void fragment() {
	ALBEDO = texture(base_tex, UV).rgb * tint;
	ALPHA = strength;
}
