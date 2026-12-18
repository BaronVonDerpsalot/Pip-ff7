@tool
extends Node3D
## The villager variant kit's lineup sheet (side track, 2026-12-18): `per_row` seeded villagers of each listed
## species, side by side, each captioned with its seed, body type and wardrobe. Run it (F6) or change the exports in
## the inspector. See scripts/kit_variants.gd.

@export var species: PackedStringArray = ["frog", "badger", "rabbit", "goat"]
@export var per_row := 6
@export var first_seed := 1
## Chance of one or two small quirks on each villager.
@export_range(0.0, 1.0, 0.05) var strange_share := 0.5
@export var gap := 0.3
@export var row_gap := 1.0
@export var background := Color(0.93, 0.91, 0.86)


func _ready() -> void:
	for child in get_children(true):
		if child.has_meta("sheet_built"):
			child.queue_free()
	var y := 0.0
	var widest := 0.0
	var top := 0.0
	for r in species.size():
		var x := 0.0
		var tallest := 0.0
		for v in KitVariants.roll_many(species[r], per_row, first_seed, strange_share):
			var kc := KitVariants.make(species[r], v["seed"], strange_share)
			kc.set_meta("sheet_built", true)
			add_child(kc, false, Node.INTERNAL_MODE_BACK)
			var w := maxf(kc.footprint(), 0.95)
			x += w / 2.0
			kc.position = Vector3(x, y, 0)
			x += w / 2.0 + gap
			tallest = maxf(tallest, kc.height * 1.3)
			_label(kc.position, w, KitVariants.caption(v))
		if r == 0:
			top = tallest
		widest = maxf(widest, x - gap)
		y -= tallest + row_gap

	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	var cam := Camera3D.new()
	cam.set_meta("sheet_built", true)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	var total_h := top - y + 0.4
	cam.size = maxf(widest + 0.4, total_h * aspect)
	add_child(cam, false, Node.INTERNAL_MODE_BACK)
	cam.position = Vector3(widest / 2.0, (top + y) / 2.0 - 0.3, 20.0)
	cam.far = 60.0
	var env := WorldEnvironment.new()
	env.set_meta("sheet_built", true)
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = background
	add_child(env, false, Node.INTERNAL_MODE_BACK)


func _label(at: Vector3, w: float, text: String) -> void:
	var label := Label3D.new()
	label.set_meta("sheet_built", true)
	label.text = text
	label.font_size = 26
	label.pixel_size = 0.004
	label.position = at + Vector3(0, -0.1, 2.0)
	label.modulate = Color(0.15, 0.1, 0.1)
	label.outline_size = 0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = (w + gap) / label.pixel_size
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(label, false, Node.INTERNAL_MODE_BACK)
