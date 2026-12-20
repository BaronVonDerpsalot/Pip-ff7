extends "res://scripts/wickwater_3d.gd"
## Wickwater with Reed Row's filler houses built from the free Quaternius kit (THE-216), to set beside the plain scene
## (wickwater_3d.tscn). Same flags. Shortcut: the plain scene with `-- --freehouses` does the same.


func _setup() -> void:
	super._setup()
	free_houses = true
