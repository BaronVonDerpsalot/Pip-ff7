class_name FirstSight
extends Node
## How a 3D district comes into view (THE-247, docs/recipes/story-3d.md, "Arriving in a district").
##
## Every arrival: the screen stays covered while the streets round Pip are built, so nobody sees an empty field. Building
## goes faster under the cover, because the 3D picture isn't drawn and each frame may build for longer.
##
## The first walk in from the Prologue, once per save: the village's name on the cover, then one camera move that starts over
## the Organ, draws back over the rooftops behind Firefly's light and comes down behind Pip as he walks in through the gate.
## Then her first lines. Talk, Cancel or Menu skips the move.
##
## It holds `Story3D.busy` from the first frame to the last, so Pip, triggers, talks and saving all wait for it.

const FROM := "res://scenes/prologue_overworld.tscn"
const FLAG := "cutscene:wk_first_sight"
const LINES := "wk_first_sight res://lines/wickwater.txt"
const TITLE := "Wickwater"

const COVER := Color("0d1a22")
const CARD_MIN := 1.8         ## seconds the name stands on the cover at the least
const HOLD_MAX := 25.0        ## seconds: the cover lifts by then, built or not
const NEAR := 45.0            ## metres round Pip that must stand before a plain arrival is shown
const GRASS_NEAR := 20.0      ## metres round Pip where the grass must be up too
const COVERED_SLICE_MS := 40.0
const FLIGHT := 11.0          ## seconds of camera move
const STREAM_AT := Vector2(-66, 226)   ## the middle of the flight: squares load round here, not round Pip, until it lands
const STREAM_R := 95.0
const WALK_FROM := Vector2(-127.0, 263.4)   ## in the gate's mouth
const WALK_TO := Vector2(-115.0, 256.4)
const WARM := 0.6             ## how much of the golden light the flight starts in

## The flight: camera, then what it looks at. The last point is added at run time, the follow camera's own place behind Pip.
const PATH: Array[Vector3] = [Vector3(-20, 8.5, 203), Vector3(-34, 12, 210), Vector3(-62, 15.5, 226), Vector3(-98, 15, 247), Vector3(-130, 13.5, 267)]
const LOOK: Array[Vector3] = [Vector3(5, 4.0, 187), Vector3(2, 3.5, 188), Vector3(-15, 3, 199), Vector3(-52, 2.5, 220), Vector3(-98, 2.0, 246)]

var _host: Node3D
var _cover: ColorRect
var _name_label: Label
var _motes: Array[TextureRect] = []
var _firefly: Firefly3D
var _skip := false
var _skippable := false
var _t := 0.0
## Probes read these.
var revealed := false
var skipped := false
var covered_s := 0.0
var missing: Array[String] = []


## Starts an arrival on `host` (a district, at the end of its _ready). `fresh`: Pip walked in, not a load or a minigame.
## Runs with flags are probes and set their own stage, so they get no plain cover.
static func begin(host: Node3D, fresh: bool) -> FirstSight:
	var first: bool = fresh and ScreenChanger.busy and ScreenChanger.last_from == FROM and ScreenChanger.last_to == host.scene_file_path \
			and not GameState.get_flag(FLAG) and not GameState.get_flag("lm_welcomed")
	if not first and not RendererRelaunch.players_run():
		return null
	var fs := FirstSight.new()
	fs.name = "FirstSight"
	fs._host = host
	host.add_child(fs)
	fs._build_cover(first)
	fs._run.call_deferred(first)
	return fs


