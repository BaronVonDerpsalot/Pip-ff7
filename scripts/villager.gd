class_name Villager
extends Node2D
## A villager standing on a painted screen (the mole, for now). His position is where his feet touch the ground.
## Sized by the screen's depth numbers like Pip, lit by the same light map, and given Pip's shadow and
## reflection (the Shadow and Reflection children reuse Pip's scripts). He idles, turning to face Pip, and
## when Pip is close and presses `talk`, plays his conversation from res://lines/slice.txt (DialogueBox).
## Hiding him behind reeds and posts is a DepthOcc under the screen's Overhead with `target` set to him.
##
## A hypnotised villager (M6) stares ahead and doesn't turn, stands in front of the exit he `guards` and keeps it
## shut, and wakes when Pip farts close by: he plays his wake-up, says his waking lines, walks aside to `aside_at`
## and the exit opens. He stays awake for the rest of the run, so coming back to the screen finds him aside.
## Animations he uses when his sheets have them: hypnotised_<dir> (loop) and wake_<dir> (once). Until then the
## idle stands in, slowed and swaying, and a startled hop stands in for the wake-up. On the live model his
## eyes swirl while he's hypnotised (`live_eyes`), and the swirls pop away as he wakes.
##
## He keeps his own npc flags in GameState under `npc()` (his npc_id, else his node name in snake_case): "seen"
## when he stands on screen hypnotised, "met" the first time Pip is close enough to talk, "talked" (how many
## conversations) and "woken". The quest log and the wake-the-villagers tracker read them (recipes/quests.md).
##
## With `live_model` set he is a live 3D model instead (VillagerLive3D, DECISIONS 2026-12-08): his sprite shows
## the model's viewport, and he turns smoothly to any angle rather than snapping to eight directions.
##
## With `creature` set (a folder in assets/creatures/) he is that kit creature instead, live 3D the same way,
## sized by height_factor and varied in the inspector: skin, tint (whole, or by area), build and props. scenes/creature.tscn is a
## ready villager for it, with no sheets and no conversation.

## The screen and spot a villager played on his own stands on (see _stand_on_preview_screen).
const PREVIEW_SCREEN := "res://scenes/screens/wick/market_square.tscn"
const PREVIEW_FEET := Vector2(940, 700)

enum State { AWAKE, HYPNOTISED, WAKING }

## His height in a sprite frame, in pixels. The mole is 1.25x Pip (Pip's FRAME_HEIGHT 245 x 1.25).
@export var frame_height := 306.0
## His height compared with Pip's, so the screen's Pip heights size him.
@export var height_factor := 1.25
@export_range(0.0, 1.0) var light_strength := 0.5
@export_range(0.0, 1.0) var light_spread := 0.35
## Degrees past a direction's edge Pip has to move before the villager turns, so he doesn't flicker between two.
@export var turn_margin := 10.0
## The conversation (in lines_file) that plays when Pip talks to him.
@export var conversation := "mole_hypnotised"
## The lines file his conversations come from.
@export_file("*.txt") var lines_file := DialogueBox.LINES_FILE
## How close Pip's feet must be to talk, in Pip-heights along the ground.
@export var talk_range := 1.1
## His id for npc flags and the quest log (lines/quests.txt). Empty: his node name in snake_case ("Mole" -> mole).
@export var npc_id := ""
## How close Pip can walk to him, in Pip-heights along the ground: he stands in Pip's way.
@export var block_radius := 0.6

@export_group("Live 3D")
## A Meshy .glb (Mixamo rig) to draw him live in 3D with Pip's look. Empty keeps the rendered sheets.
@export var live_model: PackedScene
## Scales the model so his height compared with Pip's is right.
@export var live_model_scale := 3.37
## Where his eyes are on the model (bind pose, the .glb's own units), and the way each looks, for the swirls
## he has while hypnotised. Empty: no swirls.
@export var live_eyes := PackedVector3Array()
@export var live_eyes_facing := PackedVector3Array()
## The swirls' width, in the model's units.
@export var live_eye_size := 0.1
## The model's looping walk, the clip whose first frame is his standing pose, and the spine bone his idle
## breathes on. The defaults suit a Meshy model with the Mixamo rig (the mole).
@export var live_walk_clip := "Walking"
@export var live_idle_clip := "Agree_Gesture"
@export var live_breath_bone := "mixamorig_Spine1"
## A skin to paint the model with instead of its own texture (the creature kit's skins). Empty: its own.
@export var live_skin: Texture2D
## Line thickness in the model's own units (Pip's 0.022 divided by live_model_scale keeps his line width).
@export var live_line_thickness := 0.0065

