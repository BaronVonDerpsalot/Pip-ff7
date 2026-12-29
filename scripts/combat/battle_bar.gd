class_name BattleBar
extends Control
## A thin FF7-style gauge: HP, GP, the Limit bar and the time (ATB) gauge. `fraction` is where it's going; the
## bar slides there so a hit reads. Full bars can pulse (the Limit and time gauges, when they're ready).

var fraction := 1.0:
	set(v):
		fraction = clampf(v, 0.0, 1.0)
## What it shows now. Set `snap` to jump instead of slide (the time gauge, which moves every frame anyway).
var shown := 1.0
var snap := false
var fill := Color(0.45, 0.8, 1.0)
var fill_end := Color(0.2, 0.45, 0.95)
## Pulses between fill and white while full.
var pulse_when_full := false
var _t := 0.0


static func make(parent: Node, at: Vector2, width: float, from: Color, to: Color, height := 12.0) -> BattleBar:
	var bar := BattleBar.new()
	bar.position = at
	bar.size = Vector2(width, height)
	bar.fill = from
	bar.fill_end = to
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	return bar


func _process(delta: float) -> void:
	_t += delta
	shown = fraction if snap else move_toward(shown, fraction, 0.9 * delta)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r.grow(4.0), Color("b07a45"))
	draw_rect(r.grow(2.5), Rustic.INK)
	draw_rect(r, Color(0.05, 0.05, 0.12))
	if shown <= 0.0:
		return
	var w := size.x * shown
	var a := fill
	var b := fill_end
	if pulse_when_full and shown >= 1.0:
		var k := 0.5 + 0.5 * sin(_t * 9.0)
		a = a.lerp(Color.WHITE, k * 0.7)
		b = b.lerp(Color.WHITE, k * 0.7)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]),
			PackedColorArray([a, b, b, a]))
	draw_rect(Rect2(0, 0, w, size.y * 0.35), Color(1, 1, 1, 0.25))
