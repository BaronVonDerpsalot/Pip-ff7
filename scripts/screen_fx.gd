class_name ScreenFX
extends Node2D
## Shader experiments for a painted screen, each behind its own toggle. With every toggle off the screen looks
## exactly as it did without this node. Add it as the last child of a Screen (the marsh has one, "ShaderLab"),
## tick effects in the inspector, and press F6. Toggles also work while the game runs: in the editor's Remote
## tree, select ShaderLab and tick them there.
## Effects drawn into the painting itself go on top of the Loop's plate and sway pieces, so the shapes that hide
## Pip (Occ_, Auto_, DepthOcc) draw them over him too; effects that fall on everything go above the whole screen.

const SWAY := preload("res://scripts/motion_sway.gdshader")
const PAINTING_FX := preload("res://scripts/fx_painting.gdshader")
const CLOUDS := preload("res://scripts/fx_clouds.gdshader")
const MOOD := preload("res://scripts/fx_mood.gdshader")
const CHARACTER_LIGHT := preload("res://scripts/pip_light.gdshader")

## Above Screen.LAYERS_TOP, so it covers the shapes that hide characters too.
const OVER_EVERYTHING := 200

@export_group("Living painting")
## Soft patches of cloud shade drifting over the ground, Pip and the mole included.
@export var cloud_shadows := false:
	set(v):
		cloud_shadows = v
		_apply()
## A gust that rolls across the screen every few seconds: the reeds and fronds bend as it passes, and a
## brighter wave runs through the grass with it.
@export var wind_gusts := false:
	set(v):
		wind_gusts = v
		_apply()
## Sharp twinkles where the sun catches the ponds.
@export var water_sparkle := false:
	set(v):
		water_sparkle = v
		_apply()
## A low mist lying over the far water and hollows, drifting slowly.
@export var hollow_mist := false:
	set(v):
		hollow_mist = v
		_apply()
@export_range(0.0, 1.0) var mist_thickness := 0.79:  # the user's pick, 9 Dec
	set(v):
		mist_thickness = v
		_apply()
## Seconds between gusts.
@export_range(3.0, 30.0) var gust_period := 9.0:
	set(v):
		gust_period = v
		_apply()

@export_group("Characters in the painting")
## A thin bright edge on the side of Pip and the mole facing the painting's sun.
@export var sun_rim := false:
	set(v):
		sun_rim = v
		_apply()
## The ground's colour reflected up onto their lower half.
@export var ground_bounce := false:
	set(v):
		ground_bounce = v
		_apply()
## A Kuwahara filter on the models: flat, brush-like patches that sit closer to the painting.
@export var painterly := false:
	set(v):
		painterly = v
		_apply()
## Its radius in pixels: bigger is broader strokes.
@export_range(1, 6) var painterly_radius := 2:
	set(v):
		painterly_radius = v
		_apply()

@export_group("Mood")
## 0 = as painted, 0.5 = golden evening, 1 = night. The depth map relights the distance differently.
@export_range(0.0, 1.0) var time_of_day := 0.0:
	set(v):
		time_of_day = v
		_apply()
## Runs time_of_day from day to night and back, over cycle_seconds.
@export var cycle_time := false
@export_range(5.0, 120.0) var cycle_seconds := 20.0
## Rain: a wet, greyer screen, slanting streaks and rings on the water.
@export var rain := false:
	set(v):
		rain = v
		_apply()
## How many streaks fall: 1 is the first trial's rain, 2 twice as many, 0 none (the screen still looks wet).
@export_range(0.0, 4.0, 0.05) var rain_drops := 1.0:
	set(v):
		rain_drops = v
		_apply()
## How strongly the streaks show: 1 as first tried, 0 invisible, 2 twice as strong.
@export_range(0.0, 2.0, 0.05) var rain_opacity := 1.0:
	set(v):
		rain_opacity = v
		_apply()
## How long each streak is: 1 as first tried, 0.3 short drops, 3 long lines.
@export_range(0.2, 4.0, 0.05) var rain_streak_length := 1.0:
	set(v):
		rain_streak_length = v
		_apply()
## Murk spreading like ink from the mole (or murk_source if there is no mole), 0 = none, 1 = the whole screen.
@export_range(0.0, 1.0) var murk := 0.0:
	set(v):
		murk = v
		_apply()