## Left under the cover (a load, the title): the next scene must be drawn, and this one's coroutine never gets to say so.
func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _run(first: bool) -> void:
	if not is_inside_tree():
		return  # the scene was left in the very frame it opened
	var story: Story3D = _host.get("_story")
	story.busy = true
	revealed = first
	var vp := get_viewport()
	vp.disable_3d = true
	_host.set("slice_ms", COVERED_SLICE_MS)
	if first:
		GameState.set_flag(FLAG)   # saved only once Pip is free again, so quitting half way plays it again
		_skippable = true
		_host.set("stream_at", STREAM_AT)
		_host.call("_update_stream", true)
		(_host.get("_map_hud") as Node).set_process_unhandled_input(false)
		(_host.get("_map_hud") as CanvasLayer).visible = false
		var pip: Node3D = _host.get("_pip")
		pip.position = Vector3(WALK_FROM.x, float(_host.call("stand_y", WALK_FROM.x, WALK_FROM.y)), WALK_FROM.y)
		var way := WALK_TO - WALK_FROM
		pip.rotation.y = atan2(way.x, way.y)
	var t0 := Time.get_ticks_msec()
	while true:
		covered_s = (Time.get_ticks_msec() - t0) / 1000.0
		if (_built(first) and (not first or _skip or covered_s >= CARD_MIN)) or covered_s >= HOLD_MAX:
			break
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
	if covered_s >= HOLD_MAX:
		push_warning("FirstSight: the cover lifted with streets unbuilt: %s" % ", ".join(missing))
	vp.disable_3d = false
	_host.set("slice_ms", _host.get("SLICE_MS"))
	if first and not _skip:
		await _fly()
		if not is_inside_tree():
			return
	elif first:
		_land()
	for i in 2:   # a drawn frame or two under the cover, so the first one seen is a whole one
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
	await _fade(0.0, 0.5)
	if not is_inside_tree():
		return
	if first:
		_skippable = false
		_host.set("stream_at", Vector2.INF)
		(_host.get("_map_hud") as Node).set_process_unhandled_input(true)
	story.drive = Vector2.ZERO
	story._end()
	if first:
		await get_tree().create_timer(0.5).timeout
		if story.can_talk():
			await story.say(LINES)
		(_host.get("_map_hud") as CanvasLayer).visible = true
		await _tuck_in()
	queue_free()


## Whether everything the first frame needs stands: the streets and squares round Pip, or round the whole flight.
func _built(first: bool) -> bool:
	missing.clear()
	var chunks: Dictionary = _host.get("_chunks")
	var pip: Node3D = _host.get("_pip")
	var at := STREAM_AT if first else Vector2(pip.position.x, pip.position.z)
	for def: Dictionary in _host.call("_defs"):
		var d: float = _host.call("_def_dist", def, at)
		var near := STREAM_R if first else NEAR
		if def["kind"] == "meadow":
			near = minf(near, 40.0)
		# never wait for what this graphics tier doesn't load
		if d < minf(near, float(_host.call("stream_radius", def)) - 1.0) and String(chunks.get(def["id"], {}).get("state", "none")) != "ready":
			missing.append(String(def["id"]))
	if not first and not _host.call("grass_stands", at, GRASS_NEAR):
		missing.append("the grass round Pip")
	return missing.is_empty()


# --- The flight -----------------------------------------------------------------------------------------------------

func _fly() -> void:
	_host.set("_cam_follow", false)
	var cam: Camera3D = _host.get("_cam")
	var end := _behind(WALK_TO)
	var pos := _curve(PATH, end[0])
	var look := _curve(LOOK, end[1])
	_make_firefly()
	var story: Story3D = _host.get("_story")
	var pip: Node3D = _host.get("_pip")
	# he sets off so that he and the camera arrive together
	var walk_s: float = WALK_FROM.distance_to(WALK_TO) / (float(_host.get("WALK_SPEED")) * float(_host.get("speed_scale")))
	var t := 0.0
	var lifted := false
	while t < FLIGHT and not _skip:
		var k := _ease(t / FLIGHT)
		cam.position = pos.sample_baked(k * pos.get_baked_length(), true)
		var aim := look.sample_baked(k * look.get_baked_length(), true)
		cam.look_at(aim, Vector3.UP)
		cam.fov = lerpf(52.0, 46.0, k)
		_warm(WARM * (1.0 - smoothstep(0.45, 0.95, t / FLIGHT)))
		# Firefly keeps ahead of the camera, a light to follow, and drops to Pip's shoulder at the end
		var ahead := cam.position.lerp(aim, 0.3) + Vector3(sin(t * 1.3) * 0.9, 0.3 + sin(t * 2.1) * 0.5, 0)
		_firefly.position = ahead.lerp(_shoulder(), smoothstep(0.62, 0.95, t / FLIGHT))
		if not lifted:
			lifted = true
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
			_fade(0.0, 1.1)
			_fade_name(2.4)
		var to := WALK_TO - Vector2(pip.position.x, pip.position.z)
		story.drive = to.normalized() if t > FLIGHT - walk_s - 0.6 and to.length() > 0.3 else Vector2.ZERO
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
		t += minf(get_process_delta_time(), 0.1)   # a hitch pauses the move, it doesn't skip a stretch of it
	story.drive = Vector2.ZERO
	if _skip:
		skipped = true
		await _fade(1.0, 0.2)
	_land()


