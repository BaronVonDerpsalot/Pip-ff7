extends Node
## Plays the ending through and saves pictures of it. Run (cloud): xvfb-run -a godot --path . --rendering-driver opengl3
## --resolution 1920x1080 --fixed-fps 10 res://tools/ending/capture.tscn -- --out=/tmp/ending --from=credits
## --from starts at a part (evening, road, credits, dedication) and stops when that part ends. Only the frames that are
## saved get drawn, so it runs far faster than it plays. Pictures are taken at these seconds after each part starts.

const AT := {
	&"evening": [4.5, 24.5, 30.5],
	&"road": [3.5, 7.5, 12.0, 18.5, 24.0],
	&"credits": [4.0, 12.0, 30.0, 45.0, 62.0, 78.0, 88.0, 90.5],
	&"dedication": [3.0, 8.0, 14.0],
	&"leaving": [0.4, 1.8],
}
var _ending: Ending
var _part := &""
var _since := 0.0
var _taken := 0
var _out := "/tmp/ending"
var _from := &"evening"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--from="):
			_from = StringName(a.trim_prefix("--from="))
	DirAccess.make_dir_recursive_absolute(_out)
	_ending = (load("res://scenes/ending.tscn") as PackedScene).instantiate() as Ending
	_ending.after_scene = ""
	_ending.start_at = _from
	RenderingServer.render_loop_enabled = false
	_ending.part_started.connect(func(part: StringName) -> void:
		_part = part
		_since = 0.0
		_taken = 0
		print("ENDING %s at %.1f s" % [part, Engine.get_process_frames() / 10.0]))
	add_child(_ending)


func _process(delta: float) -> void:
	_since += delta
	var times: Array = AT.get(_part, [])
	if _taken < times.size() and _since >= times[_taken]:
		_taken += 1
		var name_ := "%s/%s_%d.png" % [_out, _part, _taken]
		for i in 3:  # the 3D crowd reaches the screen a frame late
			RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png(name_)
	if _part == &"dedication" and _since > 17.0:
		_press(&"talk")
	if _part != _from and not (_from == &"dedication" and _part == &"leaving"):
		get_tree().quit()
	if _part == &"leaving" and _since > 5.0:
		get_tree().quit()


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
