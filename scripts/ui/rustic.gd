class_name Rustic
extends RefCounted
## Wood, rope, nails and torn paper for the map (LPR-20): the round map hangs in a barrel lid, the full map is nailed to a
## board with a signpost arm for each district. The surfaces are one shader (rustic.gdshader); the small things are drawn.

enum {BOARD, LID, ARM, PLATE, SHEET}

const SHADER := preload("res://scripts/rustic.gdshader")
const FONT := preload("res://assets/fonts/almendra/Almendra-Regular.ttf")
const INK := Color("33200f")
const CREAM := Color("fbeecb")
const ROPE := Color("cca566")


## A surface to put things on, `size` big. It keeps to its size, so give a new size with `fit`.
static func surface(shape: int, size: Vector2, planks := 1.0, seed_ := 0.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("planks", planks)
	mat.set_shader_parameter("seed", seed_)
	rect.material = mat
	fit(rect, size)
	return rect


static func fit(rect: ColorRect, size: Vector2) -> void:
	rect.size = size
	(rect.material as ShaderMaterial).set_shader_parameter("extent", size)


## An iron nail's head, seen from the front.
static func nail(on: CanvasItem, at: Vector2, r := 6.0) -> void:
	on.draw_circle(at + Vector2(1.5, 3.0), r, Color(0.08, 0.05, 0.03, 0.45), true, -1.0, true)
	on.draw_circle(at, r, INK, true, -1.0, true)
	on.draw_circle(at, r - 1.6, Color("6d6a70"), true, -1.0, true)
	on.draw_circle(at + Vector2(-r, -r) * 0.25, r * 0.36, Color("b9b6bb"), true, -1.0, true)


## A length of cord from `a` to `b`.
static func cord(on: CanvasItem, a: Vector2, b: Vector2, wide := 5.0) -> void:
	on.draw_line(a, b, INK, wide + 3.0, true)
	on.draw_line(a, b, ROPE, wide, true)
	var way := (b - a).normalized()
	var across := way.orthogonal() * wide * 0.45
	var n := int(a.distance_to(b) / 5.0)
	for i in n:
		var p := a + way * (i + 0.5) * 5.0
		on.draw_line(p - across - way * 1.5, p + across + way * 1.5, Color(INK, 0.55), 1.3, true)


## Cord wound round a corner of the board: `at` its middle, `lean` the way it runs.
static func lashing(on: CanvasItem, at: Vector2, lean: Vector2, turns := 5) -> void:
	var way := lean.normalized()
	for i in turns:
		var p := at + way.orthogonal() * (i - (turns - 1) * 0.5) * 8.0
		cord(on, p - way * 34.0, p + way * 34.0, 5.0)


## A sprig of three leaves.
static func sprig(on: CanvasItem, at: Vector2, turn := 0.0, s := 1.0) -> void:
	for k: float in [-0.75, 0.0, 0.75]:
		var way := Vector2.UP.rotated(turn + k)
		var side := way.orthogonal()
		var long := (24.0 if k == 0.0 else 19.0) * s
		var leaf := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			leaf.append(at + way * long * t + side * sin(t * PI) * 6.0 * s)
		for i in range(7, 0, -1):
			var t := i / 8.0
			leaf.append(at + way * long * t - side * sin(t * PI) * 6.0 * s)
		on.draw_colored_polygon(leaf, Color("7f9e45") if k == 0.0 else Color("5f8238"))
		leaf.append(leaf[0])
		on.draw_polyline(leaf, INK, 1.8, true)
		on.draw_line(at, at + way * long * 0.75, Color(INK, 0.6), 1.2, true)
