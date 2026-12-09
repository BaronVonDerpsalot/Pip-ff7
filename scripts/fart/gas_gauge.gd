class_name GasGauge
extends Control
## A gas meter on screen: a rounded tube of murky green that bubbles, with notches where a toot, a blast and a
## mega become affordable, and a paler stretch showing what the fart being charged will cost. Shows any
## GasMeter, so a fight's menu can use it for Pip's gas too.

@export var meter: GasMeter:
	set(value):
		if meter != null and meter.gas_changed.is_connected(_on_changed):
			meter.gas_changed.disconnect(_on_changed)
		meter = value
		if meter != null:
			meter.gas_changed.connect(_on_changed)
			_shown = meter.gas
		queue_redraw()
## Gas the fart being charged will take, shown as a paler stretch at the top of the fill (0 = none).
var preview_cost := 0.0:
	set(value):
		preview_cost = value
		queue_redraw()
## Flashes red for a moment (a fart refused for want of gas).
var _dry_flash := 0.0
var _shown := 0.0
var _t := 0.0

const FILL := Color(0.55, 0.72, 0.3)
const FILL_DARK := Color(0.33, 0.46, 0.18)
const TUBE := Color(0.17, 0.18, 0.13)
const RIM := Color(0.96, 0.93, 0.8, 0.95)


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(330, 46)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func flash_dry() -> void:
	_dry_flash = 1.0


func _on_changed(_gas: float, _capacity: float) -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if meter != null:
		_shown = lerpf(_shown, meter.gas, 1.0 - exp(-10.0 * delta))
	_dry_flash = maxf(_dry_flash - delta * 2.5, 0.0)
	queue_redraw()


func _draw() -> void:
	if meter == null:
		return
	var label_w := 74.0
	var font := get_theme_default_font()
	draw_string_outline(font, Vector2(0, size.y * 0.72), "GAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(0, size.y * 0.72), "GAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, RIM)
	var tube := Rect2(label_w, size.y * 0.18, size.x - label_w, size.y * 0.64)
	_capsule(tube.grow(4.0), Color(0.04, 0.04, 0.03))
	_capsule(tube.grow(2.0), RIM.lerp(Color(1, 0.3, 0.2), _dry_flash))
	_capsule(tube, TUBE)
	var share := clampf(_shown / meter.capacity, 0.0, 1.0)
	var inner := tube.grow(-3.0)
	if share > 0.01:
		var fill := Rect2(inner.position, Vector2(maxf(inner.size.x * share, inner.size.y), inner.size.y))
		_capsule(fill, FILL_DARK)
		_capsule(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.62)), FILL, fill.size.y * 0.5)
		# What the fart being charged will take: a pale stretch at the top end.
		if preview_cost > 0.0:
			var w := inner.size.x * minf(preview_cost, _shown) / meter.capacity
			var from := fill.end.x - w
			draw_rect(Rect2(Vector2(from, inner.position.y + 2), Vector2(w, inner.size.y - 4)), Color(1, 1, 0.85, 0.45))
		# Bubbles rising and popping in the fill.
		for i in 7:
			var phase := fmod(_t * (0.5 + 0.13 * i) + i * 0.37, 1.0)
			var bx := inner.position.x + fmod(i * 47.0 + _t * 9.0, maxf(fill.size.x - 10.0, 1.0)) + 5.0
			var by := inner.end.y - phase * inner.size.y
			draw_circle(Vector2(bx, by), 2.0 + 2.0 * (1.0 - phase), Color(0.85, 0.95, 0.6, 0.55 * (1.0 - phase)))
	# Notches where each fart becomes affordable.
	for level: int in [FartMoves.Level.TOOT, FartMoves.Level.BLAST, FartMoves.Level.MEGA]:
		var x := inner.position.x + inner.size.x * FartMoves.cost(level) / meter.capacity
		var c := FartMoves.colour(level)
		draw_line(Vector2(x, tube.position.y - 6), Vector2(x, tube.position.y + 6), c, 3.0)
		draw_line(Vector2(x, tube.end.y - 6), Vector2(x, tube.end.y + 6), c, 3.0)


## A rounded bar, drawn in one go so a see-through colour stays even.
func _capsule(rect: Rect2, colour: Color, radius := -1.0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(int(radius if radius >= 0.0 else minf(rect.size.y, rect.size.x) * 0.5))
	box.anti_aliasing = true
	draw_style_box(box, rect)
