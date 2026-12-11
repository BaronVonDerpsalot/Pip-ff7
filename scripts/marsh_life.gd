class_name MarshLife
extends Node2D
## Ambient life on a painted screen (Later: Look and polish): birds crossing the sky, fish gliding under the
## ponds and rising to the surface, fireflies over the reeds after dusk, and the wind running through the reeds.
## A trial: every screen gets one of these at run time (Screen._ready calls attach), asleep, and nothing shows
## or runs until B turns it on. It then stays on from screen to screen until B again.
##
## Nothing about a screen is set by hand. Where the water is comes from the Loop's pond or river mask when the
## screen has shader motion, else from the painting's colours; where the plants are comes from its colours.
## Time of day, wind and rain follow the Weather autoload when the game has one, else the screen's ShaderLab
## (time_of_day, rain), else `hour` here, else the painting's file name (_dusk, _night); wind is `wind` here.

const TOGGLE := &"debug_look_marsh_life"
const WIND_SHADER := preload("res://scripts/marsh_life_wind.gdshader")
## Size of the grid the painting is read into to find water and plants (1920x1080 -> 6 px cells).
const GRID := Vector2i(320, 180)

## On or off for every screen, so walking through an exit keeps it as it was.
static var on := false

@export var birds := true
@export var fish := true
@export var fireflies := true
@export var reed_wind := true
## The hour to use when there's no Weather autoload and no ShaderLab to follow; -1 keeps it daylight.
@export_range(-1.0, 24.0, 0.25) var hour := -1.0
## Wind strength to use when there's no Weather autoload: 0 still, 1 blustery.
@export_range(0.0, 1.0) var wind := 0.5
## Seconds between flocks crossing, at random between the two.
@export var bird_every := Vector2(6.0, 16.0)
@export_range(0, 20) var fish_count := 8
@export_range(0, 120) var firefly_count := 40

var screen: Screen
## The painting's size in screen pixels.
var size := Vector2(Screen.VIEW)
## Painting colours on the grid, and which cells are water and plants (1 or 0).
var colours: Image
var water_cells := PackedByteArray()
var plant_cells := PackedByteArray()
## Which cells are open sky (1 or 0): sky-coloured and joined to the top edge, so birds fly only where the painting
## shows sky and not in front of reeds, trees or roofs (the user, 2026-12-10).
var sky_cells := PackedByteArray()
## Screen y above which is sky (the screen's far_y, where the walk area ends in the distance).
var horizon := 260.0

var _analysed := false
var _fish: MarshLifeFish
var _air: MarshLifeAir
var _glow: MarshLifeFireflies
var _wind_sprite: Sprite2D
var _fx_gusts_before := false
var _fx_period_before := 9.0
var _wind_borrowed := false
var _fx: Node


## Gives a screen its (sleeping) marsh life. Safe to call more than once.
static func attach(to: Screen) -> MarshLife:
	var existing := to.get_node_or_null("MarshLife") as MarshLife
	if existing != null:
		return existing
	var life := MarshLife.new()
	life.name = "MarshLife"
	to.add_child(life)
	return life


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_B)
	screen = get_parent() as Screen
	# Birds and fireflies fly over everything, the shapes that hide Pip included.
	z_index = Screen.LAYERS_TOP + 20
	set_process(false)
	if on:
		_apply.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		on = not on
		_apply()
		LookTrial.announce(self, "Marsh life: " + ("on (birds, fish, fireflies after dusk, reed wind)" if on else "off"))


## Turns everything on or off to match `on` and the four switches.
func _apply() -> void:
	if screen == null:
		return
	if on and not _analysed:
		_analyse()
		_build()
	if not _analysed:
		return
	# Indoors there's no sky, no pond and no wind; fireflies may have come in.
	var outdoors := not "_interior" in screen.scene_file_path.get_file()
	_fish.visible = on and fish and outdoors
	_fish.set_process(_fish.visible)
	_air.visible = on and birds and outdoors
	_air.set_process(_air.visible)
	_glow.visible = on and fireflies
	_glow.set_process(_glow.visible)
	_set_wind(on and reed_wind and outdoors)
	set_process(on)


