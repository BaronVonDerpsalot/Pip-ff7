extends Node2D
## Fading footprints (Later: Look and polish). Pip leaves small paw prints on mud as he walks, which fade
## after a while. Drawn between the painting and the characters, so hide-Pip shapes cover prints behind
## banks as they cover him. Prints are only stamped where the painting under his feet is mud-coloured, not
## grass. A trial: off when the screen loads (`enabled`), F4 turns it on and off.

@export var enabled := false:
	set(value):
		enabled = value
		if not enabled:
			_prints.clear()
			queue_redraw()
## Seconds a print takes to fade away completely (it holds full strength for the first third).
@export var fade_time := 9.0
## Distance between prints, in Pip heights.
@export var stride := 0.17
## How dark a print is at first (0..1), and how far apart his left and right feet are, in Pip heights.
@export_range(0.0, 1.0) var strength := 0.5
@export var feet_apart := 0.11
## Colour pressed into the mud: a print is the ground under it, darkened towards this.
@export var mud_colour := Color(0.22, 0.13, 0.07)
## Most prints kept at once; the oldest go first.
@export var max_prints := 160

const TOGGLE := &"debug_look_footprints"

## Each print: position, heading (radians), size (Pip's height there), age, which foot, how dark.
var _prints: Array[Dictionary] = []
var _screen: Screen
var _pip: Pip
var _painting: Image
var _last := Vector2.INF
var _left := false


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_F4)
	_screen = get_parent() as Screen
	if _screen != null:
		var bg := _screen.get_node_or_null("Background") as Sprite2D
		if bg != null and bg.texture != null:
			_painting = bg.texture.get_image()
			if _painting != null and _painting.is_compressed():
				_painting.decompress()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		enabled = not enabled
		LookTrial.announce(self, "Footprints: " + ("on" if enabled else "off"))


func _process(delta: float) -> void:
	if _pip == null and _screen != null:
		_pip = _screen.get_node_or_null("World/Pip") as Pip  # the screen's own `pip` is set after this node's _ready
	if not enabled or _pip == null:
		return
	for p in _prints:
		p.age += delta
	while not _prints.is_empty() and _prints[0].age > fade_time:
		_prints.pop_front()
	var feet := to_local(_pip.global_position)
	var height := _screen.height_at(_pip.global_position.y)
	if _last == Vector2.INF:
		_last = feet
	var moved := feet - _last
	# Up and down the screen is foreshortened, so a step up the screen covers less of it.
	var ground := Vector2(moved.x, moved.y / _pip.vertical_factor)
	if _pip.gait == "idle" or ground.length() < height * stride:
		if _pip.gait == "idle":
			_last = feet
		queue_redraw()
		return
	_last = feet
	var dir := ground.normalized()
	var side := Vector2(-dir.y, dir.x) * (1.0 if _left else -1.0)
	var at := feet + Vector2(side.x, side.y * _pip.vertical_factor) * height * feet_apart * 0.5
	var mud := _mud_at(at)
	if mud > 0.0:
		_prints.append({"at": at, "dir": dir.angle(), "size": height, "age": 0.0, "left": _left,
				"dark": strength * mud * (1.25 if _pip.gait == "run" else 1.0)})
		if _prints.size() > max_prints:
			_prints.pop_front()
	_left = not _left
	queue_redraw()


## 0 on grass or water, up to 1 on bare brown mud, from the painting's colour there.
func _mud_at(p: Vector2) -> float:
	if _painting == null:
		return 1.0
	var x := clampi(int(p.x), 0, _painting.get_width() - 1)
	var y := clampi(int(p.y), 0, _painting.get_height() - 1)
	var c := _painting.get_pixel(x, y)
	# Mud is warm (red over green over blue); grass is green over red, water blue.
	var warm := c.r - c.g * 0.92
	var not_blue := c.r - c.b
	return clampf(warm * 12.0, 0.0, 1.0) * clampf(not_blue * 5.0, 0.0, 1.0)


func _draw() -> void:
	for p in _prints:
		var life: float = 1.0 - smoothstep(fade_time * 0.33, fade_time, p.age)
		var a: float = p.dark * life
		if a <= 0.01:
			continue
		var col := Color(mud_colour, a)
		var s: float = p.size
		# A paw seen from above, laid flat on the ground: the pad, then three toes in an arc ahead of it.
		var fwd := Vector2.from_angle(p.dir)
		var across := Vector2(-fwd.y, fwd.x)
		_blob(p.at, Vector2.ZERO, s * 0.05, s * 0.04, fwd, col)
		for t in [-1.0, 0.0, 1.0]:
			var toe: Vector2 = fwd * s * (0.075 - absf(t) * 0.014) + across * s * 0.045 * t
			_blob(p.at, toe, s * 0.019, s * 0.017, fwd, col)


## An oval `along` long and `wide` across, pointing along `fwd`, at `local` from the print's centre. Shapes are
## worked out on the ground, then squashed up and down by the view's tilt.
func _blob(centre: Vector2, local: Vector2, along: float, wide: float, fwd: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	var across := Vector2(-fwd.y, fwd.x)
	for i in 14:
		var a := TAU * i / 14.0
		var g := local + fwd * cos(a) * along + across * sin(a) * wide
		pts.append(centre + Vector2(g.x, g.y * GROUND_TILT))
	draw_colored_polygon(pts, col)


## How much the ground is squashed up and down on screen.
const GROUND_TILT := 0.45
