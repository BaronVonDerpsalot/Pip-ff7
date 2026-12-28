extends "res://scripts/towns/the_divide.gd"
## Where every kit model stands, one a line, to see what a change to the map moved.  godot --headless ... -- --out=<file>
func _raise() -> void:
	await super()
	var out := "/tmp/layout.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var f := FileAccess.open(out, FileAccess.WRITE)
	for n in _houses.get_children():
		if n.has_meta("model"): f.store_line("%s %.2f %.2f %.2f %.2f" % [n.get_meta("model"), n.position.x, n.position.y, n.position.z, n.rotation.y])
	f.close()
	get_tree().quit()
