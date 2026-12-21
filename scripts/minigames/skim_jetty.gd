class_name SkimJetty
extends RefCounted
## The little plank jetty where stones are skimmed (THE-232): planks from the bank out over the lake, on stub posts.
## Scenery only: nothing walks on it or bumps into it. `at` is the district's `lake_anchor` (-z over the water).

const WIDTH := 1.9
const PLANKS := 6


static func build(world: Node3D, at: Transform3D) -> Node3D:
	var root := Node3D.new()
	root.name = "SkimJetty"
	root.transform = at
	world.add_child(root)
	for i in PLANKS:
		var shade := Color(0.6, 0.43, 0.27).darkened(0.05 * (i % 3))
		root.add_child(_box(Vector3(WIDTH - 0.1 * (i % 2), 0.08, 0.4), Vector3(0.04 * (i % 2), 0.09, 0.55 - i * 0.45), shade))
	for x: float in [-WIDTH / 2.0, WIDTH / 2.0]:
		for z: float in [-0.5, -1.75]:
			root.add_child(_box(Vector3(0.16, 1.0, 0.16), Vector3(x, -0.2, z), Color(0.38, 0.27, 0.19)))
	return root


static func _box(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.roughness = 1.0
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	return part
