extends Control
## A list of every bulk screen (tools/screens/build_bulk.py writes scenes/screens/index.tscn). Run it with F6 and
## pick a screen to walk it; proposals the user hasn't signed off are marked. Esc on a bulk screen comes back here.

@export var screens: PackedStringArray = []


func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var first: Button = null
	for id in screens:
		var path := "res://scenes/screens/%s.tscn" % id
		var b := Button.new()
		b.text = id + ("  (proposal)" if _is_proposal(path) else "")
		b.custom_minimum_size = Vector2(460, 44)
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(path))
		grid.add_child(b)
		if first == null:
			first = b
	if first:
		first.grab_focus()


func _is_proposal(path: String) -> bool:
	var state := (load(path) as PackedScene).get_state()
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == &"metadata/proposal":
			return state.get_node_property_value(0, i)
	return false