## Spreads the murk out from nothing and draws it back again, over murk_seconds.
@export var murk_spreading := false
@export_range(2.0, 60.0) var murk_seconds := 10.0

@export_group("Weather")
## Follow the game's clock and weather (the Weather autoload). Each effect above still works on its own: the
## screen shows whichever is stronger, its own toggle or the weather.
@export var follow_weather := true
## Where this screen's time of day comes from. Auto: the clock, unless time_of_day above is set, which pins it
## (a screen painted for dusk or night keeps it). Clock: always the clock. This screen: always time_of_day.
@export_enum("Auto", "Clock", "This screen") var time_source := 0

@export_group("Transitions")
## How Pip leaves this screen through an exit (and arrives on the next): the plain fade, or a watercolour bleed.
@export_enum("Fade", "Watercolour bleed") var exit_transition := 0:
	set(v):
		exit_transition = v
		_apply()
## Tick while the game runs to play the murk swirl into battle and back (there's no battle yet).
@export var play_battle_swirl := false:
	set(v):
		play_battle_swirl = false
		if v and is_inside_tree() and _ready_done:
			ScreenChanger.battle_swirl()

var _mood_mat: ShaderMaterial
var _mood: Sprite2D
var _clock := 0.0

var _screen: Screen
var _painting_mat: ShaderMaterial
var _clouds: Sprite2D
var _sway_mats: Array[ShaderMaterial] = []
var _ready_done := false
var _shadow_mats: Array[ShaderMaterial] = []
var _light_mats: Array[ShaderMaterial] = []
var _rescan := 0.0  # seconds until the characters' materials are looked for again

const SHADOW := preload("res://scripts/pip_shadow.gdshader")
const CLOUD_STRENGTH := 0.42
const CLOUD_COVER := 0.45


func _ready() -> void:
	_screen = get_parent() as Screen
	if _screen == null:
		push_warning("ShaderLab must be a child of a Screen.")
		return
	# After every sibling's _ready, so the depth occluders' swaying copies exist.
	_setup.call_deferred()


func _setup() -> void:
	var size := _screen.painting_size()
	var bg := _screen.get_node_or_null("Background") as Sprite2D
	var painting: Texture2D = bg.texture if bg != null else null
	var depth: Texture2D = _screen.depth_map
	var soft := soft_near(depth)

	# Drawn into the painting: on top of the Loop's plate and pieces, or over the Background without one.
	_painting_mat = ShaderMaterial.new()
	_painting_mat.shader = PAINTING_FX
	_painting_mat.set_shader_parameter("painting", painting)
	_painting_mat.set_shader_parameter("depth_map", depth)
	_painting_mat.set_shader_parameter("soft_near", soft)
	_painting_mat.set_shader_parameter("painting_size", size)
	var water := _water_mask()
	if water != null:
		_painting_mat.set_shader_parameter("water_mask", water)
	var layer := _full_sprite(painting, size, _painting_mat)
	layer.name = "FX_Painting"
	var vp := _screen.get_node_or_null("Loop/SubViewport")
	if vp != null:
		vp.add_child(layer)
	else:
		_screen.add_child(layer)
		_screen.move_child(layer, bg.get_index() + 1 if bg != null else 0)

	# Over everything.
	var clouds_mat := ShaderMaterial.new()
	clouds_mat.shader = CLOUDS
	clouds_mat.set_shader_parameter("depth_map", depth)
	clouds_mat.set_shader_parameter("painting", painting)
	clouds_mat.set_shader_parameter("painting_size", size)
	_clouds = _full_sprite(painting, size, clouds_mat)
	_clouds.name = "FX_Clouds"
	_clouds.z_index = OVER_EVERYTHING
	add_child(_clouds)

	# Mood: graded from the finished screen, above everything else.
	_mood_mat = ShaderMaterial.new()
	_mood_mat.shader = MOOD
	_mood_mat.set_shader_parameter("depth_map", depth)
	_mood_mat.set_shader_parameter("soft_near", soft)
	_mood_mat.set_shader_parameter("painting", painting)
	_mood_mat.set_shader_parameter("painting_size", size)
	var mole := _screen.get_node_or_null("World/Mole") as Node2D
	if mole != null:
		_mood_mat.set_shader_parameter("murk_source", mole.global_position)
	_mood = _full_sprite(painting, size, _mood_mat)
	_mood.name = "FX_Mood"
	_mood.z_index = OVER_EVERYTHING + 1
	add_child(_mood)

	_find_sway(_screen)
	_ready_done = true
	_apply()