## Puts Pip and the camera where the flight ends, and gives the camera back.
func _land() -> void:
	var pip: Node3D = _host.get("_pip")
	if skipped or _skip:
		skipped = true
		pip.position = Vector3(WALK_TO.x, float(_host.call("stand_y", WALK_TO.x, WALK_TO.y)), WALK_TO.y)
	if _name_label != null:
		_name_label.visible = false
	var here := Vector2(pip.position.x, pip.position.z)
	var end := _behind(here)
	var way := WALK_TO - WALK_FROM
	pip.rotation.y = atan2(way.x, way.y)
	_host.set("_cam_yaw", _yaw())
	_host.set("_cam_focus", end[1])
	_host.set("_cam_dist", ViewPrefs.camera_distance())
	var cam: Camera3D = _host.get("_cam")
	if skipped:
		cam.position = end[0]
		cam.look_at(end[1], Vector3.UP)
	_host.set("_cam_follow", true)
	_host.call("_apply_light", _host.get("_light_name"))
	if _firefly == null:
		_make_firefly()
	_firefly.position = _shoulder()


## The follow camera's yaw when it stands behind Pip on the road in.
static func _yaw() -> float:
	var way := (WALK_TO - WALK_FROM).normalized()
	return atan2(-way.x, -way.y)


## [where the follow camera stands for Pip at `at`, what it looks at].
func _behind(at: Vector2) -> Array[Vector3]:
	var pitch: float = _host.get("_cam_pitch_eff")
	var focus := Vector3(at.x, float(_host.call("_ground_y", at.x, at.y)) + 1.0, at.y)
	var yaw := _yaw()
	return [focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * ViewPrefs.camera_distance(), focus]


## A smooth line through `points` and `last`.
static func _curve(points: Array[Vector3], last: Vector3) -> Curve3D:
	var all := points.duplicate()
	all.append(last)
	var c := Curve3D.new()
	c.bake_interval = 0.25
	for i in all.size():
		var tangent: Vector3 = (all[mini(i + 1, all.size() - 1)] - all[maxi(i - 1, 0)]) / 6.0
		c.add_point(all[i], -tangent, tangent)
	return c


## Slow away, slow to land, an even pace between.
static func _ease(x: float) -> float:
	return lerpf(x, smoothstep(0.0, 1.0, x), 0.8)


## Tints the day's sunlight part of the way to the golden one. The sky stays as it is: blue mixed with gold goes grey.
func _warm(k: float) -> void:
	var lights: Dictionary = _host.get("LIGHTS")
	var a: Dictionary = _host.get("_look_now")
	var b: Dictionary = lights["golden"]
	var sun: DirectionalLight3D = _host.get("_sun")
	var env: Environment = _host.get("_env")
	sun.light_color = (a["sun"] as Color).lerp(b["sun"], k)
	env.ambient_light_color = (a["ambient"] as Color).lerp(b["ambient"], k)


# --- Firefly --------------------------------------------------------------------------------------------------------

