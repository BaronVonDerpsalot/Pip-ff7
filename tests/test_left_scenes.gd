extends SmokeTest
## A loop that waits for the next frame must stop once its scene is left (THE-307). Off the tree, get_tree() is null: the editor
## stops the function there with an error, but the packaged game doesn't check, so the loop never waits again and the game freezes.

## Loops only a probe runs, on a scene nobody leaves: "file:function".
const PROBES: Array[String] = ["lantern_market_3d.gd:_probe", "lantern_market_3d.gd:_fps_flythrough", "district_3d.gd:_wait_ready", "district_3d.gd:_walk"]
const PROBE_FILES: Array[String] = ["wickwater_3d.gd"]


func test_waiting_loops_stop_when_the_scene_is_left() -> void:
	var seen := _scan("res://scripts")
	check(seen > 20, "found only %d waiting loops: is the scan still reading them?" % seen)


func _scan(dir: String) -> int:
	var seen := 0
	for sub in DirAccess.get_directories_at(dir):
		if not sub in ["debug", "review"]:
			seen += _scan(dir.path_join(sub))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and not f.ends_with("_test.gd") and not f in PROBE_FILES:
			seen += _read(dir.path_join(f))
	return seen


func _read(path: String) -> int:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var in_func := ""
	var seen := 0
	for i in lines.size():
		if lines[i].begins_with("func ") or lines[i].begins_with("static func "):
			in_func = lines[i].get_slice("func ", 1).get_slice("(", 0)
		var code := lines[i].strip_edges()
		if not code.begins_with("while "):
			continue
		var deep := _depth(lines[i])
		var loop := code
		for j in range(i + 1, lines.size()):
			if lines[j].strip_edges() != "" and _depth(lines[j]) <= deep:
				break
			loop += "\n" + lines[j]
		if not loop.contains("await get_tree()"):
			continue
		seen += 1
		check(loop.contains("is_inside_tree()") or PROBES.has("%s:%s" % [path.get_file(), in_func]),
				"%s:%d (%s) waits in a loop with no `if not is_inside_tree(): return` after the await" % [path, i + 1, in_func])
	return seen


func _depth(line: String) -> int:
	return line.length() - line.lstrip("\t").length()
