class_name TownLatePip
extends Node
## Pip's reflection, a second late, for the one puddle that has it (TownPuddles). A copy of him stands in an empty world of its own and does what he
## did a second ago; a small camera looks up at it from under the water. The town isn't in there, so all it costs is one more Pip, and only while
## he is near that puddle and it is in the picture.

const LATE := 1.0
const NEAR := 7.0          ## metres from the puddle at which it starts
const REMEMBER := 12.0     ## and from which what he does is kept, so that there is a second to show by then
const SHARP := 0.5         ## its picture against the window's

var on := false
var _town: Node3D
var _port := SubViewport.new()
var _cam := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var _copy: Node3D
var _theirs: Skeleton3D
var _mine: Skeleton3D
var _body: Node3D
var _past: Array[Dictionary] = []   ## {t, at: Transform3D, bones: Array[Transform3D]}
var _clock := 0.0


func _init(town: Node3D) -> void:
	_town = town
	_port.own_world_3d = true
	_port.world_3d = World3D.new()
	_port.transparent_bg = true
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_port.positional_shadow_atlas_size = 0
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0, 0, 0, 0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_cam.environment = _env
	_sun.shadow_enabled = false
	add_child(_port)
	_port.add_child(_cam)
	_port.add_child(_sun)


func tick(delta: float, puddle: Vector3, paint: ShaderMaterial) -> void:
	_clock += delta
	var pip := _town.get("pip") as TownWalker
	var far := pip.global_position.distance_to(puddle)
	if far > REMEMBER or not TownEffects.on["puddles"] or Quality.current() == Quality.Tier.LOW or not pip.is_visible_in_tree():
		if _copy != null:
			_forget(paint)
		return
	if _copy == null:
		_stand_copy(pip)
	_keep()
	var cam := get_viewport().get_camera_3d()
	on = far < NEAR and cam != null and cam.is_position_in_frustum(puddle)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	paint.set_shader_parameter("lates", 1.0 if on else 0.0)
	if not on:
		return
	paint.set_shader_parameter("pip_at", pip.global_position)
	paint.set_shader_parameter("late", _port.get_texture())
	_pose(_then())
	_look_up(cam, puddle.y)


## He may have bought a hat since the last time, so the copy is made afresh whenever he comes by.
func _stand_copy(pip: TownWalker) -> void:
	_body = pip.look.get_child(0) as Node3D
	_theirs = _body.find_children("*", "Skeleton3D", true, false)[0]
	_copy = _body.duplicate(0) as Node3D
	for a: Node in _copy.find_children("*", "AnimationPlayer", true, false):
		a.free()
	PipXray.on(_copy, false)
	_port.add_child(_copy)
	_mine = _copy.find_children("*", "Skeleton3D", true, false)[0]


func _forget(paint: ShaderMaterial) -> void:
	_copy.queue_free()
	_copy = null
	_past.clear()
	on = false
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	paint.set_shader_parameter("lates", 0.0)


func _keep() -> void:
	var bones: Array[Transform3D] = []
	for i in _theirs.get_bone_count():
		bones.append(_theirs.get_bone_pose(i))
	_past.append({"t": _clock, "at": _body.global_transform, "bones": bones})
	while _past.size() > 1 and float(_past[1]["t"]) <= _clock - LATE:
		_past.pop_front()


func _then() -> Dictionary:
	return _past[0]


func _pose(was: Dictionary) -> void:
	_copy.global_transform = was["at"]
	var bones: Array[Transform3D] = was["bones"]
	for i in bones.size():
		_mine.set_bone_pose(i, bones[i])


## The town's camera, upside down under the water. Its picture comes out the other way up, which the shader turns back.
func _look_up(cam: Camera3D, level: float) -> void:
	var size := Vector2i(get_viewport().get_visible_rect().size * SHARP)
	if _port.size != size:
		_port.size = size
	var b := cam.global_basis.orthonormalized()
	var flip := Vector3(1, -1, 1)
	_cam.global_transform = Transform3D(Basis(b.x * flip, -b.y * flip, b.z * flip), Vector3(cam.global_position.x, 2.0 * level - cam.global_position.y, cam.global_position.z))
	_cam.fov = cam.fov
	_cam.near = cam.near
	var sun := _town.get_child(0) as DirectionalLight3D
	_sun.global_basis = sun.global_basis
	_sun.light_color = sun.light_color
	_sun.light_energy = sun.light_energy
	var env := (_town.get_child(1) as WorldEnvironment).environment
	if env != null:
		_env.ambient_light_color = env.ambient_light_color
		_env.ambient_light_energy = env.ambient_light_energy
