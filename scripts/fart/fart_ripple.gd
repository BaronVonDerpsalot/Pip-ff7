class_name FartRipple
extends CanvasLayer
## A fart bends the light: hot air wavers over the cloud for as long as it hangs there, and a round wave rolls out from it. A big one sends a
## shockwave. FluidFartCloud makes one and sets it off. It works on the finished 3D picture (the sea, the haze and the cloud are see-through,
## and a see-through surface can't bend those), under all the writing. Between farts it is hidden and costs nothing. None on Low.
## How-to: docs/recipes/fart-effects.md.

static var enabled := true    ## the debug menu's switch

const LAYER := -2             ## under the tilt-shift (-1), which blurs the bent picture
const LIFE := 3.4
const HAZE := 0.2             ## metres it bends the light at most
const HAZE_WIDE := 2.1        ## metres, for the everyday one, and it grows
const SPEED := 9.0            ## metres a second the wave starts out at
const SHOCK_FROM := 1.4       ## this much bigger than the everyday one sends a shockwave
const WARM_FRAMES := 8

var _mat := ShaderMaterial.new()
var _rect := ColorRect.new()
var _at := Vector3.ZERO
var _pip := Vector3.INF
var _size := 1.0
var _age := INF
var _warm := WARM_FRAMES


func _ready() -> void:
	layer = LAYER
	_mat.shader = preload("res://scripts/fart/fart_ripple.gdshader")
	_mat.set_shader_parameter("waves", PackedVector4Array([Vector4.ZERO, Vector4.ZERO]))
	_mat.set_shader_parameter("lens", Vector2.ONE)
	_mat.set_shader_parameter("from_eye", Vector3.FORWARD)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.size = Vector2(4, 4)   # drawn this small as the place loads, so the shader is ready for the first one
	add_child(_rect)
	# The tilt-shift and the paper read the screen too: without a fresh copy they would paint over this.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)


## One goes off at `at`, `size` times the everyday one. `pip`: his feet, so that he isn't bent while he stands in front of it.
func set_off(at: Vector3, size := 1.0, pip := Vector3.INF) -> void:
	if not enabled or Quality.current() == Quality.Tier.LOW:
		return
	_warm = 0
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_at = at
	_pip = pip
	_size = size
	_age = 0.0
	visible = true
	_show()


func playing() -> bool:
	return _age != INF


func stop() -> void:
	_age = INF
	visible = false


func _process(delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			visible = false
		return
	if _age == INF:
		return
	_age += delta
	if _age >= LIFE:
		stop()
		return
	_show()


## How far out the wave goes before it is spent, in metres.
static func reach(size: float) -> float:
	return 5.0 * pow(size, 1.5)


func _show() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(_at):
		_rect.visible = false
		return
	_rect.visible = true
	var view := get_viewport().get_visible_rect().size
	var tall := tan(deg_to_rad(cam.fov) * 0.5)
	_mat.set_shader_parameter("lens", Vector2(tall * view.x / view.y, tall))
	_mat.set_shader_parameter("eye", cam.global_basis.orthonormalized())
	_mat.set_shader_parameter("from_eye", _at - cam.global_position)
	_mat.set_shader_parameter("clock", _age)
	_mat.set_shader_parameter("haze", HAZE * smoothstep(0.0, 0.25, _age) * (1.0 - smoothstep(LIFE * 0.45, LIFE, _age)))
	_mat.set_shader_parameter("haze_wide", HAZE_WIDE * _size * lerpf(0.7, 1.6, ease(_age / LIFE, 0.4)))
	var shock := _size >= SHOCK_FROM
	_mat.set_shader_parameter("split", 0.35 if shock else 0.0)
	var waves := PackedVector4Array([_wave(_age, 1.0), _wave(_age - 0.16, 0.5) if shock else Vector4.ZERO])
	_mat.set_shader_parameter("waves", waves)
	_mat.set_shader_parameter("him", _in_front(cam, view))


## One wave, `since` seconds after it left: how far out, how wide, how hard, how bright. It slows as it goes and dies at its reach.
func _wave(since: float, hard: float) -> Vector4:
	var far := reach(_size)
	var k := clampf(1.0 - exp(-since * SPEED / far), 0.0, 1.0)
	if since <= 0.0 or k > 0.97:
		return Vector4.ZERO
	var left := (1.0 - k / 0.97) * smoothstep(0.0, 0.06, since)
	var big := clampf((_size - 1.0) / 1.2, 0.0, 1.0)
	return Vector4(far * k, lerpf(0.34, 0.55, big) * (0.6 + k), lerpf(0.34, 0.6, big) * hard * left, lerpf(0.18, 0.28, big) * hard * left)


## Where he is on the view, if he is nearer the camera than the hot air.
func _in_front(cam: Camera3D, view: Vector2) -> Vector4:
	if _pip == Vector3.INF:
		return Vector4.ZERO
	var mid := _pip + Vector3.UP * 0.65
	var ahead := -cam.global_basis.z
	if cam.is_position_behind(mid) or ahead.dot(mid - cam.global_position) > ahead.dot(_at - cam.global_position):
		return Vector4.ZERO
	var at := cam.unproject_position(mid)
	var tall := at.distance_to(cam.unproject_position(mid + cam.global_basis.y * 0.85))
	return Vector4(at.x / view.x, at.y / view.y, tall * 0.7 / view.x, tall / view.y)
