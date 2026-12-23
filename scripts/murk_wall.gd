class_name MurkWall
extends Node3D
## The murk pouring over a village's wall and creeping in along the ground (THE-243, the finale at the Organ). One ring-shaped
## mesh whose shape is all in murk_wall.gdshader: this node only moves the numbers. For looks only: Pip can walk in it.

const RINGS := 40
const ROUND := 144
const FAR_LIP := 27.0    ## metres from the middle where the front waits before it comes in
const WATCHES_AT := 21.0 ## with the front nearer than this, its eyes open
const REACH := 36.0      ## metres from the middle as far as the murk stands

var rise := 0.0
var lip := FAR_LIP
var shove := 0.0
var eyes := 0.0
## The village's lamps (Array of OmniLight3D, the district's own list). The ones the murk has gone over are out until it goes back.
var lamps: Array = []
var _drowned := {}   # OmniLight3D's instance id -> true
var _mat: ShaderMaterial
var _t := 0.0
var _tw: Tween


func _init() -> void:
	name = "MurkWall"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in RINGS + 1:
		for i in ROUND + 1:
			st.set_uv(Vector2(float(i) / ROUND, float(j) / RINGS))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(sin(TAU * i / ROUND), 0.0, cos(TAU * i / ROUND)) * 30.0)
	for j in RINGS:
		for i in ROUND:
			var a := j * (ROUND + 1) + i
			for k: int in [a, a + 1, a + ROUND + 1, a + 1, a + ROUND + 2, a + ROUND + 1]:
				st.add_index(k)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/murk_wall.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 32, 80))   # the shader moves the points, so the mesh's own box is wrong
	add_child(mi)
	_send()


## Moves the murk to a height (0 to 1) and how close the front has come (metres from the middle) over `secs`.
func go(to_rise: float, to_lip: float, secs: float) -> Tween:
	if _tw != null:
		_tw.kill()
	if secs <= 0.0:
		rise = to_rise
		lip = to_lip
		_send()
		return null
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "rise", to_rise, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(self, "lip", to_lip, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _tw


## A stamp on the beat: the front jumps back this many metres and slumps in again.
func jolt(metres: float) -> void:
	shove = metres


func _process(delta: float) -> void:
	_t += delta
	shove = lerpf(shove, 0.0, minf(1.0, delta * 2.6))
	visible = rise > 0.01
	eyes = move_toward(eyes, 1.0 if rise > 0.6 and lip < WATCHES_AT else 0.0, delta / 2.6)
	_drown(rise > 0.25)
	_send()


func _exit_tree() -> void:
	_drown(false)


## Puts out the lamps the front has gone over, and gives back the ones it has left. Every step, since the light sets them too.
func _drown(up: bool) -> void:
	for l: Variant in lamps:
		if not is_instance_valid(l) or not (l as Node).is_inside_tree():
			continue
		var om: OmniLight3D = l
		var off := om.global_position - global_position
		var away := Vector2(off.x, off.z).length()
		if up and away < REACH and away > lip + 1.0:
			om.visible = false
			_drowned[om.get_instance_id()] = true
		elif _drowned.erase(om.get_instance_id()):
			om.visible = om.light_energy > 0.01


func _send() -> void:
	_mat.set_shader_parameter("rise", rise)
	_mat.set_shader_parameter("lip", lip)
	_mat.set_shader_parameter("shove", shove)
	_mat.set_shader_parameter("eyes", eyes)
	_mat.set_shader_parameter("t", _t)