func _process(_delta: float) -> void:
	# The wind follows the weather as it changes.
	if reed_wind and _wind_sprite != null:
		(_wind_sprite.material as ShaderMaterial).set_shader_parameter("strength", 0.4 + 1.2 * wind_now())
	if _wind_borrowed:
		var period := lerpf(16.0, 5.0, wind_now())
		if absf(float(_fx.get("gust_period")) - period) > 0.5:
			_fx.set("gust_period", period)


# --- What the screen is like now -----------------------------------------------------------------------------

## 0 painted daylight, 0.5 golden evening, 1 night (the same scale as the mood grade's time_of_day).
func darkness() -> float:
	var weather := get_node_or_null("/root/Weather")
	if weather != null and weather.has_method("time_of_day"):
		return weather.call("time_of_day")
	var lab := screen.get_node_or_null("ShaderLab")
	if lab != null and lab.get("time_of_day") != null and float(lab.get("time_of_day")) > 0.0:
		return lab.get("time_of_day")
	if hour < 0.0:
		# A painting made for a time of day says so in its file name (m1_camp_night_01, h1_approach_dusk_01).
		var file := screen.scene_file_path.get_file()
		if "_night" in file:
			return 1.0
		if "_dusk" in file:
			return 0.65
		return 0.0
	# Night until 5, dawn to 7, day, golden from 17, dark by 21.
	if hour < 5.0 or hour >= 21.0:
		return 1.0
	if hour < 7.0:
		return lerpf(1.0, 0.0, smoothstep(5.0, 7.0, hour))
	if hour < 17.0:
		return 0.0
	if hour < 19.5:
		return lerpf(0.0, 0.5, smoothstep(17.0, 19.5, hour))
	return lerpf(0.5, 1.0, smoothstep(19.5, 21.0, hour))


func wind_now() -> float:
	var weather := get_node_or_null("/root/Weather")
	if weather != null and weather.get("wind") != null:
		return clampf(maxf(float(weather.get("wind")), 0.25), 0.0, 1.0)
	return wind


func rain_now() -> float:
	var weather := get_node_or_null("/root/Weather")
	if weather != null and weather.get("rain") != null:
		return weather.get("rain")
	var lab := screen.get_node_or_null("ShaderLab")
	if lab != null and lab.get("rain") == true:
		return 1.0
	return 0.0


## Size of things at screen y, 1 where Pip stands about 120 px tall (the screen's own depth scale).
func scale_at(y: float) -> float:
	return clampf(screen.height_at(y) / 120.0, 0.35, 2.2)


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / size.x * GRID.x), 0, GRID.x - 1), clampi(int(p.y / size.y * GRID.y), 0, GRID.y - 1))


func is_water(p: Vector2) -> bool:
	if p.x < 0.0 or p.y < 0.0 or p.x >= size.x or p.y >= size.y:
		return false
	var c := cell_of(p)
	return water_cells[c.y * GRID.x + c.x] == 1


func colour_at(p: Vector2) -> Color:
	var c := cell_of(p)
	return colours.get_pixel(c.x, c.y)


## A random point on a cell of the given kind (water or plants), or Vector2.INF if there are none.
func random_point(cells: PackedByteArray, tries := 400) -> Vector2:
	for i in tries:
		var c := Vector2i(randi() % GRID.x, randi() % GRID.y)
		if cells[c.y * GRID.x + c.x] == 1:
			var cell := size / Vector2(GRID)
			return (Vector2(c) + Vector2(randf(), randf())) * cell
	return Vector2.INF


# --- Reading the painting ------------------------------------------------------------------------------------

