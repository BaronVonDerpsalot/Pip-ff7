extends "res://scripts/wickwater_3d.gd"
## Pictures of each door building in the town: from in front of its door (shut), with the door open, and from higher up.
## godot --path . res://scratch/doors/look.tscn -- --out=/tmp/look [--only=Sweet]

func _ready() -> void:
	super._ready()
	_look_round.call_deferred()


func _look_round() -> void:
	var out := "/tmp/look"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	for i in 10:
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	for id: String in squares:
		for it: Dictionary in squares[id].get("place", []):
			var door := String(it.get("text", ""))
			if it.get("t") != "door" or not RoomHost.opens(door) or (only != "" and not door.contains(only)):
				continue
			await _one(cam, out, id, it, door.get_slice(" ", 0).to_lower())
	get_tree().quit()


func _one(cam: Camera3D, out: String, id: String, it: Dictionary, file: String) -> void:
	var c: Vector2 = squares[id]["c"]
	var at := Vector3(c.x + float(it["at"][0]), 0, c.y + float(it["at"][1]))
	_pip.position = Vector3(at.x, _ground_y(at.x, at.z), at.z)
	_update_stream(true)
	await _wait_ready([id], 200.0)
	for k in 20:
		await get_tree().process_frame
	for layer in find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var yaw := deg_to_rad(float(it.get("yaw", 0.0)))
	var front := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(front.z, 0, -front.x)
	var gy := _ground_y(at.x, at.z)
	cam.position = at + front * 9.0 + Vector3(0, gy + 4.5, 0)
	cam.look_at(at + Vector3(0, gy + 2.4, 0) - front * 2.0)
	cam.current = true
	await _snap("%s/%s.png" % [out, file])
	for ch: Dictionary in _chunks.values():
		for m: Dictionary in ch["markers"]:
			if m.has("leaf") and is_instance_valid(m["leaf"]):
				(m["leaf"] as Node3D).rotation.y = DoorBuildings.OPEN
	await _snap("%s/%s_open.png" % [out, file])
	cam.position = at + front * 12.0 + side * 9.0 + Vector3(0, gy + 9.0, 0)
	cam.look_at(at + Vector3(0, gy + 1.5, 0) - front * 2.0)
	await _snap("%s/%s_side.png" % [out, file])
	for ch2: Dictionary in _chunks.values():
		for m2: Dictionary in ch2["markers"]:
			if m2.has("leaf") and is_instance_valid(m2["leaf"]):
				(m2["leaf"] as Node3D).rotation.y = 0.0


func _snap(path: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.resize(640, 360)
	img.save_png(path)
