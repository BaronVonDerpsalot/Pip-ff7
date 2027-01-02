extends "res://scripts/towns/the_divide.gd"
## Where every house and every scattered thing stands, to see what a pool on the map moved.  godot --headless ... -- --out=<file>
func _peopled() -> bool:
	return false


func _raise() -> void:
	await super()
	var out := "/tmp/layout.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var f := FileAccess.open(out, FileAccess.WRITE)
	for root: Node in [_houses, dressing]:
		for n in root.find_children("*", "", true, false):
			if n.has_meta("model"): f.store_line("%s %s" % [n.get_meta("model"), (n as Node3D).position])
	for p in scatter.solids: f.store_line("rock %s" % p)
	for kind: String in scatter._plants:
		for t: Transform3D in scatter._plants[kind]: f.store_line("%s %s" % [kind, t.origin])
	for t in scatter._pebbles: f.store_line("pebble %s" % t.origin)
	f.close()
	get_tree().quit()