## The depth map's nearness (16 bits packed in red and green) shrunk to a small, smooth greyscale map, with the
## same fake for the depth model's flat far distance as fx_common.gdshaderinc's fx_near.
static func soft_near(depth: Texture2D) -> Texture2D:
	if depth == null:
		return null
	var src := depth.get_image()
	if src.is_compressed():
		src.decompress()
	var w := 240
	var h := int(round(w * float(src.get_height()) / src.get_width()))
	var out := Image.create(w, h, false, Image.FORMAT_L8)
	var step := Vector2(src.get_width(), src.get_height()) / Vector2(w, h)
	for y in h:
		for x in w:
			var total := 0.0
			for j in 4:  # 4x4 samples per cell
				for i in 4:
					var sx := int((x + (i + 0.5) / 4.0) * step.x)
					var sy := int((y + (j + 0.5) / 4.0) * step.y)
					var c := src.get_pixel(sx, sy)
					var n := c.r + c.g / 255.0
					if n < 0.126:
						n = 0.122 * clampf(sy / (0.17 * src.get_height()), 0.3, 1.0)
					total += n
			out.set_pixel(x, y, Color(total / 16.0, 0, 0))
	# Two passes of a small blur, so thin standing things melt away.
	for pass_i in 2:
		var half := out.duplicate() as Image
		half.resize(w / 4, h / 4, Image.INTERPOLATE_BILINEAR)
		half.resize(w, h, Image.INTERPOLATE_CUBIC)
		out = half
	return ImageTexture.create_from_image(out)


## A sprite covering the painting, for a shader that draws its own colours.
func _full_sprite(tex: Texture2D, size: Vector2, mat: ShaderMaterial) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	if tex == null:
		var img := Image.create(int(size.x), int(size.y), false, Image.FORMAT_L8)
		tex = ImageTexture.create_from_image(img)
	s.texture = tex
	s.scale = size / tex.get_size()
	s.material = mat
	return s


## The pond mask (or river mask) the Loop's water material uses.
func _water_mask() -> Texture2D:
	var plate := _screen.get_node_or_null("Loop/SubViewport/Plate") as CanvasItem
	if plate == null or not plate.material is ShaderMaterial:
		return null
	var m := plate.material as ShaderMaterial
	var pond: Variant = m.get_shader_parameter("pond_mask")
	if pond is Texture2D:
		return pond
	var river: Variant = m.get_shader_parameter("river_mask")
	return river if river is Texture2D else null


## Every swaying piece's material, the depth occluders' hidden copies included.
func _find_sway(node: Node) -> void:
	for child in node.get_children(true):
		if child is CanvasItem and child.material is ShaderMaterial:
			var m := child.material as ShaderMaterial
			if m.shader == SWAY:
				if not m.get_shader_parameter("depth_mode"):
					m.set_shader_parameter("piece_pos", (child as Node2D).position)
				_sway_mats.append(m)
		_find_sway(child)


func _apply() -> void:
	if not _ready_done:
		return
	var size := _screen.painting_size()
	for m in _sway_mats:
		m.set_shader_parameter("gust", _gust())
		m.set_shader_parameter("gust_period", gust_period)
		m.set_shader_parameter("gust_screen", size)
	_painting_mat.set_shader_parameter("gust_period", gust_period)
	_painting_mat.set_shader_parameter("sparkle", 1.0 if water_sparkle else 0.0)
	_mood_mat.set_shader_parameter("rain_drops", rain_drops)
	_mood_mat.set_shader_parameter("rain_opacity", rain_opacity)
	_mood_mat.set_shader_parameter("rain_length", rain_streak_length)
	_mood_mat.set_shader_parameter("murk", murk)
	_find_character_mats()
	_apply_weather()
	# Only touch the changer when asked, so a screen without the toggle leaves the fade alone.
	if exit_transition == 1:
		ScreenChanger.style = ScreenChanger.Style.WATERCOLOUR
	elif ScreenChanger.style == ScreenChanger.Style.WATERCOLOUR:
		ScreenChanger.style = ScreenChanger.Style.FADE
	# Characters' light materials (Pip's and each villager's sprite): found each time, since a villager's is
	# made in his own _ready.
	var sun := -_screen.shadow_dir.normalized()
	for m in _character_mats(_screen):
		m.set_shader_parameter("sun_dir", sun)
		m.set_shader_parameter("bounce", 1.0 if ground_bounce else 0.0)
		m.set_shader_parameter("painterly", painterly_radius if painterly else 0)


