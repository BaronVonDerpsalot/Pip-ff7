extends Node2D
## Fart flight. One button, gravity and scrolling obstacles: each fart lifts Pip over the marsh, between reed clumps
## and hanging willow fronds, with herons gliding in later on. WIN_REEDS clumps win it; after that he can carry on for
## an encore, which has no end but a splash. He shrugs off BUMPS knocks (reeds, herons or the water) a go, more in easy
## mode; the one after that puts him in the marsh.
## Pip is his live model (PipLive3D), turned side-on, playing his fart action on every flap. The marsh, the clouds, the reeds,
## the willow and the herons are a 3D world behind him (FlightWorld), lined up so what he can hit is what you see.
## Started by the beetle on the boardwalk (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: fart or talk starts, flaps and plays again; ui_cancel leaves from the cards (held, it leaves at any time:
## MinigameLink).

const PASS_SOUND := preload("res://assets/minigames/platformer/kenney/coin.ogg")
const BUMP_SOUND := preload("res://assets/minigames/platformer/kenney/land.ogg")
const SKIP_SOUND := preload("res://assets/audio/skim/skip_1.ogg")
const SPLASH_SOUND := preload("res://assets/audio/skim/plop.ogg")
const SIZE := Vector2(1920, 1080)

## Reed clumps that win the game.
const WIN_REEDS := 20
## Reeds, encore and all, that the beetle has special words for.
const GREAT_REEDS := 30
## Knocks he shrugs off in one go.
const BUMPS := 2
const EASY_BUMPS := 4
## Seconds nothing can knock him after a bump.
const SAFE_TIME := 1.4
## Seconds a card ignores the flap buttons, so mashing them doesn't skip it.
const CARD_GUARD := 0.8
const INK := Color(0.16, 0.1, 0.09)
## The best score, kept in the save.
const BEST_FLAG := "fart_flight_best"
const DONE_FLAG := "fart_flight_done"

## Pixels per second squared pulling him down, and the speed one fart sets him rising at.
@export var gravity := 2600.0
@export var lift := 900.0
## How fast the marsh scrolls, at the start and at its fastest.
@export var scroll_speed := 385.0
@export var max_scroll_speed := 680.0
## Gap between the reeds and the fronds, at the start and at its tightest.
@export var gap := 375.0
@export var min_gap := 262.0
## Pixels between obstacle pairs.
@export var spacing := 620.0
## The furthest one gap can sit above or below the last.
@export var max_climb := 280.0
## Score from which herons start gliding in.
@export var herons_from := 6
## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0
## Flies itself (for checking the scene without a pad, and for probes): farts whenever he sinks below the next gap.
@export var autopilot := false

const PIP_X := 520.0
const PIP_RADIUS := 52.0
const WATER_Y := 1010.0
## Half the width of a clump or curtain, and how much of Pip's circle counts against them (his edges are forgiven).
const HALF_WIDTH := 55.0
const REACH := PIP_RADIUS * 0.85
## Where he hovers under the first card and dances over the winning one, as a share of the screen's height.
const READY_HEIGHT := 0.2
const HOP := 0.45                ## how hard he farts on the winner's card, of a flying fart

var _rng := RandomNumberGenerator.new()
var _live: PipLive3D
var _pip: Sprite2D
var _vel := 0.0
var _hops := 0
## ready (the first card), flying, won, down, leaving
var _state := "ready"
var _score := 0
var _best := 0
var _bumps := BUMPS        # knocks he can still shrug off
var _safe := 0.0           # seconds left in which nothing knocks him
var _encore := false
var _pad := false          # whether the player last touched a pad: prompts follow
var _time := 0.0           # stops with the pause menu, unlike the clock
var _card_at := 0.0        # when the card now up came up
var _last_gap := SIZE.y / 2.0
var _herons_seen := false
var _scroll := 0.0
var _next_pair := 0.0
var _pairs: Array[Dictionary] = []    # {x, gap_y, gap, passed}
var _herons: Array[Dictionary] = []   # {pos, speed, flap}
var _heron_timer := 0.0
var _fart_time := 10.0
var _world: FlightWorld
var _label: Label
var _big: Label
var _hint: Label
var _note: Label           # a word at the top as it happens: a bump, the first heron
var _note_left := 0.0
var _card: Panel           # the dark backing behind the words of a card
var _voice: Babble


