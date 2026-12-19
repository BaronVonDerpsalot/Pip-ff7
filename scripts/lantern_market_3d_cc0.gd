extends "res://scripts/lantern_market_3d.gd"
## The Lantern Market with Market Square dressed in free CC0 props (assets/props_cc0, THE-198), so it can be set beside the
## plain scene (lantern_market_3d.tscn). Same flags. Shortcut: the plain scene with `-- --cc0` does the same.


func _setup() -> void:
	super._setup()
	cc0_props = true
