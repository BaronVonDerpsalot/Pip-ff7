class_name PipLive3D
extends Node
## Stands in for the game's PipLive3D, so the kart's own Pip (setup.sh copies it from the game) works here unchanged.

const MODEL := preload("res://pip/pip_live.glb")

var _hull_mat: ShaderMaterial


## The toon paint and the ink line, as the game dresses him.
func _dress(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var kind := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = load("res://pip/pip_toon.gdshader")
			if kind.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif kind == "pip_brow":
				mat.set_shader_parameter("base_tex", load("res://pip/pip_live_pip texture.png"))
			else:
				mat.set_shader_parameter("base_tex", load("res://pip/pip_live_pip_base_belly.png"))
				_hull_mat = ShaderMaterial.new()
				_hull_mat.shader = load("res://pip/pip_hull.gdshader")
				mat.next_pass = _hull_mat
			mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_dress(child)