@export_group("Kit creature")
## A creature from the kit: a folder in assets/creatures/ holding <name>_live.glb. Takes the place of live_model,
## and height_factor sets how tall it stands.
@export var creature := ""
## A skin from the creature's skins/ folder (same UVs, another base colour). Empty: the model's own.
@export_file("*.png") var skin := ""
## Multiplied over the skin.
@export var tint := Color.WHITE
## Tint by area: the fur, belly and markings each take their own colour (a muddy green toad with a reddish
## belly), carrying the skin's own light and dark. Fur and belly are found from the skin by colour; a painted
## mask (red fur, green belly, blue markings, on the model's UVs) picks them by hand instead and adds markings.
@export var tint_by_area := false
@export var fur_colour := Color(0.42, 0.45, 0.27)
@export var belly_colour := Color(0.72, 0.42, 0.33)
@export var marking_colour := Color(0.3, 0.24, 0.16)
@export var area_mask: Texture2D
## How far from the fur's own colour still counts as fur. 0: found from the skin.
@export_range(0.0, 0.6, 0.01) var fur_reach := 0.0
## The build, on the pose (rigged creatures only): head size, belly round the waist, arm length.
@export_range(0.6, 1.6, 0.01) var build_head := 1.0
@export_range(0.6, 1.6, 0.01) var build_belly := 1.0
@export_range(0.6, 1.6, 0.01) var build_arms := 1.0
## Props from assets/creatures/props/. Each sits where it fits this creature (in its hand, on its head...,
## KitFit) unless set by hand, and its Nudge settings move, turn and size it from there.
@export var props: Array[KitProp] = []

## A sleeper (the dozing ox): an unrigged kit creature that breathes in place and never turns to face Pip. Its
## height_factor is its longest side (it lies down), in Pip's heights.
@export var dozing := false
## Which way a dozing creature faces, in degrees round the up axis (0: the model's own front).
@export var dozing_yaw := 0.0

@export_group("Hypnotised")
## Starts the screen hypnotised (unless he was already woken this run).
@export var hypnotised := false
## The way he stares while hypnotised.
@export_enum("right", "downright", "down", "upright", "up", "downleft", "left", "upleft") var stare := "down"
## The ScreenExit he keeps shut while hypnotised.
@export var guards: NodePath
## How close Pip's fart must be to wake him, in Pip-heights along the ground.
@export var fart_range := 1.8
## Seconds between the fart and him waking, for the smell to arrive.
@export var wake_delay := 0.6
## How close Pip's fart must be to turn him green and make him sick, in Pip-heights (the user, 22 Dec). Dozers sleep through it.
@export var sick_range := 2.2
## The conversation he plays as he wakes, then the one for talking to him after.
@export var conversation_waking := "mole_wakes"
@export var conversation_awake := "mole_awake"
## Where he walks once awake, out of the way (in his parent's space, like his position).
@export var aside_at := Vector2.ZERO
## His walking speed, in Pip-heights per second.
@export var walk_speed := 0.8

## The most room a woken guard takes up, in Pip-heights (THE-239: the drummer still sealed the pool's path from aside).
const ASIDE_RADIUS := 0.3

## Villagers woken this run, by screen and name, so a screen loaded again remembers.
static var _woken := {}

## Pip's height in the live viewport's units: his FRAME_HEIGHT (245px) at the frame's 50px a unit (320px over
## orthographic size 6.4), so a kit creature 1 Pip tall draws as tall as he does.
const PIP_UNITS := 245.0 / 50.0
const KIT_DIR := "res://assets/creatures/"

## Directions with rendered sheets; the left-hand ones are mirrored (as Pip's).
const SECTORS := ["right", "downright", "down", "downright", "right", "upright", "up", "upright"]