func _analyse() -> void:
	_analysed = true
	size = screen.painting_size()
	horizon = screen.far_y
	var bg := screen.get_node_or_null("Background") as Sprite2D
	colours = Image.create(GRID.x, GRID.y, false, Image.FORMAT_RGB8)
	if bg != null and bg.texture != null:
		var img := bg.texture.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			img = img.duplicate()
			img.convert(Image.FORMAT_RGB8)
			img.resize(GRID.x, GRID.y, Image.INTERPOLATE_BILINEAR)
			colours = img
	water_cells.resize(GRID.x * GRID.y)
	plant_cells.resize(GRID.x * GRID.y)
	_find_sky()
	var pond := _pond_mask()
	var horizon_row := int(horizon / size.y * GRID.y)
	for y in GRID.y:
		for x in GRID.x:
			var i := y * GRID.x + x
			var c := colours.get_pixel(x, y)
			var wet := false
			if pond != null:
				wet = pond.get_pixel(x, y).r > 0.5
			elif y > horizon_row:
				# No mask: still water reads as a blue to cyan patch, a little grey, below the horizon.
				wet = c.h > 0.45 and c.h < 0.68 and c.s > 0.1 and c.v > 0.2
			water_cells[i] = 1 if wet else 0
			# Reeds, rushes and grass: yellow-green to green, not too grey, not near black.
			var green := c.h > 0.13 and c.h < 0.45 and c.s > 0.22 and c.v > 0.14
			plant_cells[i] = 1 if green and not wet and y > horizon_row - 4 else 0


## Open sky on the grid: cells coloured like sky (blue, white cloud, or at dusk and night the purples and pinks)
## that join the top edge through other sky cells. Foliage, roofs and anything warm and brown never qualify.
func _find_sky() -> void:
	sky_cells.resize(GRID.x * GRID.y)
	sky_cells.fill(0)
	var dusky := darkness() > 0.3
	var skyish := PackedByteArray()
	skyish.resize(GRID.x * GRID.y)
	for y in GRID.y:
		for x in GRID.x:
			var c := colours.get_pixel(x, y)
			var ok := false
			if c.s < 0.2 and c.v > 0.72:
				ok = true  # cloud
			elif c.h > 0.5 and c.h < 0.72 and c.s > 0.12 and c.v > (0.1 if dusky else 0.4):
				ok = true  # blue
			elif dusky and (c.h >= 0.72 or c.h < 0.03) and c.v > 0.2 and c.s > 0.1:
				ok = true  # dusk purples and pinks
			skyish[y * GRID.x + x] = 1 if ok else 0
	var stack: Array[Vector2i] = []
	for x in GRID.x:
		if skyish[x] == 1:
			stack.append(Vector2i(x, 0))
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		if c.x < 0 or c.y < 0 or c.x >= GRID.x or c.y >= GRID.y:
			continue
		var i := c.y * GRID.x + c.x
		if skyish[i] == 0 or sky_cells[i] == 1:
			continue
		sky_cells[i] = 1
		stack.append(Vector2i(c.x + 1, c.y))
		stack.append(Vector2i(c.x - 1, c.y))
		stack.append(Vector2i(c.x, c.y + 1))
		stack.append(Vector2i(c.x, c.y - 1))


## How much of the patch round `p` (about 30 px across) is open sky, 0 to 1: a bird fades out at the sky's edge.
func sky_at(p: Vector2) -> float:
	var c := cell_of(p)
	var hit := 0
	var total := 0
	for dy in range(-1, 2):
		for dx in range(-2, 3):
			var x := c.x + dx
			var y := c.y + dy
			if x < 0 or x >= GRID.x or y < 0:
				continue
			total += 1
			if y < GRID.y and sky_cells[y * GRID.x + x] == 1:
				hit += 1
	return float(hit) / maxf(total, 1.0)


## Whether any of the screen's row at y is sky, to pick a flight height that has some.
func sky_row(y: float) -> float:
	var row := clampi(int(y / size.y * GRID.y), 0, GRID.y - 1)
	var n := 0
	for x in GRID.x:
		n += sky_cells[row * GRID.x + x]
	return float(n) / GRID.x


