extends "res://scripts/wickwater_3d.gd"
## Writes down everything the town builder put up, one line per thing, so two builds can be compared with `diff`
## (docs/recipes/town-builder.md). Run it before and after a change to the builder that should change nothing:
##   godot --headless --fixed-fps 60 --path . res://tools/town_probe/fingerprint.tscn -- --out=<file>
## Villagers walk while it builds, so they are listed by who they are, not where they stand.


func _run_flags(_args: PackedStringArray) -> void:
	_dump.call_deferred()


func _dump() -> void:
	_skip_story_triggers()
	var ok := await _build_all(900.0)
	_refresh_active()
	var lines := PackedStringArray()
	for id: String in _chunks:
		var chunk: Dictionary = _chunks[id]
		var moving := {}
		for n: Dictionary in chunk["npcs"]:
			for key: String in ["node", "body"]:
				if n.get(key) is Node:
					moving[n[key]] = true
			lines.append("%s npc %s %s %s" % [id, n.get("story", ""), n.get("who", ""), n.get("bark", "")])
		_walk_node(id, chunk["node"], moving, lines)
		for bl: Dictionary in chunk["blockers"]:
			if not moving.has(bl.get("node")):
				lines.append("%s blocker %s %s" % [id, _v(bl["c"]), bl.get("r", [bl.get("hx"), bl.get("hz"), bl.get("yaw")])])
		for m: Dictionary in chunk["markers"]:
			lines.append("%s marker %s %s %s %s" % [id, m["text"], _v(m["pos"]), m.get("interior", ""), m.get("exit_to", "")])
		for s: Dictionary in chunk["spots"]:
			lines.append("%s spot %s %s" % [id, s["game"], _v(s["pos"])])
	for child in get_children():
		lines.append("root %s %s" % [child.get_class(), _script_of(child)])
	lines.sort()
	FileAccess.open(_arg_value("--out="), FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	print("FINGERPRINT %s: %d chunks, %d lines" % ["PASS" if ok else "FAIL", _chunks.size(), lines.size()])
	get_tree().quit(0 if ok else 1)


func _walk_node(id: String, node: Node, moving: Dictionary, lines: PackedStringArray) -> void:
	if moving.has(node):
		return
	if node is Node3D:
		var t: Transform3D = (node as Node3D).global_transform
		var extra := _script_of(node)
		if node is MeshInstance3D and node.mesh != null:
			extra += " %s %s %s" % [_res(node.mesh), _v(node.mesh.get_aabb().size), _res(node.material_override)]
		elif node is MultiMeshInstance3D and node.multimesh != null:
			extra += " x%d %s %s" % [node.multimesh.instance_count, _res(node.multimesh.mesh), _res(node.material_override)]
		elif node is Label3D:
			extra += " '%s'" % node.text.c_escape()
		lines.append("%s %s %s %s %s %s" % [id, node.get_class(), _v(t.origin), _v(t.basis.get_scale()), _v(t.basis.get_euler()), extra])
	for child in node.get_children():
		_walk_node(id, child, moving, lines)


func _script_of(n: Node) -> String:
	var s: Script = n.get_script()
	return "" if s == null else s.resource_path.get_file()


## A resource by its file; one made on the fly by its class and, for a material, its colour.
func _res(r: Resource) -> String:
	if r == null:
		return "-"
	if r.resource_path != "" and not r.resource_path.contains("::"):
		return r.resource_path
	if r is ShaderMaterial:
		return "shader:%s %s" % [r.shader.resource_path.get_file(), r.get_shader_parameter("albedo_color")]
	if r is StandardMaterial3D:
		return "std %s" % r.albedo_color
	return r.get_class()


func _v(a: Variant) -> String:
	if a is Vector3:
		return "%.2f,%.2f,%.2f" % [a.x + 0.0, a.y + 0.0, a.z + 0.0]
	return "%.2f,%.2f" % [a.x, a.y]
