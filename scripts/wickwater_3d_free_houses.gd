extends "res://scripts/wickwater_3d.gd"
## Wickwater with Reed Row's filler houses built from the free Quaternius kit (THE-218), to set beside the plain scene
## (wickwater_3d.tscn). Same flags. Shortcut: the plain scene with `-- --freehouses` does the same.


func _setup() -> void:
	super._setup()
	free_houses = true
	# Spawn in a converted district so the change shows at once: Reed Row's square RR.c. Others: `-- --spawn=SB.c`
	# (Steam Baths), or walk there; the arg wins because it is read after this.
	# Probes and shot runs keep the layout's start, because they walk from there.
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a != "--freehouses" and not a.begins_with("--spawn=") and a != "--run":
			return
	spawn_square = "RR.c"
