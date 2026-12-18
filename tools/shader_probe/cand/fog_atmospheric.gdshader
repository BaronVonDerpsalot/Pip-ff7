// SOURCE: https://godotshaders.com/shader/atmospheric-fog/ (copied for the THE-180 shortlist probe; see docs/research/godotshaders-shortlist.md)
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, blend_mix;
// PORT (Compatibility): GL depth is 0..1 and NDC z is depth*2-1, where Forward+ uses depth as NDC z directly.
float gl_ndc_z(float d) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return d * 2.0 - 1.0;
#else
	return d;
#endif
}

uniform sampler2D DEPTH_TEXTURE : hint_depth_texture;
uniform vec3 fog_color : source_color = vec3(0.7, 0.8, 0.9);
const float fog_density = 0.00005; 
const float altitude_scale = 2000.0;
varying float alt;

void vertex() {
    alt = (MAIN_CAM_INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
}

void fragment() {
    float raw = texture(DEPTH_TEXTURE, SCREEN_UV).r;
    #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    if (raw > 0.99999) {
#else
    if (raw < 0.00000001) {
#endif		// If raw depth is 0.0, it's the background/sky (Godot 4 reversed-Z)
        discard;
    }
    vec4 clip_pos = vec4(SCREEN_UV * 2.0 - 1.0, gl_ndc_z(raw), 1.0);
    vec4 view_pos = INV_PROJECTION_MATRIX * clip_pos;
    view_pos /= view_pos.w;
    float dist = -view_pos.z;
    float altitude_factor = 1.0 / (1.0 + max(alt, 0.0) / altitude_scale);
    float alpha = 1.0 - exp(-dist * fog_density * altitude_factor);
    ALPHA = clamp(alpha, 0.0, 1.0);
    ALBEDO = fog_color;
}