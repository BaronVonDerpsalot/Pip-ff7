extends Node
## Reeds and grass lean away from Pip (Later: Look and polish). Feeds his feet to every swaying cut-out on the
## screen (scripts/motion_sway.gdshader), including the copies that carry their depth for hiding Pip, so a
## clump parts as he walks past and springs back after. A trial: off when the screen loads (`enabled`),
## F6 turns it on and off.

@export var enabled := false
## Pixels the tips of a stem lean at most, at Pip's full size close to the camera.
@export var amount := 36.0
## How far either side of him stems lean, in Pip heights.
@export var reach := 0.45
## How quickly the lean follows him (higher is snappier); lower lets the reeds spring back more slowly.
@export var follow := 6.0

const TOGGLE := &"debug_look_lean"
const SWAY := preload("res://scripts/motion_sway.gdshader")

var _screen: Screen
var _pip: Node2D
## Every sway material on the screen, with the piece's position on the screen.
var _mats: Array[ShaderMaterial] = []
var _found := false
var _at := Vector2(-10000, -10000)
var _strength := 0.0


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_F6)
	_screen = get_parent() as Screen


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		enabled = not enabled
		LookTrial.announce(self, "Reeds lean away: " + ("on" if enabled else "off"))


## Finds the sway materials once the screen has built everything (the depth occluder makes its copies in its
## own _ready). Each Sway piece's own material also gets its position, which only its depth copy had.
func _find() -> void:
	_found = true
	_pip = _screen.get_node_or_null("World/Pip") as Node2D
	for node in _screen.find_children("*", "CanvasItem", true, false):
		var m := (node as CanvasItem).material as ShaderMaterial
		if m != null and m.shader == SWAY and not _mats.has(m):
			if node is Sprite2D and not m.get_shader_parameter("depth_mode"):
				m.set_shader_parameter("piece_pos", (node as Sprite2D).position)
			_mats.append(m)


func _process(delta: float) -> void:
	if _screen == null:
		return
	if not _found:
		_find()
	if _pip == null:
		return
	var target := 1.0 if enabled else 0.0
	_strength = move_toward(_strength, target, delta * 2.0)
	var k := 1.0 - exp(-follow * delta)
	var feet := _pip.global_position
	_at = feet if _at.x < -9000.0 else _at.lerp(feet, k)
	var h := _screen.height_at(feet.y)
	var amp := amount * _strength * h / _screen.near_height
	for m in _mats:
		m.set_shader_parameter("push_amp", amp)
		m.set_shader_parameter("push_at", _at)
		m.set_shader_parameter("push_radius", h * reach)
