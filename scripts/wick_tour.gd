extends Node
## TEMPORARY (THE-161): walks through the built Wickwater scenes in one go. Leaving a screen to the right or over the top
## opens the next one, to the left or down opens the previous. Pip arrives at the walkable spot nearest the way he came in.
## Run scenes/wick_tour.tscn. Delete it once the board's exits join the scenes.
const SLUGS: Array[String] = ["bandstand_green", "dumpling_stand", "festival_way", "hall_square", "lantern_avenue",
	"market_square", "organ_courtyard", "stair_alley", "toads_gate", "treaty_stone"]
const VIEW := Vector2(1920, 1080)
const EDGE := 60.0  # within this of the right or top edge: next; of the left or bottom edge: previous
const MARGIN := 110.0  # Pip arrives at least this far inside, so he doesn't walk straight back out
var _index := 0
var _screen: Node = null
var _pip: Node2D = null
var _cool := 0.0
var _label: Label


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 16)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	await _load(0, true)


func _load(i: int, forward: bool) -> void:
	_index = i
	if _screen != null:
		_screen.queue_free()
		await get_tree().process_frame
	var packed := load("res://scenes/screens/wick/%s.tscn" % SLUGS[i]) as PackedScene
	_screen = packed.instantiate()
	add_child(_screen)
	_pip = _screen.get_node("World/Pip")
	await get_tree().process_frame
	# forward: came in over the left or bottom edge; backward: over the right or top edge
	var target := Vector2(0, VIEW.y) if forward else Vector2(VIEW.x, 0)
	var best := Vector2(VIEW.x * 0.5, VIEW.y * 0.7)
	var best_d := INF
	var y := MARGIN
	while y < VIEW.y - MARGIN:
		var x := MARGIN
		while x < VIEW.x - MARGIN:
			var p := Vector2(x, y)
			if _screen.is_walkable(p) and p.distance_to(target) < best_d:
				best_d = p.distance_to(target)
				best = p
			x += 20.0
		y += 20.0
	_pip.arrive_at(best, Vector2.RIGHT if forward else Vector2.LEFT)
	_cool = 0.6
	_label.text = "Wickwater tour %d/%d: %s   (right or up: next, left or down: back)" % [i + 1, SLUGS.size(), SLUGS[i].replace("_", " ")]


func _physics_process(delta: float) -> void:
	if _pip == null or not is_instance_valid(_pip):
		return
	_cool -= delta
	if _cool > 0.0:
		return
	var p := _pip.position
	if (p.x > VIEW.x - EDGE or p.y < EDGE) and _index < SLUGS.size() - 1:
		_pip = null
		await _load(_index + 1, true)
	elif (p.x < EDGE or p.y > VIEW.y - EDGE) and _index > 0:
		_pip = null
		await _load(_index - 1, false)
