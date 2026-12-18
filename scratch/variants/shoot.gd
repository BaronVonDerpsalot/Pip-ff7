extends SceneTree
## Cloud probe: renders scenes/creature_variants_sheet.tscn with the given settings to a PNG.
## godot -s shoot.gd -- <out.png> <species,comma> <per_row> <first_seed> <strange_share> [w h]
var _frames := 0
var _out := "/tmp/sheet.png"
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var sheet := (load("res://scenes/creature_variants_sheet.tscn") as PackedScene).instantiate()
	sheet.species = PackedStringArray(a[1].split(","))
	sheet.per_row = int(a[2])
	sheet.first_seed = int(a[3])
	sheet.strange_share = float(a[4])
	var w := int(a[5]) if a.size() > 5 else 1920
	var h := int(a[6]) if a.size() > 6 else 1080
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	root.add_child(sheet)
func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 120:
		root.get_texture().get_image().save_png(_out)
		quit()
	return false
