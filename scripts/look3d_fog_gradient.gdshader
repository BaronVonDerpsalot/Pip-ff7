// SOURCE: https://godotshaders.com/shader/distance-gradient-fog-4-3/ (used by scripts/look3d_atmosphere.gd; see docs/research/godotshaders-shortlist.md)
shader_type spatial;
// depth_draw_never: the quad sits at the far plane; writing that depth would make later (transparent) draws, such as
// labels and door beams, fail against it or show through walls.
render_mode unshaded, cull_disabled, depth_draw_never;
// PORT (Compatibility): GL depth is 0..1 and NDC z is depth*2-1, where Forward+ uses depth as NDC z directly.
float gl_ndc_z(float d) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return d * 2.0 - 1.0;
#else
	return d;
#endif
}

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_linear;
// repeat_disable: with the default repeat, a lookup at 0 (everything nearer than fog_near) blends in the far, opaque
// end of the gradient and hazed the whole picture grey-white at close range (Pip's camera pulled in).
uniform sampler2D gradient : filter_linear, repeat_disable;

uniform float fog_strength : hint_range(0.0, 1.0) = 1.0;
uniform float fog_amount : hint_range(0.0, 1.0) = 0.15;
uniform float fog_near = 1.0;
uniform float fog_far = 150.0;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    vec4 original = texture(SCREEN_TEXTURE, SCREEN_UV);
    float raw_depth = texture(DEPTH_TEXTURE, SCREEN_UV).x;

    vec4 clip = vec4(SCREEN_UV * 2.0 - 1.0, gl_ndc_z(raw_depth), 1.0);
    vec4 view = INV_PROJECTION_MATRIX * clip;
    view /= view.w;
    float linear_depth = -view.z;

   
    float fog_factor = clamp((linear_depth - fog_near) / (fog_far - fog_near), 0.0, 1.0);
    fog_factor *= fog_amount;

   
    vec4 fog_color = texture(gradient, vec2(fog_factor, 0.0));

    
    vec3 final_color = mix(original.rgb, fog_color.rgb, fog_color.a * fog_strength);
    ALBEDO = final_color;
}