func _ready() -> void:
	_rng.randomize()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = not Input.get_connected_joypads().is_empty()
	_world = FlightWorld.new()
	add_child(_world)

	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.scale = Vector2.ONE * 0.75
	_pip.offset = Vector2(0, -50)  # his middle, not his feet, sits on the flight line
	add_child(_pip)

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(52, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_note = _make_label(52, 14)
	_note.position = Vector2(0, 120)
	_note.size = Vector2(SIZE.x, 80)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_note)
	_card = Panel.new()
	_card.position = Vector2(400, 350)
	_card.size = Vector2(1120, 460)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(INK, 0.8)
	back.set_corner_radius_all(36)
	_card.add_theme_stylebox_override("panel", back)
	layer.add_child(_card)
	_big = _make_label(68, 18)
	_big.position = Vector2(0, 385)
	_big.size = Vector2(SIZE.x, 100)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_hint = _make_label(40, 14)
	_hint.position = Vector2(0, 505)
	_hint.size = Vector2(SIZE.x, 280)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_hint)
	_voice = Babble.new()
	add_child(_voice)
	_reset()


func _reset() -> void:
	_state = "ready"
	_vel = 0.0
	_score = 0
	_bumps = _bumps_allowed()
	_safe = 0.0
	_encore = false
	_herons_seen = false
	_last_gap = SIZE.y / 2.0
	for thing in _pairs + _herons:
		(thing["node"] as Node3D).queue_free()
	_pairs.clear()
	_herons.clear()
	_heron_timer = 0.0
	_next_pair = SIZE.x + 200.0
	_pip.position = Vector2(PIP_X, SIZE.y * READY_HEIGHT)
	_pip.rotation = 0.0
	_pip.modulate.a = 1.0
	_say("", 0.0)
	_refresh()


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or ScreenChanger.busy or _state == "leaving":
		return
	if event.is_action_pressed("ui_cancel") and _state != "flying" and MinigameLink.active():
		_state = "leaving"
		MinigameLink.leave()
		return
	if not (event.is_action_pressed("fart") or event.is_action_pressed("talk")):
		return
	if _state in ["won", "down"] and _time - _card_at < CARD_GUARD:
		return
	match _state:
		"down":
			_reset()
			_go()
		"won":
			_encore = true
			_bumps = _bumps_allowed()
			_next_pair = SIZE.x + 200.0
			_go()
		"ready":
			_go()
	_flap()


func _bumps_allowed() -> int:
	return EASY_BUMPS if MinigameAssist.easy() else BUMPS


func _go() -> void:
	if _score == 0:
		_bumps = _bumps_allowed()  # easy mode may have changed on the card
	_state = "flying"
	_refresh()


func _flap() -> void:
	_vel = -lift
	_fart_time = 0.0
	_live.restart()
	_puff()
	_play(PipSounds.fart_stream(), _rng.randf_range(0.9, 1.35), -4.0)
	_rumble()


func _play(stream: AudioStream, pitch := 1.0, volume := 0.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)  # after a hitch he carries on, instead of jumping into the reeds
	_time += delta
	# Pip faces right, plays the fart on each flap and his idle in between.
	_fart_time += delta
	var gait := "fart" if _fart_time < _live.clip_length(PipLive3D.FART_CLIP) else "idle"
	_live.step(Vector2(1, 0.25), gait, 1.0, delta)
	_note_left = maxf(0.0, _note_left - delta)
	_note.modulate.a = minf(1.0, _note_left * 3.0)

	var speed := minf(max_scroll_speed, scroll_speed + _score * 7.0)
	match _state:
		"ready":
			_pip.position.y = SIZE.y * READY_HEIGHT + sin(_time * 3.3) * 14.0
			_scroll += delta * speed * 0.4
		"flying", "won":
			_scroll += delta * speed
			_fall(delta)
			_move(delta, speed)
			if _state == "won":
				# Little hops, so he stays in the picture, and a loop on every fourth.
				if _pip.position.y > SIZE.y * READY_HEIGHT + 40.0 and _vel > 0.0:
					_flap()
					_vel = -lift * HOP
					_hops += 1
				if _hops % 4 == 0 and _hops > 0:
					_pip.rotation = -TAU * smoothstep(0.0, 1.0, inverse_lerp(-lift * HOP, lift * HOP, _vel))
			else:
				_spawn(speed)
				if autopilot:
					_steer()
				_check_knocks(delta)
		"down":
			if _pip.position.y < WATER_Y - 10.0:
				_vel += gravity * delta
				_pip.position.y = minf(_pip.position.y + _vel * delta, WATER_Y - 10.0)
				if _pip.position.y >= WATER_Y - 10.0:
					_play(SPLASH_SOUND)
			_pip.rotation = lerp_angle(_pip.rotation, 1.2, 6.0 * delta)
	_world.show_flight(_scroll, _time, _pairs, _herons)


func _fall(delta: float) -> void:
	_vel += gravity * delta
	_pip.position.y += _vel * delta
	_pip.rotation = lerp_angle(_pip.rotation, clampf(_vel / 1800.0, -0.35, 0.9), 10.0 * delta)
	if _pip.position.y < PIP_RADIUS:
		_pip.position.y = PIP_RADIUS
		_vel = maxf(_vel, 0.0)


