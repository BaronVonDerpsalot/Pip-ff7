class_name FilmPip
extends RefCounted
## Pips for the film in Extras (docs/recipes/extras.md): `make` is one whole Pip with his face, for near the camera, and
## `flock_meshes` is his anime run as still poses, for drawing hundreds or thousands at once as MultiMeshes.
## Everything comes from pip_live.glb and PipLoops' numbers, so the rig is never touched.

const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SCALE := 0.235   ## as District3D.PIP_SCALE
const POSES := 8       ## moments of the run kept for the flocks

## His run, leaning right over with both arms straight out behind him.
const ANIME := {"arm": 5.0, "elbow": 6.0, "reach": -88.0, "out": 26.0, "lean": 34.0, "yaw": 6.0, "ears": 10.0, "nod": 1.5}

static var _anime: Animation


## One Pip. `sun` is the way the light travels.
static func make(sun: Vector3, outlined := true) -> Node3D:
	var pip := MODEL.instantiate() as Node3D
	var hull: ShaderMaterial = null
	if outlined:
		hull = ShaderMaterial.new()
		hull.shader = HULL
		hull.set_shader_parameter("thickness", 0.022)
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _paint(mi.mesh.surface_get_material(i), sun, hull))
	pip.scale = Vector3.ONE * SCALE
	return pip


static func _paint(src: Material, sun: Vector3, hull: Material) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("light_dir", sun)
	var named := src.resource_name if src else ""
	if named.begins_with("pip_eye"):
		mat.set_shader_parameter("use_texture", false)
		mat.set_shader_parameter("flat_tone", true)
		mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
	elif named == "pip_brow":
		mat.set_shader_parameter("base_tex", BROW)
	else:
		mat.set_shader_parameter("base_tex", BODY)
		mat.next_pass = hull
	return mat


## Once he is in the tree: his loops, his face, and the anime run as "anime/run".
static func wake(pip: Node3D) -> PipFace:
	var face := PipFace.wake(pip)
	face.fidgets = false
	face.follows_talk = false
	var pose := FilmPose.new()
	face.get_parent().add_child(pose)
	face.get_parent().move_child(pose, face.get_index())   # his face goes on last
	pip.set_meta(&"pose", pose)
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	var lib := AnimationLibrary.new()
	lib.add_animation(&"run", anime_run())
	anim.add_animation_library(&"anime", lib)
	anim.play(&"pip_idle")
	return face


static func anime_run() -> Animation:
	if _anime == null:
		var model := MODEL.instantiate() as Node3D
		var idle := (model.get_node("AnimationPlayer") as AnimationPlayer).get_animation(&"pip_idle")
		var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var root := String(idle.track_get_path(0)).get_slice(":", 0)
		var g := (PipLoops.GAITS["pip_run"] as Dictionary).duplicate()
		g.merge(ANIME, true)
		_anime = PipLoops._bake(sk, PipLoops._stance(idle, sk), root, PipLoops.LENGTH, PipLoops.SAMPLES,
				PipLoops._step_pose.bind(g, false))
		model.free()
	return _anime


## `clip` as POSES still meshes, `detail` from 0 (a few hundred triangles) to 1 (all of him). Needs a node in the tree.
static func flock_meshes(at: Node, sun: Vector3, clip: StringName, detail: float) -> Array[ArrayMesh]:
	var pip := make(sun, false)
	at.add_child(pip)
	wake(pip).strength = 0.0
	pip.scale = Vector3.ONE
	pip.global_transform = Transform3D.IDENTITY
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	var sk := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	anim.play(clip, 0.0)
	var out: Array[ArrayMesh] = []
	for k in POSES:
		anim.seek(anim.get_animation(clip).length * k / POSES, true)
		sk.force_update_all_bone_transforms()
		await at.get_tree().process_frame
		var whole := ArrayMesh.new()
		for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
			var small := mi.mesh.get_faces().size() < 1000 and detail < 0.5   # pupils' rims and the like
			if small and mi.get_surface_override_material(0).get_shader_parameter("base_tex") == BROW:
				continue
			var still: ArrayMesh = mi.bake_mesh_from_current_skeleton_pose() if mi.skin != null else mi.mesh
			for s in still.get_surface_count():
				var tool := SurfaceTool.new()
				tool.append_from(still, s, mi.global_transform)
				var arrays := _thin(tool.commit_to_arrays(), detail)
				whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				whole.surface_set_material(whole.get_surface_count() - 1, mi.get_surface_override_material(s))
		out.append(whole)
	pip.queue_free()
	return out


static func _thin(arrays: Array, detail: float) -> Array:
	if detail >= 1.0:
		return arrays
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(60.0, 25.0, [])
	var want := int((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * detail)
	var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		var idx := im.get_surface_lod_indices(0, l)
		if absi(idx.size() - want) < absi(best.size() - want):
			best = idx
	arrays[Mesh.ARRAY_INDEX] = best
	return arrays
