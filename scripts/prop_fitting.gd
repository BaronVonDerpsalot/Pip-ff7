@tool
extends Node3D
## Prop fitting bench (creature kit side track): pick a creature type and a prop, nudge it with the sliders in
## the Inspector, and the creature wears it as you change them (the smaller creature beside it is a different
## build of the same body, to show the fit holds on variants). "Save fit" stores the offset, turn and size for that
## creature + prop in assets/creatures/prop_fits.json, and every variant of that creature, in any scene, wears the
## prop that way from then on (KitFit.creature_fit). Commit the json file to keep it.
## Open scenes/prop_fitting.tscn; it works in the editor viewport, no need to run it.

const DIR := "res://assets/creatures/"

## The creature type to fit (a folder in assets/creatures/).
@export var creature := "frog":
	set(v):
		creature = v
		_load_saved()
		_rebuild()
## The prop to fit.
@export var prop := "boater_hat":
	set(v):
		prop = v
		_load_saved()
		_rebuild()
## Moves it from where it fits, in creature heights: x to the creature's left, y up, z out in front.
@export var offset := Vector3.ZERO:
	set(v):
		offset = v
		_preview()
## Turns it, in degrees, round the creature's own axes.
@export var turn := Vector3.ZERO:
	set(v):
		turn = v
		_preview()
## Grows or shrinks it (1 = as it fits now).
@export_range(0.2, 3.0, 0.01) var size := 1.0:
	set(v):
		size = v
		_preview()
## Stores this fit for the creature + prop in prop_fits.json.
@export_tool_button("Save fit", "Save") var _save_btn := _save
## Throws away the saved fit for this creature + prop (back to the plain fit).
@export_tool_button("Clear saved fit", "Remove") var _clear_btn := _clear
## Reads the saved fit back into the sliders.
@export_tool_button("Reload saved", "Reload") var _reload_btn := _reload
## Shows what is saved for every prop on this creature, in the Output panel.
@export_tool_button("Print saved fits", "Script") var _print_btn := _print

var _main: KitCreature
var _variant: KitCreature
var _ready_done := false


func _ready() -> void:
	for c in get_children():
		if c.has_meta("bench_built"):
			c.queue_free()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 20, 0)
	_add(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.82, 0.86, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	env.environment = e
	_add(env)
	var cam := Camera3D.new()
	cam.fov = 30
	_add(cam)
	cam.look_at_from_position(Vector3(0.45, 0.9, 4.6), Vector3(0.45, 0.75, 0.0))
	_ready_done = true
	_load_saved()
	_rebuild()


func _add(n: Node) -> void:
	n.set_meta("bench_built", true)
	add_child(n)


func _load_saved() -> void:
	var f := KitFit.creature_fit(creature, prop) if _ready_done else {}
	KitFit.preview = {}
	if f.is_empty():
		offset = Vector3.ZERO
		turn = Vector3.ZERO
		size = 1.0
	else:
		offset = f["offset"]
		turn = f["turn"]
		size = f["size"]


func _rebuild() -> void:
	if not _ready_done:
		return
	for k in [_main, _variant]:
		if is_instance_valid(k):
			k.queue_free()
	# Set the live preview first: assigning props after add_child would queue a second build in the same frame as
	# the one _ready just did, freeing materials that haven't been drawn yet (Compatibility renderer: "Parameter
	# 'material' is null", seen as a test_scenes failure).
	KitFit.preview = {"creature": creature, "prop": prop, "fit": _fit()}
	_main = KitCreature.new()
	_main.creature = creature
	_main.height = 1.5
	_main.props = _props()
	_main.position = Vector3(-0.25, 0, 0)
	_add(_main)
	# The same body, built differently: shorter, wider and bigger-headed.
	_variant = KitCreature.new()
	_variant.creature = creature
	_variant.height = 0.85
	_variant.width = 1.25
	_variant.head = 1.25
	_variant.props = _props()
	_variant.position = Vector3(1.2, 0, 0)
	_add(_variant)


func _props() -> Array[KitProp]:
	var p := KitProp.new()
	p.prop = prop
	return [p] as Array[KitProp]


func _fit() -> Dictionary:
	return {"offset": offset, "turn": turn, "size": size}


## Shows the unsaved sliders on both creatures.
func _preview() -> void:
	if not _ready_done:
		return
	KitFit.preview = {"creature": creature, "prop": prop, "fit": _fit()}
	for k in [_main, _variant]:
		if is_instance_valid(k):
			k.props = _props()


func _save() -> void:
	var is_plain := offset == Vector3.ZERO and turn == Vector3.ZERO and is_equal_approx(size, 1.0)
	KitFit.save_fit(creature, prop, {} if is_plain else _fit())
	print("Saved fit: %s + %s %s" % [creature, prop, "(none: back to the plain fit)" if is_plain else str(_fit())])


func _clear() -> void:
	KitFit.save_fit(creature, prop, {})
	_load_saved()
	_rebuild()
	print("Cleared fit: %s + %s" % [creature, prop])


func _reload() -> void:
	KitFit.reload_table()
	_load_saved()
	_rebuild()


func _print() -> void:
	KitFit.reload_table()
	print("Saved fits for %s:" % creature)
	for pr in DirAccess.get_files_at(DIR + "props"):
		if pr.ends_with(".glb"):
			var f := KitFit.creature_fit(creature, pr.get_basename())
			if not f.is_empty():
				print("  %s: %s" % [pr.get_basename(), f])


func _exit_tree() -> void:
	KitFit.preview = {}


func _validate_property(property: Dictionary) -> void:
	if property.name == "creature":
		var names: PackedStringArray = []
		for dir in DirAccess.get_directories_at(DIR):
			if dir != "props" and not dir.begins_with("_") and dir != "palettes":
				names.append(dir)
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(names)
	elif property.name == "prop":
		var names: PackedStringArray = []
		for file in DirAccess.get_files_at(DIR + "props"):
			if file.ends_with(".glb"):
				names.append(file.get_basename())
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(names)