## The water mask the screen's shader motion already uses (pond or river), on the grid; null without one.
func _pond_mask() -> Image:
	var plate := screen.get_node_or_null("Loop/SubViewport/Plate") as CanvasItem
	if plate == null or not plate.material is ShaderMaterial:
		return null
	var m := plate.material as ShaderMaterial
	var found: Image = null
	for key: String in ["pond_mask", "river_mask"]:
		var t: Variant = m.get_shader_parameter(key)
		if t is Texture2D:
			var img := (t as Texture2D).get_image()
			if img == null:
				continue
			if img.is_compressed():
				img.decompress()
			img = img.duplicate()
			img.convert(Image.FORMAT_L8)
			img.resize(GRID.x, GRID.y, Image.INTERPOLATE_BILINEAR)
			if found == null:
				found = img
			else:
				for y in GRID.y:
					for x in GRID.x:
						if img.get_pixel(x, y).r > found.get_pixel(x, y).r:
							found.set_pixel(x, y, img.get_pixel(x, y))
	return found


# --- Building the layers -------------------------------------------------------------------------------------

func _build() -> void:
	# Fish swim in the painting: above the water, under the characters and the shapes that hide them, so a reed
	# bed in front of a pond hides the fish behind it too.
	_fish = MarshLifeFish.new()
	_fish.name = "MarshLifeFish"
	_fish.life = self
	screen.add_child(_fish)
	var world := screen.get_node_or_null("World")
	if world != null:
		screen.move_child(_fish, world.get_index())
	_air = MarshLifeAir.new()
	_air.life = self
	add_child(_air)
	_glow = MarshLifeFireflies.new()
	_glow.life = self
	add_child(_glow)
	# Wind: a screen with a ShaderLab already has rolling gusts that bend its sway pieces; turn those on. A screen
	# with shader motion but no ShaderLab gets the gust set on its sway pieces here. A still screen gets its
	# plants moved by a copy of the painting bent over the plant areas.
	if screen.get_node_or_null("Loop/SubViewport") != null:
		_fx = screen.get_node_or_null("ShaderLab")
	else:
		_wind_sprite = _make_wind_sprite()


func _set_wind(want: bool) -> void:
	if _fx != null:
		# Borrow the ShaderLab's gusts, and hand them back as they were.
		if want and not _wind_borrowed:
			_wind_borrowed = true
			_fx_gusts_before = _fx.get("wind_gusts") == true
			_fx_period_before = float(_fx.get("gust_period"))
			_fx.set("wind_gusts", true)
		elif not want and _wind_borrowed:
			_wind_borrowed = false
			_fx.set("wind_gusts", _fx_gusts_before)
			_fx.set("gust_period", _fx_period_before)
	elif _wind_sprite != null:
		_wind_sprite.visible = want
	else:
		_sway_gust(screen, want)


func _sway_gust(node: Node, want: bool) -> void:
	for child in node.get_children(true):
		if child is CanvasItem and child.material is ShaderMaterial:
			var m := child.material as ShaderMaterial
			if m.shader != null and m.shader.resource_path.ends_with("motion_sway.gdshader"):
				if not m.get_shader_parameter("depth_mode"):
					m.set_shader_parameter("piece_pos", (child as Node2D).position)
				m.set_shader_parameter("gust", 1.0 if want else 0.0)
				m.set_shader_parameter("gust_period", lerpf(16.0, 5.0, wind_now()))
				m.set_shader_parameter("gust_screen", size)
		_sway_gust(child, want)


func _make_wind_sprite() -> Sprite2D:
	var bg := screen.get_node_or_null("Background") as Sprite2D
	if bg == null or bg.texture == null:
		return null
	var mask := Image.create(GRID.x, GRID.y, false, Image.FORMAT_L8)
	for y in GRID.y:
		for x in GRID.x:
			mask.set_pixel(x, y, Color(plant_cells[y * GRID.x + x], 0, 0))
	var s := Sprite2D.new()
	s.name = "MarshLifeWind"
	s.texture = bg.texture
	s.centered = false
	s.scale = bg.scale
	s.position = bg.position
	var mat := ShaderMaterial.new()
	mat.shader = WIND_SHADER
	mat.set_shader_parameter("plant_mask", ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("size", size)
	s.material = mat
	s.visible = false
	screen.add_child(s)
	screen.move_child(s, bg.get_index() + 1)
	return s
