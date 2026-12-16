extends Node2D

## Test bed for MotionOverlay (docs/recipes/motion-overlay.md): the painting with its overlay, nothing else.
## Two ways to put water on the fountain: the Flow clip's overlay (`Fountain`) and the procedural fallback
## (`Procedural`, no Flow). Space switches the overlay off and on, P the procedural water, B toggles blending
## between the overlay's frames. Run with `-- --shots=<dir> --mode=flow|procedural` to save screenshots
## (water on at 1 s, 1.4 s, 2.2 s, then off) and quit.

@onready var _overlay: MotionOverlay = $Fountain
@onready var _procedural: FountainWater = $Procedural
var _mode := "flow"
var _shots_dir := ""
var _t := 0.0
var _taken := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots_dir = arg.substr(8)
			DirAccess.make_dir_recursive_absolute(_shots_dir)
		elif arg.begins_with("--mode="):
			_mode = arg.substr(7)
	_overlay.visible = _mode == "flow"
	_procedural.visible = _mode == "procedural"


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE:
		_overlay.visible = not _overlay.visible
	elif key.keycode == KEY_P:
		_procedural.visible = not _procedural.visible
	elif key.keycode == KEY_B:
		_overlay.blend_between_frames = not _overlay.blend_between_frames


func _process(delta: float) -> void:
	if _shots_dir.is_empty():
		return
	_t += delta
	var times := [1.0, 1.4, 2.2, 2.6]
	if _taken < times.size() and _t >= times[_taken]:
		if _taken == 3:
			_overlay.visible = false
			_procedural.visible = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/shot_%d.png" % [_shots_dir, _taken])
		_taken += 1
		if _taken == times.size():
			get_tree().quit()
