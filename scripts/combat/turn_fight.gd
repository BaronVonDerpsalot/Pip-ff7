class_name TurnFight
extends Node2D
## The turn-based half of the combat spike (scenes/combat/turn_based.tscn), Pokémon-style: Pip (from behind,
## bottom left) against the murk blob (top right) on the marsh painting, health boxes, a text line for every
## turn, and four moves in a small menu. Bonk hurts, Puff up raises Pip's defence, Mud flick spoils the blob's aim,
## and Fart is the finisher: it only works once the blob is worn down. Pad first: the stick or d-pad picks a move,
## A (`talk`) chooses it and hurries the text along. Throwaway, for the spike. Run it from the combat spike screen
## (it goes back there when the fight ends), or on its own with F6 (it starts again).

const BG := preload("res://assets/screens/marsh/marsh_willow_bg.jpg")

## The moves: name, and a line for the menu's hint.
const MOVES := [
	["Bonk", "A headbutt. Reliable."],
	["Puff up", "Raises Pip's defence."],
	["Mud flick", "Spoils the blob's aim."],
	["Fart", "The finisher. Wear it down first!"],
]
## Bonk's damage and chance to hit; the fart's damage before the blob is ripe for it.
const BONK_DAMAGE := Vector2i(16, 22)
const BONK_HIT := 0.92
const FART_WEAK := 4
## The fart finishes the blob once its health is at or below this share.
const FART_FINISH_AT := 0.35
## The blob's slam and spit, and its aim. Each mud flick takes MUD_AIM off; each puff up blocks PUFF_BLOCK.
const SLAM_DAMAGE := Vector2i(10, 14)
const SPIT_DAMAGE := Vector2i(6, 9)
const FOE_AIM := 0.9
const MUD_AIM := 0.2
const PUFF_BLOCK := 0.25
const MAX_STAGE := 2
## Letters per second as the text line types out, and how long a finished line waits.
const TEXT_SPEED := 70.0
const TEXT_HOLD := 1.0

## Where they stand (feet) and how big they're drawn.
const PIP_AT := Vector2(500, 770)
const PIP_SCALE := 1.85
const FOE_AT := Vector2(1390, 470)
const FOE_SCALE := 1.5

var pip_hp := Combat.PIP_HP
var foe_hp: int = Combat.FOE["hp"]
var foe_max: int = Combat.FOE["hp"]
var defence := 0
var foe_aim_down := 0

var _pip_live: PipLive3D
var _pip_sprite: Sprite2D
var _pip_gait := "idle"
var _foe_live: CombatFoeLive3D
var _foe_sprite: Sprite2D
var _pip_bar: CombatHpBar
var _foe_bar: CombatHpBar
var _text: Label
var _hint: Label
var _menu: Array[Label] = []
var _menu_box: Control
var _choice := 0
var _choosing := false
var _typing := false
var _skip := false
var _music: Music

signal _confirmed
signal _chosen(move: int)


func _ready() -> void:
	Combat.ensure_actions()
	_music = Music.ensure(self)
	_build()
	_run()


