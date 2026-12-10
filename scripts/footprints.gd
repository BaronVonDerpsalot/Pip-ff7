extends Node2D
## Fading footprints (Later: Look and polish). Pip leaves small paw prints as he walks, which fade after a
## while. Drawn between the painting and the characters, so hide-Pip shapes cover prints behind banks as they
## cover him. Prints are only left on soft ground: mud takes a dark pressed print, grass a faint flattened
## one that springs back sooner, and water, stone, planks and roots take none. Which is which is decided
## automatically from the painting's colour under his feet, or from `ground_map` where a screen has one.
## With `squelch` on, mud prints are raised and wet: a lifted rim catching the light and a glint of water
## pooling in them.
## A trial: off when the screen loads (`enabled`). F4 steps through off, on, and on with squelchy mud.

@export var enabled := false:
	set(value):
		enabled = value
		if not enabled:
			_prints.clear()
			queue_redraw()
## Raised, wet prints in mud instead of flat pressed ones.
@export var squelch := false
## Seconds a print takes to fade away completely (it holds full strength for the first third).
@export var fade_time := 9.0
## Distance between prints, in Pip heights.
@export var stride := 0.17
## How dark a print is at first (0..1), and how far apart his left and right feet are, in Pip heights.
@export_range(0.0, 1.0) var strength := 0.5
@export var feet_apart := 0.11
## Colour pressed into the mud: a print is the ground under it, darkened towards this.
@export var mud_colour := Color(0.22, 0.13, 0.07)
## Grass: the colour of trodden blades (paler, as their flattened sides catch the light), how strong a grass
## print is next to a mud one (busy grass hides a faint one), and how much sooner it fades (it springs back).
@export var grass_colour := Color(0.86, 0.88, 0.56)
@export_range(0.0, 2.0) var grass_strength := 1.4
@export_range(0.1, 1.0) var grass_fade := 0.5
## Squelch: the lifted rim's colour (wet mud catching the light), and the glint of water in the print.
@export var rim_colour := Color(0.8, 0.68, 0.52)
@export var wet_colour := Color(0.85, 0.9, 0.95)
## Most prints kept at once; the oldest go first.
@export var max_prints := 160
## Optional: which ground is soft, painted per screen (red = mud, green = grass, black = hard). Leave empty to
## decide from the painting's colour. Same size as the painting.
@export var ground_map: Texture2D

const TOGGLE := &"debug_look_footprints"

## Each print: position, heading (radians), size (Pip's height there), age, which foot, how dark, and whether
## it's in mud (else grass).
var _prints: Array[Dictionary] = []
var _screen: Screen
var _pip: Pip
var _painting: Image
var _ground: Image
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
	if ground_map != null:
		_ground = ground_map.get_image()
		if _ground != null and _ground.is_compressed():
			_ground.decompress()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		# off -> on -> on, squelchy mud -> off
		if not enabled:
			enabled = true
			squelch = false
		elif not squelch:
			squelch = true
		else:
			enabled = false
			squelch = false
		LookTrial.announce(self, "Footprints: " + ("off" if not enabled else "on, squelchy mud" if squelch else "on"))


func _process(delta: float) -> void:
	if _pip == null and _screen != null:
		_pip = _screen.get_node_or_null("World/Pip") as Pip  # the screen's own `pip` is set after this node's _ready
	if not enabled or _pip == null:
		return
	for p in _prints:
		p.age += delta
	_prints = _prints.filter(func(p: Dictionary) -> bool: return p.age < _fade_of(p))
	var feet := to_local(_pip.global_position)
	var height := _screen.height_at(_pip.global_position.y)
	if _last == Vector2.INF:
		_last = feet
	var moved := feet - _last
	# Up and down the screen is foreshortened, so a step up the screen covers less of it.
	var on_ground := Vector2(moved.x, moved.y / _pip.vertical_factor)
	if _pip.gait == "idle" or on_ground.length() < height * stride:
		if _pip.gait == "idle":
			_last = feet
		queue_redraw()
		return
	_last = feet
	var dir := on_ground.normalized()
	var side := Vector2(-dir.y, dir.x) * (1.0 if _left else -1.0)
	var at := feet + Vector2(side.x, side.y * _pip.vertical_factor) * height * feet_apart * 0.5
	var ground := _ground_at(at)
	var soft := maxf(ground.x, ground.y)
	if soft > 0.0:
		var in_mud := ground.x >= ground.y
		_prints.append({"at": at, "dir": dir.angle(), "size": height, "age": 0.0, "left": _left, "mud": in_mud,
				"dark": strength * soft * (1.0 if in_mud else grass_strength) * (1.25 if _pip.gait == "run" else 1.0)})
		if _prints.size() > max_prints:
			_prints.pop_front()
	_left = not _left
	queue_redraw()