var facing := "down"
## Read by the shared reflection script; a standing villager makes no rings.
var gait := "idle"
var screen: Screen
var _sector := 2
var _pip: Node2D
var _box: DialogueBox
var state := State.AWAKE
var _walking_to: Variant = null
## False while a cutscene walks him (walk_to): reaching the spot then doesn't open the exit he guards.
var _walk_opens_exit := true
var _sway: Tween
var _live: VillagerLive3D
## Where he faces on the ground, for the live model (screen x, and screen y meaning toward the camera).
var _heading := Vector2.DOWN
var _met := false
var _sick_until := 0          # ms; he has caught one of Pip's farts (NpcSick)
var _greeted := -1000000      # ms; when Pip last said hello to him
var _greeting := false

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"villagers")
	screen = _find_screen()
	if screen == null and get_tree().current_scene == self and not Engine.is_editor_hint():
		# Run on its own (a creature scene opened and played): stand him on a painted screen, centred.
		_stand_on_preview_screen.call_deferred()
	_build_live()
	if hypnotised:
		if _woken.has(_key()):
			position = aside_at
		else:
			state = State.HYPNOTISED
	if screen != null:
		_pip = screen.get_node_or_null("World/Pip") as Node2D
		_apply_depth_scale()
		var light := Pip.light_material(screen, light_strength, light_spread)
		if light != null:
			light.set_shader_parameter("feet", global_position)
			sprite.material = light
	if _pip != null and _pip.has_signal("farted"):
		_pip.connect("farted", _on_pip_farted)
	_set_exit_open(state == State.AWAKE)
	if state == State.HYPNOTISED:
		GameState.set_npc_flag(npc(), "seen")
		_stare()
	else:
		_face_pip(true)



## Builds the live 3D model (VillagerLive3D) from `creature` or `live_model`. Its own function so the debug menu can
## swap a kit creature's model (original or cel) while the game runs.
func _build_live() -> void:
	if creature != "":
		var path := KIT_DIR + "%s/%s_live.glb" % [creature, creature]
		if ResourceLoader.exists(path):
			live_model = load(path) as PackedScene
		else:
			push_warning("Villager: no kit creature at %s" % path)
	if live_model != null:
		_live = VillagerLive3D.new()
		_live.name = "Live3D"
		_live.model = live_model
		_live.model_scale = live_model_scale
		if creature != "":
			_kit_options(_live)
			# As Pip's (FRAME_HEIGHT 245, sprite offset -117), grown with the frame by height_factor.
			frame_height = 245.0 * height_factor
			sprite.offset = Vector2(0, -117.0 * height_factor)
		_live.frame = roundi(320.0 * height_factor)
		_live.eyes = live_eyes
		_live.eyes_facing = live_eyes_facing
		_live.eye_size = live_eye_size
		var kit_eyes := KitEyes.of(creature)
		if live_eyes.is_empty() and not kit_eyes.is_empty():
			_live.eyes = PackedVector3Array(kit_eyes["eyes"])
			_live.eyes_facing = PackedVector3Array(kit_eyes["facing"])
			_live.eye_size = kit_eyes["eye_size"]
			_live.eye_guard = kit_eyes.get("eye_guard", 0.62)
		if screen != null:
			_live.elevation = screen.camera_elevation
		_live.walk_clip = live_walk_clip
		_live.idle_clip = live_idle_clip
		_live.breath_bone = live_breath_bone
		if live_skin != null:
			_live.skin = live_skin
		_live.line_thickness = live_line_thickness * float(KitCreature.LINE_SCALE.get(creature, 1.0))
		add_child(_live)
		sprite.sprite_frames = _live.make_frames(sprite.sprite_frames)


## Debug menu: puts another kit creature (a folder in assets/creatures/) on this villager now, rebuilding its live model.
func swap_creature(new_creature: String) -> void:
	if creature == "" or new_creature == creature:
		return
	if not ResourceLoader.exists(KIT_DIR + "%s/%s_live.glb" % [new_creature, new_creature]):
		return
	creature = new_creature
	if _live != null:
		remove_child(_live)
		_live.queue_free()
		_live = null
	_build_live()


