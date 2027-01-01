class_name LanternPane
extends Node2D
## What every window is drawn with: blue glass in a wooden frame (lantern_pane.gdshader), roped at the corners when it is
## big and nailed when it is small. UIWindow and BattleWindow each keep one behind what is in them; it is a Node2D, so a
## container doesn't lay it out. The frame stands `outside()` pixels out from the window's edge, over nothing that matters.

const SHADER := preload("res://scripts/ui/lantern_pane.gdshader")
const MARGIN := 14.0
const ROPED := Vector2(620, 220)   ## a window at least this big has rope at its corners

var _mat := ShaderMaterial.new()
var _trim := Node2D.new()
var _size := Vector2.ZERO
var _hung := false


## Puts one behind everything in `window` and keeps it to the window's size.
static func behind(window: Control) -> LanternPane:
	var pane := LanternPane.new()
	window.add_child(pane, false, Node.INTERNAL_MODE_FRONT)
	window.resized.connect(func() -> void: pane.fit(window.size))
	pane.fit(window.size)
	return pane


## Hangs the window on two ropes that run up off the screen. For one near the top of it.
func hang() -> void:
	_hung = true
	_trim.queue_redraw()


## How thick the wood of a window `size` big is.
static func rail(size: Vector2) -> float:
	return clampf(minf(size.x, size.y) * 0.16, 18.0, 34.0)


## How far the frame stands out from the window's own edge.
static func outside(size: Vector2) -> float:
	return rail(size) * 0.56


func _init() -> void:
	_mat.shader = SHADER
	UIStyle.apply_window_colours(_mat)
	material = _mat
	add_child(_trim)
	_trim.draw.connect(_draw_trim)


func _ready() -> void:
	fit((get_parent() as Control).size)   # a size given before the window was in the tree


func fit(size: Vector2) -> void:
	if size == _size:
		return
	_size = size
	_mat.set_shader_parameter("extent", size + Vector2.ONE * outside(size) * 2.0)
	_mat.set_shader_parameter("rail", rail(size))
	_mat.set_shader_parameter("margin", MARGIN)
	_mat.set_shader_parameter("seed", fmod(size.x * 0.37 + size.y * 0.13, 40.0))
	var from := -Vector2.ONE * (outside(size) + MARGIN)
	position = from
	_trim.position = -from
	queue_redraw()
	_trim.queue_redraw()


func _draw() -> void:
	if _size.x > 0.0 and _size.y > 0.0:
		draw_rect(Rect2(Vector2.ZERO, _size + Vector2.ONE * (outside(_size) + MARGIN) * 2.0), Color.WHITE)


func _draw_trim() -> void:
	if _size.x <= 0.0 or _size.y <= 0.0:
		return
	var o := outside(_size)
	var half := rail(_size) * 0.5
	var from := Vector2.ONE * (half - o)
	var to := _size + Vector2.ONE * (o - half)
	var roped := _size.x >= ROPED.x and _size.y >= ROPED.y
	if _hung:
		var top := -(get_parent() as Control).global_position.y - 80.0   # still off the screen while a window drops in
		for x: float in [lerpf(from.x, to.x, 0.12), lerpf(from.x, to.x, 0.88)]:
			Rustic.cord(_trim, Vector2(x, top), Vector2(x, from.y), 6.0)
			Rustic.nail(_trim, Vector2(x, from.y), 7.0)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := Vector2(lerpf(from.x + 3.0, to.x - 3.0, c.x), lerpf(from.y, to.y, c.y))
		if roped:
			Rustic.lashing(_trim, at, Vector2(1, 1 if c.x == c.y else -1), 4)
		else:
			Rustic.nail(_trim, at, minf(half * 0.45, 7.0))
