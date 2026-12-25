extends Node
## Which model files cost the most triangles where Pip stands: builds Wickwater round each spot (nothing is drawn) and
## adds up every placed model, its ink twin included. Triangles are the full model's, before any distance version.
## godot --headless --path . res://tools/art3d/tally.tscn [-- --at=LM:A,SB.c] [--reach=60]

var _spots := ["LM:A", "SB.c", "OC.c"]
var _reach := 60.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			_spots = Array(a.substr(5).split(","))
		elif a.begins_with("--reach="):
			_reach = a.substr(8).to_float()
	var town: Node3D = load("res://scenes/wickwater_3d.tscn").instantiate()
	town.load_dist = _reach
	town.unload_dist = _reach + 35.0
	get_tree().root.add_child.call_deferred(town)
	await town.ready
	for spot: String in _spots:
		for def: Dictionary in town._defs():
			if def["id"] == spot:
				town._pip.position = Vector3(def["c"].x, 0, def["c"].y)
		town._update_stream()
		var quiet := 0
		while quiet < 20:
			await get_tree().process_frame
			quiet = quiet + 1 if town._queue.is_empty() else 0
		_count(town, spot)
	get_tree().quit()


func _count(town: Node, spot: String) -> void:
	var sums := {}
	var total := 0
	for n: Node in town.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var copies := 1
		if n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			mesh = (n as MultiMeshInstance3D).multimesh.mesh
			copies = (n as MultiMeshInstance3D).multimesh.instance_count
		if mesh == null:
			continue
		var tris := 0
		for s in mesh.get_surface_count():
			var ix: Variant = mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
			tris += ((ix as PackedInt32Array).size() if ix != null else mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()) / 3
		var from := mesh.resource_path
		if from == "" and n.get_parent() is MeshInstance3D and (n.get_parent() as MeshInstance3D).mesh != null:
			from = (n.get_parent() as MeshInstance3D).mesh.resource_path   # an ink twin counts with its model
		from = from.get_slice("::", 0) if from != "" else "(made in code)"
		var row: Array = sums.get(from, [0, 0])
		sums[from] = [row[0] + tris * copies, row[1] + copies]
		total += tris * copies
	print("SPOT %s: %d triangles" % [spot, total])
	var names := sums.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
	for k: String in names.slice(0, 22):
		print("  %8d  %4d  %s" % [sums[k][0], sums[k][1], k])
