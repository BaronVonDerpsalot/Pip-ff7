extends Node
## Opens Extras, has Pip show the film or the code (PipPresents), and saves pictures of each part. Run (cloud):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method forward_plus --resolution 1920x1080 --fixed-fps 12 \
##     res://tools/extras_probe/probe.tscn -- --show=code --private=/tmp/priv --out=/tmp/extras
## --private is a folder with a stand-in christine.ogv and christine_qr.png; without it, what a test build with neither shows.
## Only the frames that are saved get drawn, so it runs far faster than it plays.

const AT := {
	&"carrying": [0.9, 2.0], &"holding": [0.1, 1.6, 9.6],
	&"opening": [0.9, 3.2, 4.8, 6.3], &"film": [0.2, 1.5], &"paused": [0.5, 2.0], &"over": [2.0, 7.0], &"missing": [2.0],
}
var _menu: ExtrasMenu
var _part := &""
var _since := 0.0
var _taken := 0
var _out := "/tmp/extras"
var _what := "code"
var _paused_once := false
var _seen := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--show="):
			_what = a.trim_prefix("--show=")
		elif a.begins_with("--private="):
			PrivateFilm.folder = a.trim_prefix("--private=")
	if PrivateFilm.folder == "":
		PrivateFilm.folder = "/nowhere"
	DirAccess.make_dir_recursive_absolute(_out)
	_menu = (load("res://scenes/extras.tscn") as PackedScene).instantiate() as ExtrasMenu
	add_child(_menu)
	RenderingServer.render_loop_enabled = false
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if _what == "code":
		_menu.show_code()
	else:
		_menu.play_film()
	_menu._screen.part_started.connect(_on_part)


func _on_part(which: StringName) -> void:
	_part = which
	_since = 0.0
	_taken = 0
	_seen[which] = int(_seen.get(which, 0)) + 1
	print("PART %s" % which)


func _process(delta: float) -> void:
	_since += delta
	var times: Array = AT.get(_part, [])
	if _taken < times.size() and _since >= times[_taken] and _seen[_part] == 1:
		_taken += 1
		for i in 3:
			RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_out, _part, _taken])
	if _part == &"film" and _since > 2.0 and not _paused_once:
		_paused_once = true
		_menu._screen.press()
	elif _part == &"paused" and _since > 3.0:
		_menu._screen.press()
	elif _since > 11.0 and _part in [&"holding", &"over", &"missing"]:
		_menu._screen.close()
		print("BACK IN THE MENU: %s" % (not _menu.is_showing_film() and _menu._page.visible))
		_part = &""
		get_tree().quit()
