class_name PipPortrait
extends Node
## Pip's picture in the dialogue box, alive: his own model with PipFace, framed as the painted-in ones are
## (tools/portraits/faces.gd takes those from the same model, and they still stand in where a box has no Pip of its own).
## He blinks, looks about, pulls the face the line asks for and moves his mouth while he speaks.

const SIDE := 400
## The frame, as faces.gd has it: up from his head bone, how much of the world it takes in, and the camera's angles.
const UP := 0.72
const HEIGHT := 3.5
const TURN := 20.0
const DOWN := 4.0

var _live: PipLive3D
var _pulled := &""       ## a face to pull whatever he is saying (the kart's inset while he holds one in)
var _crossed := 0.0


func _ready() -> void:
	_live = PipLive3D.new()
	add_child(_live)
	_live.viewport.size = Vector2i(SIDE, SIDE)
	_live.viewport.msaa_3d = Viewport.MSAA_4X
	_live.face.own_blink = false
	var skeleton := _live._model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("head")).origin
	var at := head + Vector3(0.0, UP - 0.12, 0.0)
	var from := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(DOWN)).rotated(Vector3.UP, deg_to_rad(TURN))
	_live._camera.size = HEIGHT
	_live._camera.look_at_from_position(at + from * PipLive3D.CAMERA_DISTANCE, at)
	show_him(false)


## Pulls a face of its own, eyes crossed `crossed` degrees, until told otherwise: "" goes back to the dialogue's.
func pull(mood: StringName, crossed := 0.0) -> void:
	_pulled = mood
	_crossed = crossed
	_live.face.follows_talk = mood == &""
	_live.face.crossed = crossed


func texture() -> Texture2D:
	return _live.viewport.get_texture()


## Draws only while he is the one speaking.
func show_him(on: bool) -> void:
	set_process(on)
	_live.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	_live.step(Vector2.ZERO, "idle", 1.0, delta)
	if _pulled != &"":
		_live.face.flash(_pulled, 0.2)   # step() sets his mood from his gait, and a flash has the last word