func _process(delta: float) -> void:
	if is_instance_valid(_music):
		_music.drive(3.0)
	# Pip from behind, looking up at the blob; the blob looking back down at him.
	_pip_live.step(Vector2(0.55, -0.85), _pip_gait, 1.0, delta)
	_foe_live.step(Vector2(-0.6, 0.8), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		if _choosing:
			_choosing = false
			_menu_box.visible = false
			_chosen.emit(_choice)
		elif _typing:
			_skip = true
		else:
			_confirmed.emit()
		return
	if not _choosing:
		return
	var col := _choice % 2
	var row := _choice >> 1
	if event.is_action_pressed("move_left"):
		col = 0
	elif event.is_action_pressed("move_right"):
		col = 1
	elif event.is_action_pressed("move_up"):
		row = 0
	elif event.is_action_pressed("move_down"):
		row = 1
	else:
		return
	get_viewport().set_input_as_handled()
	_choice = row * 2 + col
	_show_menu()


## The fight, turn by turn, until someone drops.
func _run() -> void:
	await _say("A murk blob oozes up out of the marsh!")
	while true:
		_say_now("What will Pip do?")
		_choosing = true
		_menu_box.visible = true
		_show_menu()
		var move: int = await _chosen
		await _pip_turn(move)
		if foe_hp <= 0:
			await _foe_splat()
			await _say("The murk blob dispersed! Pip wins.")
			_end("won")
			return
		await _foe_turn()
		if pip_hp <= 0:
			await _say("Pip is pooped… He scurries off to catch his breath.")
			_end("lost")
			return


func _pip_turn(move: int) -> void:
	match move:
		0:
			await _say("Pip used Bonk!")
			await _lunge(_pip_sprite, (FOE_AT - PIP_AT).normalized() * 90.0)
			if randf() < BONK_HIT:
				var dmg := randi_range(BONK_DAMAGE.x, BONK_DAMAGE.y)
				await _hurt_foe(dmg)
				if randf() < 0.25:
					await _say("A good solid bonk!")
			else:
				await _say("Pip bonked thin air!")
		1:
			await _say("Pip used Puff up!")
			if defence >= MAX_STAGE:
				await _say("Pip can't puff up any more!")
				return
			defence += 1
			var t := create_tween()
			t.tween_property(_pip_sprite, "scale", Vector2.ONE * PIP_SCALE * 1.15, 0.18)
			t.tween_property(_pip_sprite, "scale", Vector2.ONE * PIP_SCALE * 1.05, 0.25)
			await t.finished
			await _say("Pip's defence rose!" if defence == 1 else "Pip's defence rose sharply!")
		2:
			await _say("Pip used Mud flick!")
			if foe_aim_down >= MAX_STAGE:
				await _say("The blob is already caked in mud!")
				return
			foe_aim_down += 1
			_flash(_foe_sprite, Color(0.6, 0.45, 0.3))
			await _shake(_foe_sprite)
			await _say("Mud splats where its eyes probably are. Its aim fell!")
		3:
			await _say("Pip used Fart!")
			await _fart()
			if foe_hp <= ceili(foe_max * FART_FINISH_AT):
				await _hurt_foe(foe_hp, false)
				await _say("It's super effective!")
			else:
				await _hurt_foe(FART_WEAK, false)
				await _say("The blob's too fresh to care. Wear it down first!")


func _foe_turn() -> void:
	var roll := randf()
	if roll < 0.12:
		await _say("The murk blob wobbles menacingly.")
		await _wobble()
		return
	var slam := roll < 0.7
	await _say("The murk blob used Sludge slam!" if slam else "The murk blob used Murk spit!")
	await _lunge(_foe_sprite, (PIP_AT - FOE_AT).normalized() * (140.0 if slam else 50.0))
	if randf() >= FOE_AIM - MUD_AIM * foe_aim_down:
		await _say("It missed!" if foe_aim_down == 0 else "Its muddy aim missed!")
		return
	var r := SLAM_DAMAGE if slam else SPIT_DAMAGE
	var dmg := maxi(roundi(randi_range(r.x, r.y) * (1.0 - PUFF_BLOCK * defence)), 1)
	pip_hp = maxi(pip_hp - dmg, 0)
	_pip_bar.value = pip_hp
	_flash(_pip_sprite, Color(2.4, 0.6, 0.5))
	Feel.rumble(&"hurt")
	Feel.hit_stop(0.08)
	Feel.shake(0.45)
	await _shake(_pip_sprite)
	if defence > 0 and randf() < 0.5:
		await _say("Pip's puffed-up fluff softened the blow.")


func _hurt_foe(dmg: int, lunge := true) -> void:
	foe_hp = maxi(foe_hp - dmg, 0)
	_foe_bar.value = foe_hp
	_flash(_foe_sprite)
	Feel.rumble(&"heavy" if foe_hp <= 0 else &"hit")
	Feel.hit_stop(0.12 if foe_hp <= 0 else 0.06)
	Feel.shake(0.6 if foe_hp <= 0 else 0.25)
	var t := create_tween()
	t.tween_property(_foe_live, "squash", -0.3, 0.06)
	t.tween_property(_foe_live, "squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if lunge:
		await _shake(_foe_sprite)
	else:
		await get_tree().create_timer(0.35).timeout
	# The bar slides down before the next line.
	await get_tree().create_timer(0.35).timeout
	_show_menu()


func _end(result: String) -> void:
	Combat.last_result = result
	await get_tree().create_timer(0.6).timeout
	if Combat.return_to != "":
		ScreenChanger.go(Combat.return_to, &"")
	else:
		get_tree().reload_current_scene()


# --- Text ---

## Types a line out, then waits a moment (or for A). A during typing finishes the line at once.
func _say(line: String) -> void:
	_typing = true
	_skip = false
	_text.text = line
	_text.visible_characters = 0
	var shown := 0.0
	while _text.visible_characters < line.length():
		if _skip:
			break
		shown += TEXT_SPEED * get_process_delta_time()
		_text.visible_characters = mini(int(shown), line.length())
		await get_tree().process_frame
	_text.visible_characters = -1
	_typing = false
	var timer := get_tree().create_timer(TEXT_HOLD)
	await _first_of(timer.timeout)


## Waits for a signal, or for A, whichever comes first.
func _first_of(sig: Signal) -> void:
	var done := [false]
	var finish := func() -> void: done[0] = true
	sig.connect(finish, CONNECT_ONE_SHOT)
	_confirmed.connect(finish, CONNECT_ONE_SHOT)
	while not done[0]:
		await get_tree().process_frame
	if sig.is_connected(finish):
		sig.disconnect(finish)
	if _confirmed.is_connected(finish):
		_confirmed.disconnect(finish)


func _say_now(line: String) -> void:
	_text.text = line
	_text.visible_characters = -1


func _show_menu() -> void:
	var ripe := foe_hp <= ceili(foe_max * FART_FINISH_AT)
	for i in _menu.size():
		var label := _menu[i]
		var title: String = MOVES[i][0]
		if i == 3 and ripe:
			title += " ★"
		label.text = ("▶ " if i == _choice else "   ") + title
		label.add_theme_color_override("font_color", Color(0.5, 0.65, 0.15) if i == 3 and ripe else Color(0.16, 0.1, 0.09))
	_hint.text = MOVES[_choice][1]


# --- Little animations ---

func _flash(who: CanvasItem, colour := Color(2.6, 2.6, 2.6)) -> void:
	who.modulate = GameSettings.flash_colour(colour)
	create_tween().tween_property(who, "modulate", Color.WHITE, 0.3)


func _shake(who: Node2D) -> void:
	var rest := who.position
	var t := create_tween()
	for i in 4:
		t.tween_property(who, "position", rest + Vector2(18 if i % 2 == 0 else -18, 0), 0.04)
	t.tween_property(who, "position", rest, 0.04)
	await t.finished


func _lunge(who: Node2D, by: Vector2) -> void:
	var rest := who.position
	var t := create_tween()
	t.tween_property(who, "position", rest + by, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(who, "position", rest, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished


func _wobble() -> void:
	var t := create_tween()
	t.tween_property(_foe_live, "squash", 0.2, 0.15)
	t.tween_property(_foe_live, "squash", -0.15, 0.15)
	t.tween_property(_foe_live, "squash", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished


## Pip's own fart action, a green cloud and the pad's rumble.
func _fart() -> void:
	_pip_live.restart()
	_pip_gait = "fart"
	# The fart comes out at frame 8 of pip_fart (as Pip.fart_release_at).
	await get_tree().create_timer(8.0 / 24.0).timeout
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.amount = 60
	puff.lifetime = 2.0
	puff.explosiveness = 0.9
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 40.0
	puff.direction = (FOE_AT - PIP_AT).normalized()
	puff.spread = 50.0
	puff.initial_velocity_min = 300.0
	puff.initial_velocity_max = 700.0
	puff.damping_min = 250.0
	puff.damping_max = 400.0
	puff.scale_amount_min = 3.0
	puff.scale_amount_max = 7.0
	var blob := Gradient.new()
	blob.set_color(0, Color.WHITE)
	blob.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = blob
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	puff.texture = soft
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.4, 0.7))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	puff.color_ramp = fade
	puff.position = PIP_AT + Vector2(0, -120)
	add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)
	Combat.rumble(0.9, 1.0, 0.5)
	await get_tree().create_timer(0.9).timeout
	_pip_gait = "idle"


func _foe_splat() -> void:
	var t := create_tween()
	t.tween_property(_foe_live, "squash", 0.25, 0.08)
	t.tween_property(_foe_live, "squash", -0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(_foe_sprite, "modulate:a", 0.0, 0.5)
	await t.finished


# --- Layout ---

func _build() -> void:
	var bg := Sprite2D.new()
	bg.texture = BG
	bg.centered = false
	bg.modulate = Color(0.82, 0.86, 0.82)
	add_child(bg)
	var ground := Node2D.new()
	ground.draw.connect(_draw_ground.bind(ground))
	add_child(ground)

	_foe_live = CombatFoeLive3D.new()
	_foe_live.model = load(Combat.FOE["model"])
	_foe_live.height = Combat.FOE["height"]
	add_child(_foe_live)
	_foe_sprite = _show_viewport(_foe_live.viewport, FOE_AT, FOE_SCALE, Vector2(0, -145))

	_pip_live = PipLive3D.new()
	add_child(_pip_live)
	_pip_sprite = _show_viewport(_pip_live.viewport, PIP_AT, PIP_SCALE, Vector2(0, -117))

	var ui := CanvasLayer.new()
	add_child(ui)
	_foe_bar = CombatHpBar.new()
	_foe_bar.position = Vector2(110, 90)
	_foe_bar.custom_minimum_size = Vector2(560, 84)
	ui.add_child(_foe_bar)
	_foe_bar.setup(Combat.FOE["name"], foe_max, foe_hp)
	_foe_bar.show_numbers = false
	_pip_bar = CombatHpBar.new()
	_pip_bar.position = Vector2(1250, 640)
	_pip_bar.custom_minimum_size = Vector2(560, 84)
	ui.add_child(_pip_bar)
	_pip_bar.setup("Pip", Combat.PIP_HP, pip_hp)

	var panel := Panel.new()
	panel.position = Vector2(0, 780)
	panel.size = Vector2(1920, 300)
	panel.add_theme_stylebox_override("panel", _box(Color(0.98, 0.96, 0.9), 6))
	ui.add_child(panel)
	_text = Label.new()
	_text.position = Vector2(60, 830)
	_text.size = Vector2(1080, 200)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 44)
	_text.add_theme_color_override("font_color", Color(0.16, 0.1, 0.09))
	ui.add_child(_text)

	_menu_box = Panel.new()
	_menu_box.position = Vector2(1180, 800)
	_menu_box.size = Vector2(710, 260)
	_menu_box.add_theme_stylebox_override("panel", _box(Color(1, 1, 0.97), 5))
	ui.add_child(_menu_box)
	for i in MOVES.size():
		var label := Label.new()
		label.position = Vector2(40 + (i % 2) * 340, 30 + (i >> 1) * 80)
		label.add_theme_font_size_override("font_size", 44)
		_menu_box.add_child(label)
		_menu.append(label)
	_hint = Label.new()
	_hint.position = Vector2(44, 196)
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", Color(0.45, 0.35, 0.3))
	_menu_box.add_child(_hint)
	_menu_box.visible = false


func _show_viewport(vp: SubViewport, at: Vector2, s: float, offset: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = vp.get_texture()
	sprite.offset = offset
	sprite.position = at
	sprite.scale = Vector2.ONE * s
	add_child(sprite)
	return sprite


## Pokémon's ground patches: a soft shadowy oval under each of them.
func _draw_ground(on: CanvasItem) -> void:
	_ellipse(on, FOE_AT + Vector2(0, 45), Vector2(300, 70), Color(0.32, 0.4, 0.22, 0.55))
	_ellipse(on, PIP_AT + Vector2(0, 30), Vector2(360, 80), Color(0.32, 0.4, 0.22, 0.55))


func _ellipse(on: CanvasItem, centre: Vector2, radii: Vector2, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		points.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	on.draw_colored_polygon(points, colour)


func _box(fill: Color, border: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = Color(0.16, 0.1, 0.09)
	box.set_border_width_all(border)
	box.set_corner_radius_all(18)
	return box
