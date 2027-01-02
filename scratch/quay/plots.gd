extends SceneTree
## Prints the Quay's plots (scratch: run by hand).  godot --headless --path . -s res://scratch/quay/plots.gd
func _initialize() -> void:
	var g := TownGround.read("quay")
	for h in g.houses:
		print("PLOT c=(%.0f, %.0f) w=%.1f d=%.1f a=%.2f y=%.1f %s" % [h["c"].x, h["c"].y, h["w"], h["d"], h["a"], g.height(h["c"]), h["name"]])
	quit()
