class_name LitArm
extends Control
## The mark on the picked row of a menu: a lit signpost arm with the pointing glove (UICursor) at its left end. Lay it over
## the row, after everything that is in it: words underneath show through in dark ink. Its size is the arm's.

const SHADER := preload("res://scripts/ui/lit_arm.gdshader")
const MARGIN := 18.0

var flash := 0.0:
	set(value):
		if value != flash:
			flash = value
			_mat.set_shader_parameter("flash", value)
var hand := UICursor.new()

var _mat := ShaderMaterial.new()
var _copy := BackBufferCopy.new()
var _wood := Node2D.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = SHADER
	_mat.set_shader_parameter("margin", MARGIN)
	_wood.material = _mat
	_wood.position = -Vector2.ONE * MARGIN
	_wood.draw.connect(func() -> void: _wood.draw_rect(Rect2(Vector2.ZERO, size + Vector2.ONE * MARGIN * 2.0), Color.WHITE))
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT   # RECT would need the rect in screen pixels at every window size
	add_child(_copy)
	add_child(_wood)
	hand.clicks = false
	add_child(hand)
	resized.connect(_fit)


func _fit() -> void:
	_mat.set_shader_parameter("extent", size)
	_wood.queue_redraw()
	hand.position = Vector2(-20.0, size.y * 0.5 - hand.size.y * 0.5)


## Lays it over `row`, given in the same space as this node's parent. `picture` in it, if any, isn't turned to ink.
func lay(row: Rect2, picture := Rect2()) -> void:
	var at := picture.position - row.position if picture.has_area() else Vector2.ZERO
	_mat.set_shader_parameter("keep", Vector4(at.x, at.y, picture.size.x, picture.size.y))
	position = row.position
	size = row.size