## Hands the kit creature's inspector options to its live model.
func _kit_options(live: VillagerLive3D) -> void:
	live.fit_height = height_factor * PIP_UNITS
	live.creature_name = creature
	if dozing:
		live.static_breath = 0.018
		live.fit_longest = true
		live.turn_speed = 0.0
		live.initial_yaw = deg_to_rad(dozing_yaw)
	if skin != "":
		live.skin = load(skin) as Texture2D
	live.tint = tint
	if tint_by_area:
		live.areas = {"fur": fur_colour, "belly": belly_colour, "marking": marking_colour if area_mask else
				Color(1, 1, 1, 0), "mask": area_mask, "reach": fur_reach}
	var build := {"Head": Vector3.ONE * build_head, "Spine01": Vector3(build_belly, 1.0, build_belly),
		"LeftArm": Vector3(1.0, build_arms, 1.0), "RightArm": Vector3(1.0, build_arms, 1.0)}
	if not (build_head == 1.0 and build_belly == 1.0 and build_arms == 1.0):
		live.bone_scales = build
	for prop in props:
		var path := KIT_DIR + "props/%s.glb" % prop.prop if prop else ""
		if prop == null or not ResourceLoader.exists(path):
			push_warning("Villager: skipped prop %s" % (prop.prop if prop else "(empty)"))
			continue
		live.props.append([load(path), prop])


