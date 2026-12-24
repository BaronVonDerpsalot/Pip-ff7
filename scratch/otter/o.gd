extends Node
func _ready() -> void:
	SaveGame.autosave_enabled = false
	var room := (load("res://scripts/rooms/beached_cabin.gd") as GDScript).new() as Room3D
	add_child(room)
	for i in 60: await get_tree().process_frame
	var o: Node3D = room._otter
	var holder := o.get_parent() as Node3D
	for c in holder.get_children():
		if c is MeshInstance3D or c.get_class() == "Node3D": print(c.name, " ", c.position, " ", (c.get_aabb() if c.has_method("get_aabb") else ""))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 35
	var n := 0
	for yz: Array in [[0.12, 0.1], [0.45, 0.1], [0.55, 0.15], [0.65, 0.2]]:
		o.position = Vector3(0, yz[0], yz[1])
		for side in [Vector3(0, 1.6, 3.0), Vector3(2.6, 1.3, 1.0)]:
			cam.global_position = holder.global_position + side
			cam.look_at(holder.global_position + Vector3(0, 0.6, 0))
			cam.make_current()
			for i in 6: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("/tmp/rp/o%d.png" % n)
			n += 1
	get_tree().quit()
