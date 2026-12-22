extends Node3D
func _ready() -> void:
	var o := KitCreature.new()
	o.creature = "bog_organ_asleep"
	o.height = 6.0
	add_child(o)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-30,-20,0); add_child(l)
	var c := Camera3D.new(); add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 9.0; c.position = Vector3(0, 3, 30); c.current = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/organ.png")
	var tris: Array = []
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		print(mi.name, " ", mi.global_transform * mi.get_aabb())
		tris.append([mi.mesh.generate_triangle_mesh(), mi.global_transform.affine_inverse()])
	for p: Vector2 in [Vector2(-1.39,2.0),Vector2(-.29,2.2)]:
		for dx in [-0.2,0.0,0.2]:
			for t in tris:
				var a: Vector3 = t[1]*Vector3(p.x+dx,p.y,30)
				var b: Vector3 = t[1].basis*Vector3(0,0,-1)
				var h: Dictionary = t[0].intersect_ray(a,b.normalized())
				if not h.is_empty(): print(p, dx, " z ", (t[1] as Transform3D).affine_inverse()*h.position)
	get_tree().quit()