func _process(delta: float) -> void:
	if not _met and _pip != null and in_talk_range():
		_met = true
		if not GameState.get_npc_flag(npc(), "met"):
			GameState.set_npc_flag(npc(), "met")
	match state:
		State.AWAKE:
			if _walking_to != null:
				_walk(delta)
			else:
				_face_pip(false)
	if _live != null:
		_live.step(_heading, "walk" if _walking_to != null else "idle", sprite.speed_scale, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and not event.is_echo() and _box == null and state != State.WAKING \
			and _walking_to == null and not Cutscene.running and in_talk_range():
		get_viewport().set_input_as_handled()
		_hello_then(conversation if state == State.HYPNOTISED else conversation_awake)


## Pip says hello, he starts, and then they talk (THE-251). Not each time: only when it has been a while.
func _hello_then(id: String) -> void:
	if _greeting:
		return
	if id != "" and state == State.AWAKE and Time.get_ticks_msec() - _greeted > NpcReact.GREET_AGAIN_S * 1000.0:
		_greeted = Time.get_ticks_msec()
		_greeting = true
		_pip.set("talking", true)
		PipVoice.hello(self, 1)
		_hop()
		await get_tree().create_timer(NpcReact.GREET_S).timeout
		_greeting = false
		_pip.set("talking", false)
		if Cutscene.running or ScreenChanger.busy or _box != null:
			return
	_talk(id)


## Whether a point (screen space) is too close to stand on: Screen.is_walkable asks every villager.
func blocks(point: Vector2) -> bool:
	if screen == null:
		return false
	var to := point - global_position
	var vf: Variant = _pip.get("vertical_factor") if _pip != null else null
	to.y /= vf if vf != null else 1.0
	var berth := block_radius
	if not guards.is_empty() and state != State.HYPNOTISED:
		berth = minf(berth, ASIDE_RADIUS)  # he has stopped guarding the way, so he mustn't fill it from where he stands aside
	return to.length() < berth * screen.height_at(global_position.y)


## Whether Pip is close enough to talk: ground distance between their feet, in Pip-heights.
func in_talk_range() -> bool:
	if ScreenChanger.busy:
		return false
	var d := pip_distance()
	return d >= 0.0 and d <= talk_range


## Ground distance between his feet and Pip's, in Pip-heights at his depth (the measure his ranges use).
## -1 when there's no Pip or screen to measure on.
func pip_distance() -> float:
	if _pip == null or screen == null:
		return -1.0
	var to := _pip.global_position - global_position
	var vf: Variant = _pip.get("vertical_factor")
	to.y /= vf if vf != null else 1.0
	return to.length() / screen.height_at(global_position.y)


## He reached the spot he was walking to (walk_to, or aside after waking).
signal arrived


## Walks him to a point in his parent's space at walk_speed, for a cutscene (Cutscene). He goes straight there,
## with no walk-area check, and `arrived` fires when he's there. Only an awake villager walks.
func walk_to(point: Vector2) -> void:
	_walking_to = point
	_walk_opens_exit = false


## Walking aside after waking (MoleMusic holds the full track until he's there).
func is_walking() -> bool:
	return _walking_to != null


## A conversation with him is open, or Pip's hello is about to open one.
func is_talking() -> bool:
	return _box != null or _greeting


func _talk(id: String) -> void:
	if id == "":
		return
	# In the lower half of the screen the box would cover him and Pip, so it goes along the top.
	_box = DialogueBox.open(get_tree(), id, global_position.y > 540.0, lines_file)
	if _box == null:
		return
	# Hypnotised, he doesn't look round.
	if state != State.HYPNOTISED:
		_face_pip(true)
	_pip.set("talking", true)
	if _pip.has_method("face_point"):
		_pip.call("face_point", _pip.get_parent().to_local(global_position))
	await _box.finished
	_box = null
	_pip.set("talking", false)
	GameState.set_npc_flag(npc(), "talked", int(GameState.get_npc_flag(npc(), "talked", 0)) + 1)


## Pip farted somewhere. Close enough, and he wakes; awake already, he is sick.
func _on_pip_farted(at: Vector2) -> void:
	if screen == null:
		return
	if state == State.AWAKE:
		var d := pip_distance()
		if d >= 0.0 and d <= sick_range:
			be_sick(randf_range(0.2, 0.6))
	if state != State.HYPNOTISED:
		return
	var to := at - global_position
	var vf: Variant = _pip.get("vertical_factor")
	to.y /= vf if vf != null else 1.0
	if to.length() <= fart_range * screen.height_at(global_position.y):
		_wake()


## The wake-up: a beat for the smell to reach him, his wake animation, his waking lines (Pip held still
## throughout), then he walks aside and the exit opens.
func _wake() -> void:
	state = State.WAKING
	_woken[_key()] = true
	GameState.set_npc_flag(npc(), "woken")
	_pip.set("talking", true)
	await get_tree().create_timer(wake_delay).timeout
	if _sway:
		_sway.kill()
	if _live != null:
		_live.set_swirl(false, true)
	sprite.rotation = 0.0
	sprite.speed_scale = 1.0
	_face_pip(true)
	var anim := "wake_" + facing
	if sprite.sprite_frames.has_animation(anim):
		sprite.sprite_frames.set_animation_loop(anim, false)
		sprite.play(anim)
		await sprite.animation_finished
	else:
		await _hop()
	if _live != null and not dozing:   # what woke him has reached his stomach
		be_sick()
		await get_tree().create_timer(SickClip.LENGTH - 0.6).timeout
	_pip.set("talking", false)
	state = State.AWAKE
	_greeted = Time.get_ticks_msec()   # they have met: no hello straight after this
	await _talk(conversation_waking)
	_walking_to = aside_at


## He goes green and brings it back up, `after` seconds from now. Nothing waits for it.
func be_sick(after := 0.0) -> void:
	if _live == null or dozing or Time.get_ticks_msec() < _sick_until or not is_visible_in_tree():
		return
	_sick_until = Time.get_ticks_msec() + int((after + NpcSick.LASTS) * 1000.0)
	await get_tree().create_timer(maxf(after, 0.01)).timeout
	if not is_inside_tree() or _live == null or _live.body() == null:
		return
	_live.act("sick")
	NpcSick.start(_live.body(), _live.tall())


## Stand-in for the wake-up animation: a startled hop, scaling about his feet.
func _hop() -> void:
	var rest := sprite.position
	var tween := create_tween()
	tween.tween_property(sprite, "position", rest + Vector2(0, -60), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position", rest, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.35)
	await tween.finished


## Hypnotised: his stare, slowed and swaying until he has a hypnotised loop of his own.
func _stare() -> void:
	var sector := ["right", "downright", "down", "downleft", "left", "upleft", "up", "upright"].find(stare)
	_sector = maxi(sector, 0)
	facing = SECTORS[_sector]
	sprite.flip_h = _live == null and _sector >= 3 and _sector <= 5
	_heading = Vector2.from_angle(_sector * PI / 4.0)
	if _live != null:
		_live.set_swirl(true)
	var anim := "hypnotised_" + facing
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
		return
	sprite.play("idle_" + facing)
	sprite.speed_scale = 0.4
	_sway = create_tween().set_loops()
	_sway.tween_property(sprite, "rotation", deg_to_rad(2.5), 1.6).set_trans(Tween.TRANS_SINE)
	_sway.tween_property(sprite, "rotation", deg_to_rad(-2.5), 1.6).set_trans(Tween.TRANS_SINE)


## Walks toward _walking_to on the ground (no walk-area check: aside_at is placed by hand), then opens the exit.
func _walk(delta: float) -> void:
	var target: Vector2 = _walking_to
	var to := target - position
	if to.length() < 2.0:
		position = target
		_walking_to = null
		if _walk_opens_exit:
			_set_exit_open(true)
		_walk_opens_exit = true
		_face_pip(true)
		arrived.emit()
		return
	var vf: Variant = _pip.get("vertical_factor") if _pip != null else null
	var squash: float = vf if vf != null else 1.0
	var ground := Vector2(to.x, to.y / squash)
	_turn_to(ground, false)
	var anim := "walk_" + facing
	if sprite.animation != anim:
		sprite.play(anim)
	var height := screen.height_at(position.y) if screen != null else frame_height
	var dir := ground.normalized()
	var step := Vector2(dir.x, dir.y * squash) * height * walk_speed * delta
	position = target if step.length() >= to.length() else position + step
	_apply_depth_scale()
	if sprite.material is ShaderMaterial:
		(sprite.material as ShaderMaterial).set_shader_parameter("feet", global_position)


func _set_exit_open(open: bool) -> void:
	if guards.is_empty():
		return
	var exit := get_node_or_null(guards) as ScreenExit
	if exit != null:
		exit.open = open


func _apply_depth_scale() -> void:
	if screen == null:
		return
	var s := screen.height_at(position.y) * height_factor / frame_height
	scale = Vector2(s, s)


## His id for npc flags and quests.
func npc() -> String:
	return npc_id if npc_id != "" else String(name).to_snake_case()


func _key() -> String:
	return "%s:%s" % [screen.scene_file_path if screen != null else "", name]


## Turns toward Pip. Up and down the screen is foreshortened, so the screen offset is stretched back
## by Pip's vertical_factor before its angle is read.
func _face_pip(force: bool) -> void:
	if _pip == null:
		sprite.play("idle_" + facing)
		return
	var to := _pip.global_position - global_position
	var vf: Variant = _pip.get("vertical_factor")
	to.y /= vf if vf != null else 1.0
	if to.length() < 1.0:
		return
	_turn_to(to, force)
	var anim := "idle_" + facing
	if sprite.animation != anim:
		sprite.play(anim)


## Faces a direction on the ground, holding the current one until it's clearly into the next.
func _turn_to(to: Vector2, force: bool) -> void:
	_heading = to
	var angle := to.angle() / (PI / 4.0)
	var sector := wrapi(roundi(angle), 0, 8)
	if not force and sector != _sector:
		# Keep the current direction until it's clearly into the next one.
		var off := absf(wrapf(angle - _sector, -4.0, 4.0))
		if off < 0.5 + turn_margin / 45.0:
			sector = _sector
	if force or sector != _sector:
		_sector = sector
		facing = SECTORS[sector]
		sprite.flip_h = _live == null and sector >= 3 and sector <= 5


## Run as the main scene, he has no screen to size or light him and would sit at the corner of an empty
## window. Puts a Wickwater screen under him instead and stands him mid-ground, then re-runs his setup.
func _stand_on_preview_screen() -> void:
	var packed := load(PREVIEW_SCREEN) as PackedScene
	if packed == null:
		return
	var scr := packed.instantiate()
	var root := get_tree().root
	root.add_child(scr)
	root.remove_child(self)
	scr.get_node("World").add_child(self)
	get_tree().current_scene = scr
	position = PREVIEW_FEET
	screen = _find_screen()
	_pip = screen.get_node_or_null("World/Pip") as Node2D
	_apply_depth_scale()
	var light := Pip.light_material(screen, light_strength, light_spread)
	if light != null:
		light.set_shader_parameter("feet", global_position)
		sprite.material = light
	_face_pip(true)


func _find_screen() -> Screen:
	var node := get_parent()
	while node:
		if node is Screen:
			return node
		node = node.get_parent()
	return null
