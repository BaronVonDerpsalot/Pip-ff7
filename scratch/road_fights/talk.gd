extends "res://scratch/road_fights/reel.gd"
## What they say in the review fight, played with real presses: every line as it goes up, and a picture of each with `--shots=`.
##   godot --headless --path . --audio-driver Dummy --fixed-fps 60 res://scratch/road_fights/talk.tscn -- --only=1 --farts=toot,stink --show=start

var shots := ""
var _heard := {}
var _was := ""
var _for := 0


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(shots)


func _process(_delta: float) -> void:
	if fight == null or not is_instance_valid(fight) or fight._talk == null:
		return
	var now := String(fight._talk._now.get("text", ""))
	_for = _for + 1 if now == _was else 0
	if now != "" and now != _was:
		print("SAYS [%s] %s: %s" % [fight._talk.last, fight._talk._now["who"], now])
		if _heard.has(now):
			print("AGAIN ", now)
		_heard[now] = true
		_n += 1
	_was = now
	if shots == "":
		return
	RenderingServer.render_loop_enabled = now != "" and _for >= 12 and _for <= 16   # needs --fixed-fps 60
	if now != "" and _for == 16:
		var box := fight._talk.get_global_rect()
		if not Rect2(0, 0, 1920, 1080).encloses(box):
			print("FAIL off the screen: ", box)
		get_viewport().get_texture().get_image().save_png(shots.path_join("talk_%02d.png" % _n))


var _n := 0