## Knocks: he shrugs off the first few, and for a moment after each nothing can touch him.
func _check_knocks(delta: float) -> void:
	_safe = maxf(0.0, _safe - delta)
	_pip.modulate.a = 1.0
	if _safe > 0.0:
		_pip.modulate.a = 0.6 if GameSettings.reduce_flashing else 0.65 + 0.3 * sin(_time * 18.0)
	var wet := _pip.position.y + PIP_RADIUS > WATER_Y
	if not wet and (_safe > 0.0 or not _hits()):
		return
	if _safe <= 0.0:
		if _bumps <= 0:
			_down()
			return
		_bumps -= 1
		_safe = SAFE_TIME
		_say("Bump! No more to spare." if _bumps == 0 else "Bump! One more to spare." if _bumps == 1 else "Bump! %d more to spare." % _bumps)
		_play(SKIP_SOUND if wet else BUMP_SOUND)
		Feel.rumble(&"hit")
		Feel.shake(0.25)
		_refresh()
	if wet:  # the water throws him back up, like a skimmed stone
		_pip.position.y = WATER_Y - PIP_RADIUS
		_vel = -lift


func _spawn(speed: float) -> void:
	if _next_pair <= SIZE.x + 160.0:
		var g := maxf(min_gap, gap - _score * 3.0)
		var y := clampf(_rng.randf_range(_last_gap - max_climb, _last_gap + max_climb), 180.0 + g / 2.0, WATER_Y - 90.0 - g / 2.0)
		_last_gap = y
		_pairs.append({"x": SIZE.x + 160.0, "gap_y": y, "gap": g, "passed": false, "node": _world.clump(y - g / 2.0, y + g / 2.0)})
		_next_pair += spacing
	if _score >= herons_from and _heron_timer <= 0.0:
		_send_heron(speed)


