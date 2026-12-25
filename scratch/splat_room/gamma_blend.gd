class_name GammaBlend
extends CompositorEffect
## Splats are made to be blended in screen colours (sRGB). Compatibility blends that way anyway; Forward+ blends in linear light,
## which leaves dark things grey and hazy. So one of these turns the picture into screen colours just before the see-through
## things are drawn, and another turns it back just after.

const CODE := "#version 450
layout(local_size_x = 8, local_size_y = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D picture;
layout(push_constant, std430) uniform P { ivec2 size; int back; int pad; } p;
void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, p.size))) return;
	vec4 c = imageLoad(picture, at);
	vec3 v = max(c.rgb, vec3(0.0));
	v = p.back == 1 ? mix(pow((v + 0.055) / 1.055, vec3(2.4)), v / 12.92, lessThanEqual(v, vec3(0.04045)))
		: mix(1.055 * pow(v, vec3(1.0 / 2.4)) - 0.055, v * 12.92, lessThanEqual(v, vec3(0.0031308)));
	imageStore(picture, at, vec4(v, c.a));
}"

var back := false
var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID


static func pair() -> Compositor:
	var both: Array[CompositorEffect] = []
	for after: bool in [false, true]:
		var e := GammaBlend.new()
		e.back = after
		e.effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT if after else EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
		both.append(e)
	var c := Compositor.new()
	c.compositor_effects = both
	return c


func _render_callback(_type: int, data: RenderData) -> void:
	if not _pipeline.is_valid():
		_rd = RenderingServer.get_rendering_device()
		var source := RDShaderSource.new()
		source.source_compute = CODE
		_shader = _rd.shader_create_from_spirv(_rd.shader_compile_spirv_from_source(source))
		_pipeline = _rd.compute_pipeline_create(_shader)
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var size := buffers.get_internal_size()
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.binding = 0
	u.add_id(buffers.get_color_layer(0))
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, [u]), 0)
	_rd.compute_list_set_push_constant(list, PackedInt32Array([size.x, size.y, int(back), 0]).to_byte_array(), 16)
	_rd.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_rd.compute_list_end()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _shader.is_valid():
		_rd.free_rid(_shader)