## How soft the ground is at p: x for mud, y for grass, each 0..1; (0, 0) is hard ground or water.
func _ground_at(p: Vector2) -> Vector2:
	if _ground != null:
		var g := _ground.get_pixel(clampi(int(p.x), 0, _ground.get_width() - 1), clampi(int(p.y), 0, _ground.get_height() - 1))
		return Vector2(g.r, g.g)
	if _painting == null:
		return Vector2(1.0, 0.0)
	# A few spots round his foot, so one stray blade on the path or pebble in the grass doesn't decide it.
	var total := Vector2.ZERO
	for o: Vector2 in SAMPLES:
		total += _ground_colour(_painting.get_pixel(clampi(int(p.x + o.x), 0, _painting.get_width() - 1),
				clampi(int(p.y + o.y), 0, _painting.get_height() - 1)))
	return total / SAMPLES.size()


## Where round his foot the painting is read, in pixels.
const SAMPLES: Array[Vector2] = [Vector2.ZERO, Vector2(-7, 0), Vector2(7, 0), Vector2(0, -4), Vector2(0, 4)]


## Mud or grass from one colour. Mud is warm (red over green over blue) and not too dark (dark warm is tree
## roots and bark); grass is green over red and blue; water is blue, stone and planks grey.
static func _ground_colour(c: Color) -> Vector2:
	var warm := c.r - c.g * 0.92
	var not_blue := c.r - c.b
	var mud := clampf(warm * 12.0, 0.0, 1.0) * clampf(not_blue * 5.0, 0.0, 1.0) * smoothstep(0.22, 0.34, c.v)
	var green := minf(c.g - c.r, c.g - c.b)
	var grass := clampf(green * 10.0, 0.0, 1.0) * smoothstep(0.12, 0.2, c.s) * smoothstep(0.1, 0.2, c.v)
	return Vector2(mud, grass)


func _fade_of(p: Dictionary) -> float:
	return fade_time if p.mud else fade_time * grass_fade


func _draw() -> void:
	for p in _prints:
		var fade := _fade_of(p)
		var life: float = 1.0 - smoothstep(fade * 0.33, fade, p.age)
		var a: float = p.dark * life
		if a <= 0.01:
			continue
		var s: float = p.size
		var fwd := Vector2.from_angle(p.dir)
		var wet: bool = p.mud and squelch
		if wet:
			# The mud pushed up round the print, lit from above: a rim just higher on the screen than the hole.
			_paw(p.at + Vector2(0, -s * 0.018), fwd, s, 1.35, Color(rim_colour, minf(a * 1.4, 1.0)))
		_paw(p.at, fwd, s, 1.0 if p.mud else 1.2, Color(mud_colour if p.mud else grass_colour, a * (1.15 if wet else 1.0)))
		if wet:
			# Water pooling in the pad, catching the sky.
			_blob(p.at + Vector2(0, s * 0.006), Vector2.ZERO, s * 0.024, s * 0.013, fwd, Color(wet_colour, minf(a * 1.1, 0.8)))


## A paw seen from above, laid flat on the ground: the pad, then three toes in an arc ahead of it. `grow`
## scales each shape about its own centre (the squelch rim is a slightly bigger copy).
func _paw(at: Vector2, fwd: Vector2, s: float, grow: float, col: Color) -> void:
	var across := Vector2(-fwd.y, fwd.x)
	_blob(at, Vector2.ZERO, s * 0.05 * grow, s * 0.04 * grow, fwd, col)
	for t in [-1.0, 0.0, 1.0]:
		var toe: Vector2 = fwd * s * (0.075 - absf(t) * 0.014) + across * s * 0.045 * t
		_blob(at, toe, s * 0.019 * grow, s * 0.017 * grow, fwd, col)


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
