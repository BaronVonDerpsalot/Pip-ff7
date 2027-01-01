extends Node
## What stands on the Strand, counted, and its rows of houses from the beach and the streets (scratch: run by hand).
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1600x900 res://scratch/strand/buildings.tscn -- --pics=<dir> [--only=a,b] [--rough=<dir of shapes.py>]
## With --rough each view is taken twice: as it is, and with the rough new shapes stood in it (docs/plans/strand-buildings.md).
const VIEWS := {  # where the eye is, and what it looks at, in map metres with a height
	"west": [Vector3(96, 4.5, 128), Vector3(140, 5.5, 97)], "mid": [Vector3(150, 5, 131), Vector3(146, 5.5, 97)],
	"east": [Vector3(188, 4.5, 121), Vector3(213, 6, 88)], "front": [Vector3(112, 3.6, 107.5), Vector3(165, 5.5, 101)],
	"above": [Vector3(140, 75, 175), Vector3(150, 0, 82)]}
## The places in the plan are these, but for the last two (docs/plans/strand-buildings.md). What stands where in the picture: shape, skin, map place, turn, and the plot it takes over (or none: a gap filled).
const ROUGH := [
	["villa", "rose", Vector2(201, 89), 0.14, Vector2(200, 84)], ["hat_shop", "sea", Vector2(122, 96.5), -0.1, Vector2(122, 97)],
	["guesthouse_3", "sand", Vector2(61.5, 83), -0.35, Vector2(61, 83)], ["guesthouse", "blue", Vector2(133, 98), 0.0, Vector2(135, 98)],
	["net_loft", "grey", Vector2(151.5, 99.5), 0.0], ["tearoom", "sand", Vector2(160, 98.5), -0.02, Vector2(160, 98)],
	["net_loft", "sage", Vector2(168.5, 99), 0.05], ["net_loft", "grey", Vector2(172, 99), 0.05],
	["guesthouse_2", "sea", Vector2(178, 97.5), 0.07, Vector2(181, 97)], ["guesthouse_3", "blue", Vector2(183, 97), 0.09],
	["guesthouse", "sand", Vector2(213.5, 92), 0.22], ["net_loft", "grey", Vector2(229, 88), 0.3], ["guesthouse_2", "rose", Vector2(233.5, 87), 0.33]]


## The rough shapes, read straight from their files, and the plots they stand in for.
func _rough(town: Node3D, kit: PlankHouses, dir: String) -> Array[Array]:
	var fresh: Array[Node3D] = []
	var gone: Array[Node3D] = []
	var models := (JSON.parse_string(FileAccess.get_file_as_string(dir + "/kit.json")) as Dictionary)["models"] as Dictionary
	for id: String in models:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_file(dir + "/" + id + ".glb", state)
		var scene := doc.generate_scene(state)
		var parts: Array[Mesh] = []
		for part: String in ["fill", "ink", "far"]:
			var mi := scene.get_node(part)
			parts.append((mi as ImporterMeshInstance3D).mesh.get_mesh() if mi is ImporterMeshInstance3D else (mi as MeshInstance3D).mesh)
		kit._models[id] = models[id]
		kit._meshes[id] = parts
		scene.free()
	for r: Array in ROUGH:
		var c: Vector2 = r[2]
		fresh.append(kit.stand(r[0], r[1], Vector3(c.x, town.ground.height(c), c.y), r[3]))
		if r.size() > 4:
			for n: Node in kit.get_children():
				if n.has_meta("wear") and Vector2(n.position.x, n.position.z).distance_to(r[4]) < 3.5 and not fresh.has(n):
					gone.append(n)
	return [fresh, gone]


func _ready() -> void:
	var dir := "/tmp"
	var only: PackedStringArray = []
	var rough := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		if a.begins_with("--rough="):
			rough = a.trim_prefix("--rough=")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.render_loop_enabled = false
	GameState.set_flag("firefly_joined", true)
	var town: Node3D = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	var kit: PlankHouses = town.find_children("*", "PlankHouses", true, false)[0]
	var count := {}
	for p in kit.placed:
		count[p["model"]] = int(count.get(p["model"], 0)) + 1
		print("PLOT %s %s (%.0f, %.0f)" % [p["model"], p["skin"], p["c"].x, p["c"].y])
	print("COUNT ", count, " of ", kit.placed.size())
	for layer: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var sets: Array[Array] = [[], []]
	if rough != "":
		sets = _rough(town, kit, rough)
	var cam := Camera3D.new()
	cam.fov = 50
	cam.far = 600
	add_child(cam)
	for v: String in VIEWS:
		if not only.is_empty() and not only.has(v):
			continue
		cam.make_current()
		cam.look_at_from_position(VIEWS[v][0], VIEWS[v][1])
		for after in (2 if rough != "" else 1):
			for n: Node3D in sets[0]:
				n.visible = after == 1
			for n: Node3D in sets[1]:
				n.visible = after == 0
			RenderingServer.render_loop_enabled = true
			for i in 4:
				cam.make_current()
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			print("COST %s %d draw calls, %d triangles" % [v, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			get_viewport().get_texture().get_image().save_jpg(dir.path_join(v + ("_after" if after else "") + ".jpg"), 0.9)
			RenderingServer.render_loop_enabled = false
		print("pic ", v)
	get_tree().quit()
