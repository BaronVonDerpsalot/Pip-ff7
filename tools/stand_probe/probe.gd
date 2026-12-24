extends "res://scripts/wickwater_3d.gd"
## Do people stand on the ground, or in it? Walks Pip round the squares and measures, for him and for everybody near him, how far
## the lowest point of their body as it is posed lies over the floor that is drawn there (`stand_y`).
##   godot --headless --path . res://tools/stand_probe/probe.tscn -- [--squares=A,B,BG.c]
## Prints one line per model and clip (lowest, middle and highest gap in cm, share of their height), and FAIL when a middle is off.

const SUNK := 0.035       # metres: deeper than this and the toes go
const FLOATS := 0.06


func _run_flags(_args: PackedStringArray) -> void:
	_measure.call_deferred()


func _measure() -> void:
	slice_ms = 400.0
	var ids := _arg_value("--squares=").split(",", false)
	if ids.is_empty():
		ids = PackedStringArray(["A", "B", "BG.c", "CH.c", "RR.c", "OC.c"])
	var rows := {}
	for id in ids:
		var c: Vector2 = squares[id]["c"]
		_pip.position = Vector3(c.x + 3.0, stand_y(c.x + 3.0, c.y + 5.0), c.y + 5.0)
		_update_stream(true)
		await _wait_ready(_ids_near(c), 120.0)
		for k in 6:
			for i in 9:
				await get_tree().process_frame
			_around(rows)
	var bad := 0
	var names := rows.keys()
	names.sort()
	for key: String in names:
		var gaps: Array = rows[key]
		gaps.sort()
		var mid: float = gaps[gaps.size() / 2]
		var off := mid < -SUNK or mid > FLOATS
		bad += int(off)
		print("%s %-52s n=%-4d low %5.1f  mid %5.1f  high %5.1f cm" % ["!!" if off else "  ", key, gaps.size(), gaps[0] * 100.0, mid * 100.0, gaps[-1] * 100.0])
	print("PROBE %s (%d of %d off)" % ["OK" if bad == 0 else "FAIL", bad, rows.size()])
	get_tree().quit(0 if bad == 0 else 1)


func _around(rows: Dictionary) -> void:
	_note(rows, "pip", _pip, _pip_anim)
	for ch: Dictionary in _chunks.values():
		if not is_instance_valid(ch.get("node")):
			continue
		for body: Node3D in (ch["node"] as Node3D).get_children().filter(func(n: Node) -> bool: return n is Node3D and n.has_meta("on_ground")):
			if not body.is_visible_in_tree() or body.global_position.distance_to(_pip.global_position) > 40.0:
				continue
			var kc := body as KitCreature
			var anim: AnimationPlayer = kc._anim if kc != null else body.find_child("AnimationPlayer", true, false)
			_note(rows, "kit " + kc.creature if kc != null else body.scene_file_path.get_file().trim_suffix("_live.glb"), body, anim)


func _note(rows: Dictionary, who: String, body: Node3D, anim: AnimationPlayer) -> void:
	var low := lowest(body)
	if low == INF:
		return
	var key := "%s / %s" % [who, anim.current_animation if anim != null else "-"]
	if not rows.has(key):
		rows[key] = []
	(rows[key] as Array).append(low - stand_y(body.global_position.x, body.global_position.z))


## The lowest a body's skinned meshes reach as they are posed now, in the world.
static func lowest(body: Node3D) -> float:
	var low := INF
	for skel: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
		for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null or not mi.visible:
				continue
			var turns: Array[Transform3D] = []
			for b in mi.skin.get_bind_count():
				var bone := mi.skin.get_bind_bone(b)
				if bone < 0:
					bone = skel.find_bone(mi.skin.get_bind_name(b))
				turns.append(skel.global_transform * skel.get_bone_global_pose(bone) * mi.skin.get_bind_pose(b))
			for s in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(s)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
				var per := bones.size() / maxi(points.size(), 1)
				for v in range(0, points.size(), 3):
					var y := 0.0
					for w in per:
						var k := weights[v * per + w]
						if k > 0.0:
							y += k * (turns[bones[v * per + w]] * points[v]).y
					low = minf(low, y)
	return low