## Everything the weather touches, set every frame while following it (a handful of uniforms).
func _apply_weather() -> void:
	var t := _time()
	var w_on := _following()
	var w_rain := Weather.rain if w_on else 0.0
	var w_fog := Weather.fog if w_on else 0.0
	var w_overcast := Weather.overcast if w_on else 0.0
	var w_clouds := Weather.clouds if w_on else 0.0
	var sun := Weather.sun_for(t) if w_on else 1.0
	var r := maxf(1.0 if rain else 0.0, w_rain)
	var g := _gust()
	for m in _sway_mats:
		m.set_shader_parameter("gust", g)
	_painting_mat.set_shader_parameter("gust", g)
	_painting_mat.set_shader_parameter("rain", r)
	# Weather's fog is the mood grade's alone: hollow_mist, drawn into the painting, leaves pale outlines round
	# the swaying willow fronds when it is thick, so it stays this screen's own toggle.
	_painting_mat.set_shader_parameter("mist", mist_thickness if hollow_mist else 0.0)
	_clouds.visible = (cloud_shadows or w_clouds > 0.0) and sun > 0.02
	var clouds_mat := _clouds.material as ShaderMaterial
	clouds_mat.set_shader_parameter("cover", maxf(CLOUD_COVER if cloud_shadows else 0.0, lerpf(0.25, 0.7, w_clouds)))
	clouds_mat.set_shader_parameter("strength", CLOUD_STRENGTH * sun)
	_mood_mat.set_shader_parameter("time_of_day", t)
	_mood_mat.set_shader_parameter("rain", r)
	_mood_mat.set_shader_parameter("fog", w_fog)
	_mood_mat.set_shader_parameter("overcast", w_overcast)
	_mood_mat.set_shader_parameter("dawn", 1.0 if w_on and Weather.hour < 12.0 and t == Weather.time_of_day() else 0.0)
	_mood.visible = t > 0.0 or r > 0.0 or murk > 0.0 or w_fog > 0.0 or w_overcast > 0.0
	# The characters: shadows fade and sun rims dim as the sun goes.
	for m in _shadow_mats:
		m.set_shader_parameter("strength", _screen.shadow_strength * lerpf(0.15, 1.0, sun))
	for m in _light_mats:
		m.set_shader_parameter("sun_rim", (1.0 if sun_rim else 0.0) * sun)


func _following() -> bool:
	return follow_weather and not Engine.is_editor_hint()


## The time of day this screen shows now: its own, or the clock's (see time_source).
func _time() -> float:
	if not _following() or time_source == 2 or (time_source == 0 and (time_of_day > 0.0 or cycle_time)):
		return time_of_day
	return Weather.time_of_day()


func _gust() -> float:
	return maxf(1.0 if wind_gusts else 0.0, Weather.wind if _following() else 0.0)


## The characters' shadow and light materials. A villager makes his in his own _ready, and a shadow sets its
## strength on its first frame, so this runs again now and then.
func _find_character_mats() -> void:
	_shadow_mats.clear()
	_light_mats = _character_mats(_screen, [])
	_find_shadows(_screen)


func _find_shadows(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem and child.material is ShaderMaterial:
			if (child.material as ShaderMaterial).shader == SHADOW:
				_shadow_mats.append(child.material)
		_find_shadows(child)


func _process(delta: float) -> void:
	if not _ready_done:
		return
	if _following():
		_rescan -= delta
		if _rescan <= 0.0:
			_rescan = 1.0
			_find_character_mats()
		_apply_weather()
	if not (cycle_time or murk_spreading):
		return
	_clock += delta
	if cycle_time:
		time_of_day = 0.5 - 0.5 * cos(_clock / cycle_seconds * TAU)
	if murk_spreading:
		murk = 0.5 - 0.5 * cos(_clock / murk_seconds * TAU)


func _character_mats(node: Node, found: Array[ShaderMaterial] = []) -> Array[ShaderMaterial]:
	for child in node.get_children():
		if child is CanvasItem and child.material is ShaderMaterial:
			if (child.material as ShaderMaterial).shader == CHARACTER_LIGHT:
				found.append(child.material)
		_character_mats(child, found)
	return found
