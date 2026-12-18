@tool
class_name HouseModel
extends Node3D
## THE-186: one house model, recoloured and scaled per district. Drop a GLB in `model`, then edit the exports in the editor or at run time.
## Replaces each surface's material with house_recolour.gdshader (the baked albedo goes in as `albedo`); nothing is saved into the GLB.
## Palettes: HouseModel.PALETTES (name -> values). Call `apply_palette("lantern_red")` or set the exports directly.

const SHADER := preload("res://scripts/town/house_recolour.gdshader")

## Wickwater houses are baked jade roof (hue 0.40) with vermilion trim (hue 0.03). Shifts are added to the hue (0..1 wraps).
const PALETTES := {
	"jade_vermilion": {"roof_shift": 0.0, "roof_sat": 1.0, "roof_val": 1.0, "trim_shift": 0.0, "trim_sat": 1.0, "trim_val": 1.0},
	"blue_roof": {"roof_shift": 0.2, "roof_sat": 1.0, "roof_val": 1.0, "trim_shift": 0.0, "trim_sat": 1.0, "trim_val": 1.0},
	"plum_roof": {"roof_shift": 0.55, "roof_sat": 0.9, "roof_val": 0.9, "trim_shift": 0.0, "trim_sat": 1.0, "trim_val": 1.0},
	"ochre_roof": {"roof_shift": -0.27, "roof_sat": 0.9, "roof_val": 1.1, "trim_shift": 0.0, "trim_sat": 1.0, "trim_val": 1.0},
	"grey_slate_dark_trim": {"roof_shift": 0.0, "roof_sat": 0.15, "roof_val": 0.75, "trim_shift": 0.0, "trim_sat": 0.5, "trim_val": 0.45},
	"green_trim": {"roof_shift": 0.55, "roof_sat": 0.9, "roof_val": 1.0, "trim_shift": 0.33, "trim_sat": 0.9, "trim_val": 0.9},
}

@export var model: PackedScene: set = _set_model
@export_group("Size")
## Uniform scale on top of whatever the node's own scale is. 1.0 = the model as imported.
@export_range(0.2, 4.0, 0.01) var house_scale := 1.0: set = _set_scale
@export_group("Roof")
@export_range(-1.0, 1.0, 0.01) var roof_shift := 0.0: set = _set_roof_shift
@export_range(0.0, 2.0, 0.01) var roof_sat := 1.0: set = _set_roof_sat
@export_range(0.0, 2.0, 0.01) var roof_val := 1.0: set = _set_roof_val
@export_group("Trim")
@export_range(-1.0, 1.0, 0.01) var trim_shift := 0.0: set = _set_trim_shift
@export_range(0.0, 2.0, 0.01) var trim_sat := 1.0: set = _set_trim_sat
@export_range(0.0, 2.0, 0.01) var trim_val := 1.0: set = _set_trim_val
@export_group("Walls")
@export var wall_tint := Color.WHITE: set = _set_wall_tint
@export_group("Source colours")
## Hue windows of the colours baked into the model. Change only for a house baked with other colours.
@export_range(0.0, 1.0, 0.005) var source_roof_hue := 0.40: set = _set_source_roof_hue
@export_range(0.0, 1.0, 0.005) var source_trim_hue := 0.03: set = _set_source_trim_hue

var _mats: Array[ShaderMaterial] = []
var _body: Node3D

func _ready() -> void:
	_rebuild()

func apply_palette(palette: String) -> void:
	var p: Dictionary = PALETTES.get(palette, {})
	for k in p: set(k, p[k])

func _rebuild() -> void:
	if _body != null:
		_body.queue_free(); _body = null
	_mats.clear()
	if model == null or not is_inside_tree():
		return
	_body = model.instantiate() as Node3D
	add_child(_body)
	_body.scale = Vector3.ONE * house_scale
	var stack: Array = [_body]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null: continue
			for s in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
				if src == null or src.albedo_texture == null: continue
				var m := ShaderMaterial.new(); m.shader = SHADER
				m.set_shader_parameter("albedo", src.albedo_texture)
				mi.set_surface_override_material(s, m); _mats.append(m)
	_push_all()

func _push_all() -> void:
	for m in _mats:
		m.set_shader_parameter("roof_hue", source_roof_hue); m.set_shader_parameter("trim_hue", source_trim_hue)
		m.set_shader_parameter("roof_shift", roof_shift); m.set_shader_parameter("roof_sat", roof_sat); m.set_shader_parameter("roof_val", roof_val)
		m.set_shader_parameter("trim_shift", trim_shift); m.set_shader_parameter("trim_sat", trim_sat); m.set_shader_parameter("trim_val", trim_val)
		m.set_shader_parameter("wall_tint", wall_tint)

func _push(k: String, v: Variant) -> void:
	for m in _mats: m.set_shader_parameter(k, v)

func _set_model(v: PackedScene) -> void: model = v; _rebuild()
func _set_scale(v: float) -> void:
	house_scale = v
	if _body != null: _body.scale = Vector3.ONE * v
func _set_roof_shift(v: float) -> void: roof_shift = v; _push("roof_shift", v)
func _set_roof_sat(v: float) -> void: roof_sat = v; _push("roof_sat", v)
func _set_roof_val(v: float) -> void: roof_val = v; _push("roof_val", v)
func _set_trim_shift(v: float) -> void: trim_shift = v; _push("trim_shift", v)
func _set_trim_sat(v: float) -> void: trim_sat = v; _push("trim_sat", v)
func _set_trim_val(v: float) -> void: trim_val = v; _push("trim_val", v)
func _set_wall_tint(v: Color) -> void: wall_tint = v; _push("wall_tint", v)
func _set_source_roof_hue(v: float) -> void: source_roof_hue = v; _push("roof_hue", v)
func _set_source_trim_hue(v: float) -> void: source_trim_hue = v; _push("trim_hue", v)
