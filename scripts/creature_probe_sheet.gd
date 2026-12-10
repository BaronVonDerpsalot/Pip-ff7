@tool
extends Node3D
## The creature kit's probe sheet (side track, DECISIONS 2026-12-09): the cast as KitCreatures, with their
## variants (skins, builds, props, swirl eyes, glow levels, the Clog drained and bloated), lined up in rows
## next to Pip so they can be judged together. Each child row is a Node3D of KitCreatures; this lays them out
## left to right and names each one under its feet. Click any creature to change it in the inspector.
## Not part of the game: open scenes/creature_probe_sheet.tscn and run it (F6).
## Running, the view can get close: the mouse wheel (or + and -) zooms in on the pointer, dragging with the right or
## middle button (or the move keys or stick) pans, a left click on a creature fills the view with it, and R or a
## click on the background shows the whole sheet again.

## Space between creatures, and between rows, in Pips.
@export var gap := 0.35
@export var row_gap := 0.7
@export var background := Color(0.93, 0.91, 0.86)

## Closest the view gets, as the width it shows, in Pips.
const MIN_VIEW := 0.4
## How much one wheel notch (or + / -) zooms.
const ZOOM_STEP := 1.2
## Panning speed with the move keys or stick, in view widths a second.
const PAN_SPEED := 0.6

var _cam: Camera3D
var _home_size := 1.0
var _home_pos := Vector3.ZERO
var _dragging := false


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
	_cam = cam
	_home_size = cam.size
	_home_pos = cam.position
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


# --- Looking closer (running only) ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _cam == null:
		return
	var pan := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	if pan != Vector2.ZERO:
		_cam.position += Vector3(pan.x, pan.y, 0.0) * _cam.size * PAN_SPEED * delta


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _cam == null:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_at(mb.position, 1.0 / ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_at(mb.position, ZOOM_STEP)
			MOUSE_BUTTON_LEFT:
				var kc := _creature_at(mb.position)
				if kc:
					_focus(kc)
				else:
					_reset()
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE):
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		var view := get_viewport().get_visible_rect().size
		var per_pixel := _cam.size / maxf(view.x, 1.0)
		_cam.position += Vector3(-event.relative.x, event.relative.y, 0.0) * per_pixel
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				_zoom_at(get_viewport().get_visible_rect().size / 2.0, 1.0 / ZOOM_STEP)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom_at(get_viewport().get_visible_rect().size / 2.0, ZOOM_STEP)
			KEY_R, KEY_HOME:
				_reset()


## Zooms by `factor` (under 1 is closer), keeping the point under `at` (a screen position) where it is.
func _zoom_at(at: Vector2, factor: float) -> void:
	var before := _cam.project_position(at, _cam.position.z)
	_cam.size = clampf(_cam.size * factor, MIN_VIEW, _home_size * 1.5)
	var after := _cam.project_position(at, _cam.position.z)
	_cam.position += Vector3(before.x - after.x, before.y - after.y, 0.0)


## The creature nearest the point clicked, if the click is on or close to one.
func _creature_at(at: Vector2) -> KitCreature:
	var p := _cam.project_position(at, _cam.position.z)
	var best: KitCreature = null
	var best_d := INF
	for node in find_children("*", "", true, false):
		if not node is KitCreature:
			continue
		var kc := node as KitCreature
		var mid := kc.global_position + Vector3(0.0, kc.height / 2.0, 0.0)
		var reach := maxf(kc.footprint(), kc.height) * 0.6
		var d := Vector2(p.x - mid.x, p.y - mid.y).length()
		if d < reach and d < best_d:
			best = kc
			best_d = d
	return best


## Fills the view with one creature (and a little room round it for its props and label).
func _focus(kc: KitCreature) -> void:
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	_cam.size = clampf(maxf(kc.footprint() * 1.6, kc.height * 1.4 * aspect), MIN_VIEW, _home_size)
	var mid := kc.global_position + Vector3(0.0, kc.height / 2.0 - 0.05, 0.0)
	_cam.position = Vector3(mid.x, mid.y, _cam.position.z)


func _reset() -> void:
	_cam.size = _home_size
	_cam.position = _home_pos