func _make_firefly() -> void:
	_firefly = Firefly3D.new()
	_firefly.name = "Firefly"
	_firefly.scale = Vector3.ONE * FireflyCompanion.SIZE
	_host.add_child(_firefly)


func _shoulder() -> Vector3:
	var pip: Node3D = _host.get("_pip")
	return pip.position + pip.basis.orthonormalized() * Vector3(0.55, 1.45, -0.15) + Vector3(0, sin(_t * 3.0) * 0.08, 0)


## She goes back to being a light, and the district's own (FireflyCompanion) carries on from where she is.
func _tuck_in() -> void:
	if _firefly == null:
		return
	await get_tree().create_timer(Firefly3D.LINGER + Firefly3D.CHANGE).timeout
	_firefly.queue_free()
	_firefly = null


# --- The cover ------------------------------------------------------------------------------------------------------

func _build_cover(first: bool) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 95   # over the district's own layers, under ScreenChanger's fade
	add_child(layer)
	_cover = ColorRect.new()
	_cover.color = COVER if first else Color.BLACK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_cover)
	if not first:
		return
	var glow := FireflyFollower.glow_texture()
	for i in 14:
		var m := TextureRect.new()
		m.texture = glow
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.scale = Vector2.ONE * (0.25 + 0.5 * fposmod(i * 0.37, 1.0))
		_cover.add_child(m)
		_motes.append(m)
	_name_label = UIStyle.menu_font_on(Label.new())
	_name_label.text = TITLE
	_name_label.set_anchors_preset(Control.PRESET_TOP_WIDE)   # in the sky once the village shows, clear of the Organ
	_name_label.offset_top = 90.0
	_name_label.offset_bottom = 290.0
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 150)
	_name_label.add_theme_color_override("font_color", Color("fff0c0"))
	_name_label.add_theme_color_override("font_outline_color", Color("2a1a10"))
	_name_label.add_theme_constant_override("outline_size", 22)
	_name_label.modulate.a = 0.0
	if Prologue.done(PrologueOverworld.NIGHT):  # they reached the gate at dusk and slept there
		var when := UIStyle.menu_font_on(Label.new())
		when.text = "The next morning"
		when.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		when.offset_top = -10.0
		when.offset_bottom = 70.0
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		when.add_theme_font_size_override("font_size", 54)
		when.add_theme_color_override("font_color", Color("ffe3a0"))
		when.add_theme_color_override("font_outline_color", Color("2a1a10"))
		when.add_theme_constant_override("outline_size", 12)
		_name_label.add_child(when)
	layer.add_child(_name_label)
	create_tween().tween_property(_name_label, "modulate:a", 1.0, 0.9).set_delay(0.3)


func _process(delta: float) -> void:
	_t += delta
	var size := get_viewport().get_visible_rect().size
	for i in _motes.size():
		var seed_ := i * 2.399
		var at := Vector2(fposmod(i * 0.618, 1.0) * size.x + sin(_t * 0.5 + seed_) * 70.0, fposmod(i * 0.381 + 0.1, 1.0) * size.y + cos(_t * 0.4 + seed_) * 50.0)
		_motes[i].position = at - Vector2(64, 64) * _motes[i].scale
		_motes[i].modulate.a = 0.35 + 0.35 * sin(_t * 1.7 + seed_)
	if _firefly != null and _host.get("_cam_follow"):
		_firefly.position = _firefly.position.lerp(_shoulder(), minf(1.0, delta * 6.0))


func _fade(alpha: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(_cover, "modulate:a", alpha, secs)
	await tw.finished


func _fade_name(after: float) -> void:
	create_tween().tween_property(_name_label, "modulate:a", 0.0, 1.0).set_delay(after)


## Talk, Cancel and Menu skip the flight; none of them reaches the game while it plays.
func _input(event: InputEvent) -> void:
	if not _skippable or ScreenChanger.busy or event.is_echo():
		return
	for action: String in ["talk", "cancel", "menu", "ui_cancel"]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			_skip = true
			get_viewport().set_input_as_handled()
			return