## Sends a heron that meets Pip halfway between two clumps, off to one side of the straight way through, so there
## is always room to miss it. Waits if no such place is the right distance off.
func _send_heron(speed: float) -> void:
	for i in _pairs.size() - 1:
		var middle: float = (_pairs[i]["x"] + _pairs[i + 1]["x"]) / 2.0 - PIP_X
		if middle < 900.0 or middle > 1150.0:
			continue
		var way: float = (_pairs[i]["gap_y"] + _pairs[i + 1]["gap_y"]) / 2.0
		var off := _rng.randf_range(170.0, 260.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		if way + off < 110.0 or way + off > WATER_Y - 130.0:
			off = -off
		var from := SIZE.x + 120.0
		_herons.append({"pos": Vector2(from, way + off), "speed": speed * (from - PIP_X) / middle, "flap": 0.0, "node": _world.heron()})
		_heron_timer = _rng.randf_range(2.5, 5.0)
		if not _herons_seen:
			_herons_seen = true
			_say("Mind the herons!")
		return


## Moves the clumps and herons along, and counts the clumps he has left behind.
func _move(delta: float, speed: float) -> void:
	_next_pair -= delta * speed
	_heron_timer -= delta
	for p in _pairs:
		p["x"] -= delta * speed
		if _state == "flying" and not p["passed"] and p["x"] < PIP_X - HALF_WIDTH - REACH:
			p["passed"] = true
			_pass()
	_pairs = _pairs.filter(func(p: Dictionary) -> bool: return _still_here(p, p["x"]))
	for h in _herons:
		h["pos"] = (h["pos"] as Vector2) + Vector2(-h["speed"] * delta, sin(h["flap"]) * 40.0 * delta)
		h["flap"] += delta * 7.0
	_herons = _herons.filter(func(h: Dictionary) -> bool: return _still_here(h, (h["pos"] as Vector2).x))


## Off the left edge, a clump or heron goes, and its model with it.
func _still_here(thing: Dictionary, x: float) -> bool:
	if x > -200.0:
		return true
	(thing["node"] as Node3D).queue_free()
	return false


func _pass() -> void:
	_score += 1
	if _score > _best:
		_best = _score
		GameState.set_flag(BEST_FLAG, _best)
	# A little higher each time, up to an octave at the win.
	_play(PASS_SOUND, pow(2.0, minf(_score, WIN_REEDS) / WIN_REEDS) * 0.8, -6.0)
	if _score == WIN_REEDS and not _encore:
		_win()
		return
	_refresh()
	HudPop.pop(_label)
	var word := "" if _encore else HudPop.milestone(_score, WIN_REEDS)
	if word != "":
		_say(word)


## He dances on over the card, out of reach of everything.
func _win() -> void:
	MinigameLink.went_by(_score, WIN_REEDS, GREAT_REEDS)
	_state = "won"
	_hops = 0
	_card_at = _time
	_safe = 0.0
	_pip.modulate.a = 1.0
	_say("", 0.0)
	GameState.set_flag(DONE_FLAG)
	_voice.say("villager", "He did it! On nothing but wind!", "happy")
	WinFlourish.throw(self)
	Feel.rumble(&"heavy")
	_refresh()


func _steer() -> void:
	var target := SIZE.y * 0.5
	for p in _pairs:
		if p["x"] + 60.0 > PIP_X - PIP_RADIUS:
			target = p["gap_y"] + p["gap"] * 0.2
			break
	if _pip.position.y > target and _vel > -lift * 0.3:
		_flap()


## Circle (Pip) against each obstacle's boxes and each heron's body.
func _hits() -> bool:
	var c := _pip.position
	for p in _pairs:
		var half := HALF_WIDTH
		var top := Rect2(p["x"] - half, -100.0, half * 2.0, p["gap_y"] - p["gap"] / 2.0 + 100.0)
		var bottom := Rect2(p["x"] - half, p["gap_y"] + p["gap"] / 2.0, half * 2.0, SIZE.y)
		for r in [top, bottom]:
			var nearest := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
			if nearest.distance_to(c) < REACH:
				return true
	for h in _herons:
		if (h["pos"] as Vector2).distance_to(c) < PIP_RADIUS + 40.0:
			return true
	return false


func _down() -> void:
	MinigameLink.went_by(_score, WIN_REEDS, GREAT_REEDS)
	_state = "down"
	_card_at = _time
	_vel = 0.0
	_pip.modulate.a = 1.0
	_say("", 0.0)
	if _pip.position.y + PIP_RADIUS <= WATER_Y:
		_play(BUMP_SOUND)  # and the splash when he lands
	Feel.shake(0.4)
	Feel.vibrate(0.4, 0.9, 0.35)
	_refresh()


func _puff() -> void:
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.amount = 18
	puff.lifetime = 1.0
	puff.explosiveness = 0.95
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 14.0
	puff.direction = Vector2(-1, 0.8)
	puff.spread = 35.0
	puff.initial_velocity_min = 120.0
	puff.initial_velocity_max = 260.0
	puff.gravity = Vector2(-200, -20)  # the cloud stays behind as the marsh scrolls past
	puff.damping_min = 60.0
	puff.damping_max = 90.0
	puff.scale_amount_min = 0.9
	puff.scale_amount_max = 2.0
	var blob := Gradient.new()
	blob.set_color(0, Color.WHITE)
	blob.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = blob
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 48
	soft.height = 48
	puff.texture = soft
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.42, 0.75))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	puff.color_ramp = fade
	puff.position = _pip.position + Vector2(-38, 22)
	add_child(puff)
	move_child(puff, _pip.get_index())
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## A short thump and flutter per fart, a cut-down of Pip's own fart rumble.
func _rumble() -> void:
	if rumble <= 0.0:
		return
	Feel.vibrate(0.5 * rumble, 0.8 * rumble, 0.12)


func _say(text: String, seconds := 1.6) -> void:
	_note.text = text
	_note_left = seconds


# --- Words ---

func _refresh() -> void:
	_label.text = "Reeds: %d%s     Bumps to spare: %d" % [_score, "" if _encore else " / %d" % WIN_REEDS, _bumps]
	if _best > 0:
		_label.text += "     Best: %d" % _best
	_card.visible = _state in ["ready", "won", "down"]
	var again := "\n\n%s: %%s" % _flap_names()
	if MinigameLink.active():
		again += "     %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc")
	match _state:
		"ready":
			_big.text = "Fart to fly!"
			_hint.text = "Every fart lifts Pip. Steer him through the gaps:\n%d clumps of reeds and he's over the marsh.\nHe can shrug off %d bumps." % [
				WIN_REEDS, _bumps_allowed()] + again % "fart"
		"won":
			_big.text = "Over the marsh!"
			_hint.text = "%s, on nothing but wind." % _clumps(_score) + again % "keep flying"
		"down":
			_big.text = "Splash!"
			_hint.text = "%s cleared." % _clumps(_score) + again % "fly again"
		_:
			_big.text = ""
			_hint.text = ""


## The buttons or keys that flap, as the player has them set.
func _flap_names() -> String:
	var talk := GameSettings.binding_name(&"talk", _pad).split(" / ")
	var fart := GameSettings.binding_name(&"fart", _pad).split(" / ")[0]
	return "%s or %s" % [fart, "Space" if talk.has("Space") else talk[0]]


func _clumps(n: int) -> String:
	return "1 clump of reeds" if n == 1 else "%d clumps of reeds" % n


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	return l
