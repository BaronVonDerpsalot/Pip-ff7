@tool
extends Node3D
## The creature kit's probe sheet (side track, DECISIONS 2026-12-09): the cast as KitCreatures, with their
## variants (skins, builds, props, swirl eyes, glow levels, the Clog drained and bloated), lined up in rows
## next to Pip so they can be judged together. Each child row is a Node3D of KitCreatures; this lays them out
## left to right and names each one under its feet. Click any creature to change it in the inspector.
## Not part of the game: open scenes/creature_probe_sheet.tscn and run it (F6).

## Space between creatures, and between rows, in Pips.
@export var gap := 0.35
@export var row_gap := 0.7
@export var background := Color(0.93, 0.91, 0.86)


func _ready() -> void:
	for child in get_children(true):
		if child.has_meta("sheet_built"):
			child.queue_free()
	# Each KitCreature builds in its own _ready, before this one.
	var y := 0.0
	var widest := 0.0
	var top := 0.0
	var first := true
	for row in get_children():
		if not row is Node3D or row is Camera3D:
			continue
		var x := 0.0
		var tallest := 0.0
		for c in row.get_children():
			if not c is KitCreature:
				continue
			var kc := c as KitCreature
			var w := kc.footprint()
			x += w / 2.0
			kc.position = Vector3(x, 0, 0)
			x += w / 2.0 + gap
			tallest = maxf(tallest, kc.height * (1.0 + maxf(kc.bloat, 0.0) * 0.1) + kc.lift)
			_label(row as Node3D, kc)
		if first:
			top = tallest
			first = false
		else:
			y -= tallest + row_gap
		(row as Node3D).position = Vector3(0, y, 0)
		widest = maxf(widest, x - gap)

	var cam := Camera3D.new()
	cam.set_meta("sheet_built", true)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	# Fit the widest row and every row's height (labels included) in the window.
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	cam.size = maxf(widest + 0.4, (top - y + 0.8) * aspect)
	add_child(cam, false, Node.INTERNAL_MODE_BACK)
	cam.position = Vector3(widest / 2.0, (top + y) / 2.0 - 0.2, 20.0)
	cam.far = 60.0
	var env := WorldEnvironment.new()
	env.set_meta("sheet_built", true)
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = background
	add_child(env, false, Node.INTERNAL_MODE_BACK)


func _label(row: Node3D, kc: KitCreature) -> void:
	var label := Label3D.new()
	label.set_meta("sheet_built", true)
	label.text = kc.name
	label.font_size = 28
	label.pixel_size = 0.004
	label.position = Vector3(kc.position.x, -0.1, 2.0)
	label.modulate = Color(0.15, 0.1, 0.1)
	label.outline_size = 0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = maxf(kc.footprint() + 0.3, 0.6) / label.pixel_size
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	row.add_child(label, false, Node.INTERNAL_MODE_BACK)
