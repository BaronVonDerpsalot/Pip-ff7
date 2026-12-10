class_name Plate
extends MoveProp
## A pressure plate: pressed while a crate (or puffball) sits on its middle. Opens `opens` (a Gate) while pressed,
## or for good with `latch`.

@export var opens: NodePath
## Once pressed, it stays open.
@export var latch := true

var pressed := false


func _ready() -> void:
	super._ready()
	solid = false


func _process(delta: float) -> void:
	super._process(delta)
	var now := false
	for node in get_tree().get_nodes_in_group(&"move_props"):
		if node is Crate and contains((node as Crate).global_position):
			now = true
	if latch and pressed:
		now = true
	if now != pressed:
		pressed = now
		var gate := get_node_or_null(opens) as Gate
		if gate:
			gate.set_open(pressed)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	draw_rect(r.grow(8), Color(0.3, 0.27, 0.22))
	draw_rect(r, Color(0.45, 0.62, 0.4) if pressed else Color(0.62, 0.58, 0.5))
	draw_rect(r, Color(0.2, 0.17, 0.12), false, 4.0)
