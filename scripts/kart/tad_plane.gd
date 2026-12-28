class_name TadPlane
extends Node3D
## The Second Opinion, Tad Fairweather's red biplane (THE-362, docs/plans/pilot-mentor.md). She flies towards +z. The node's origin is the
## ground under her wheels while she is parked, and she rolls and pitches about her propeller's shaft.
## `revs` turns the propeller, `roll` and `pitch` lean her, and `tip_wings()` is the hello she gives Pip as she goes over.

const PAINTED := preload("res://assets/fonts/pacifico/Pacifico-Regular.ttf")   ## the user's pick for her name
const NAME_AT := -0.15                               ## the middle of her name, along her
## The cream board along each side, from tools/plank_kit/tad.py (RINGS): z, half as wide, half as high, how far its middle is over AXIS.
const BOARD: Array[Vector4] = [Vector4(1.10, 0.47, 0.49, 0.0), Vector4(0.42, 0.49, 0.51, 0.0), Vector4(-0.28, 0.48, 0.50, 0.01),
	Vector4(-0.62, 0.46, 0.48, 0.02), Vector4(-1.30, 0.41, 0.43, 0.05)]
const AXIS := 1.35                                   ## the shaft, over the ground when she stands level
const WHEELS := Vector3(0, 0, 0.95)                  ## where they touch the ground
const SIT := 0.21                                    ## parked, her tail is on the mud: this far back, in radians
const FRONT := Vector3(0.0, 1.42, 0.0)               ## the front seat (Pip's) in `body`'s own places: what sits there has its hips here
const BACK := Vector3(0.0, 1.50, -1.27)              ## the back seat, Tad's: high enough for his moustache to clear the edge
const IDLE := 9.0                                    ## revs ticking over: radians a second
const FULL := 42.0
const BLUR_FROM := 16.0                              ## past this the blades are a blur

var revs := 0.0                                      ## what the engine is asked for, in radians a second
var parked := true
var roll := 0.0                                      ## radians: more than 0 drops her left wing, the one on +x
var pitch := 0.0                                     ## radians: more than 0 lifts her nose
var body := Node3D.new()                             ## all of her. Hang whoever is flying on it, at FRONT or BACK
var propeller: Node3D
var turning := 0.0                                   ## how fast the propeller really turns
var _hold := Node3D.new()
var _blur: MeshInstance3D
var _tip: Tween


func _init() -> void:
	name = "TadPlane"
	add_child(_hold)
	_hold.add_child(body)
	body.add_child(TadKit.make("biplane"))
	propeller = TadKit.make("propeller")
	propeller.position = Vector3(0, AXIS, 1.87)
	body.add_child(propeller)
	_blur = MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(2.14, 2.14)
	_blur.mesh = disc
	_blur.material_override = _blurred()
	_blur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blur.position = Vector3(0, AXIS, 1.90)
	_blur.visible = false
	body.add_child(_blur)
	for side: float in [-1.0, 1.0]:
		body.add_child(_name_on(side))
	_lean()


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	turning = lerpf(turning, revs, 1.0 - exp(-1.8 * delta))
	if absf(turning) < 0.05 and revs == 0.0:
		turning = 0.0
	propeller.rotation.z = wrapf(propeller.rotation.z + turning * delta, -PI, PI)
	var fast := clampf((turning - BLUR_FROM) / 8.0, 0.0, 1.0)
	_blur.visible = fast > 0.0
	(_blur.material_override as ShaderMaterial).set_shader_parameter("much", fast)
	(propeller.get_node("ink") as MeshInstance3D).visible = fast < 0.5
	_lean()


## Down one side, down the other, and level: "It tips one wing, then the other." Over in `secs`.
func tip_wings(secs := 2.4, far := 0.55) -> Tween:
	if _tip != null:
		_tip.kill()
	_tip = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tip.tween_property(self, "roll", far, secs * 0.28)
	_tip.tween_property(self, "roll", -far, secs * 0.42)
	_tip.tween_property(self, "roll", 0.0, secs * 0.30)
	return _tip


func _lean() -> void:
	if parked:   # back on her tail, about her wheels
		var b := Basis(Vector3.RIGHT, -SIT)
		_hold.transform = Transform3D(b, WHEELS - b * WHEELS)
		body.transform = Transform3D.IDENTITY
		return
	_hold.transform = Transform3D.IDENTITY
	var turned := Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, -roll)
	var shaft := Vector3(0, AXIS, 0)
	body.transform = Transform3D(turned, shaft - turned * shaft)


## Her name, bent onto the board so that it dips where the paint does.
static func _name_on(side: float) -> MeshInstance3D:
	var text := TextMesh.new()
	text.text = "The Second Opinion"
	text.font = PAINTED
	text.font_size = 96
	text.pixel_size = 0.0015
	text.depth = 0.0
	text.curve_step = 1.0
	var from := text.get_mesh_arrays()
	var at: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	for i in at.size():
		at[i] = _on_board(side, NAME_AT - side * at[i].x, 0.5 - at[i].y / 0.29)
		ways[i] = Vector3(side * 0.951, -0.309, 0.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var said := MeshInstance3D.new()
	said.name = "Name"
	said.mesh = mesh
	said.material_override = KartModel.paint(Color("5b2a20"))
	said.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return said


## A place on that board, just clear of the paint: `down` is 0 at its top edge and 1 at its bottom one.
static func _on_board(side: float, z: float, down: float) -> Vector3:
	var i := 0
	while i < BOARD.size() - 2 and z < BOARD[i + 1].x:
		i += 1
	var r := BOARD[i].lerp(BOARD[i + 1], (z - BOARD[i].x) / (BOARD[i + 1].x - BOARD[i].x))
	var top := Vector2(r.y, r.w)
	var foot := Vector2(sin(deg_to_rad(126.0)) * r.y, r.w + cos(deg_to_rad(126.0)) * r.z)
	var p := top.lerp(foot, down) + Vector2(0.951, -0.309) * 0.006
	var x := side * p.x
	return Vector3(x, AXIS + p.y + 0.02 * x + 0.012 * sin(x * 2.3), z)   # one side of her hangs lower (biplane, in tad.py)


static func _blurred() -> ShaderMaterial:
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float much = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float tip = smoothstep(0.80, 0.86, r);
	float arms = 0.75 + 0.25 * sin(atan(p.y, p.x) * 2.0 + TIME * 9.0);
	ALBEDO = mix(vec3(0.72, 0.56, 0.38), vec3(0.95, 0.88, 0.72), tip);
	ALPHA = much * arms * mix(0.26, 0.5, tip) * smoothstep(0.08, 0.2, r) * (1.0 - smoothstep(0.96, 1.0, r));
}"""
	var m := ShaderMaterial.new()
	m.shader = s
	return m
