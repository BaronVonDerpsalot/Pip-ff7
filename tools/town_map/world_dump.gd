extends SceneTree
## Writes how high the ground of every Tidesend district is, for tools/town_map/world.py (which runs this): one file of floats a district, a metre
## apart, TownGround.MARGIN out past its edges, without the hills TownGround puts round a map that stands alone.
##   godot --headless --path . -s res://tools/town_map/world_dump.gd -- <folder>


func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/world.json"))
	for id: String in world["at"]:
		var g := TownGround.read(id)
		var m := TownGround.MARGIN
		for i in g._height.size():
			var x := float(i % g._nx) - m
			var z := float(i / g._nx) - m
			var out := maxf(maxf(-x, x - g.size.x), maxf(-z, z - g.size.y)) - 4.0
			if out > 0.0 and g._water[i] <= 0.0:   # as in TownGround._take
				g._height[i] -= pow(out, 1.3) * 0.1 * smoothstep(0.0, 6.0, -g._water[i])
		FileAccess.open("%s/%s.f32" % [dir, id], FileAccess.WRITE).store_buffer(g._height.to_byte_array())
	quit()
