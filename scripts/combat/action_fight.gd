class_name ActionFight
extends Node
## The action half of the combat spike: Pip fights the murk blob right where he met it, on the screen.
## Pad first: A (`talk`) bonks, B (`combat_dodge`) dodges, X (`fart`) farts. Bonks that land fill Pip's gas;
## a fart with a full tank is the finisher, and a fart before it's ripe just leaves him standing there.
## The blob creeps up, winds up (squashes and goes red), lunges, then sits dazed for a moment: dodge the lunge,
## bonk it while it's dazed. Throwaway, for the spike; CombatSpike starts it and hears `ended`.

signal ended(result: String)

## Bonk: damage, reach and knockback (Pip-heights), and seconds between bonks.
const BONK_DAMAGE := 8
const BONK_REACH := 0.95
const BONK_PUSH := 0.35
const BONK_EVERY := 0.35
## Bonks that land before the gas is full.
const GAS_FULL := 3
## The fart with a full tank: damage, reach and knockback.
const FART_DAMAGE := 35
const FART_REACH := 1.8
const FART_PUSH := 1.0
## Dodge: distance (Pip-heights), seconds it takes, seconds Pip can't be hit, seconds before the next.
const DODGE_DISTANCE := 1.1
const DODGE_TIME := 0.18
const DODGE_SAFE := 0.32
const DODGE_EVERY := 0.55
## The blob: creeping speed, how close it gets before winding up, wind-up, lunge speed and time, daze.
const FOE_SPEED := 0.75
const FOE_WINDUP_AT := 1.6
const FOE_WINDUP := 0.55
const FOE_LUNGE_SPEED := 5.0
const FOE_LUNGE_TIME := 0.3
const FOE_DAZE := 0.9
const FOE_HIT_REACH := 0.55
const FOE_DAMAGE := 12
## Seconds Pip blinks, unhittable, after being hit.
const PIP_SAFE := 1.0

enum Foe { APPROACH, WINDUP, LUNGE, DAZED, STAGGER, DONE }

var screen: Screen
var pip: Pip
var foe: CombatFoe

var pip_hp := Combat.PIP_HP
var gas := 0
var _foe_state := Foe.APPROACH
var _foe_timer := 0.0
var _lunge_dir := Vector2.ZERO
var _bonk_wait := 0.0
var _dodge_wait := 0.0
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _safe := 0.0
var _over := false

var _hud: CanvasLayer
var _pip_bar: CombatHpBar
var _foe_bar: CombatHpBar
var _gas_label: Label
var _banner: Label
var _music: Music


func _ready() -> void:
	Combat.ensure_actions()
	_music = Music.ensure(self)
	foe.fighting = true
	pip.farted.connect(_on_farted)
	_build_hud()
	_pop("!", foe, Color(0.9, 0.2, 0.15), 64)
	_foe_state = Foe.STAGGER
	_foe_timer = 0.6


func _exit_tree() -> void:
	if pip.farted.is_connected(_on_farted):
		pip.farted.disconnect(_on_farted)


func _unhandled_input(event: InputEvent) -> void:
	if _over or event.is_echo():
		return
	if event.is_action_pressed("talk") and _bonk_wait <= 0.0 and not pip.farting and _dodge_left <= 0.0:
		get_viewport().set_input_as_handled()
		_bonk()
	elif event.is_action_pressed("combat_dodge") and _dodge_wait <= 0.0 and not pip.farting:
		get_viewport().set_input_as_handled()
		_dodge()


func _physics_process(delta: float) -> void:
	if is_instance_valid(_music):
		_music.drive(3.0 if not _over else 0.0)
	_pip_bar.value = pip_hp
	_foe_bar.value = foe.hp
	if _over:
		return
	_bonk_wait -= delta
	_dodge_wait -= delta
	_safe -= delta
	_step_dodge(delta)
	_step_foe(delta)
	_gas_label.text = "Gas  " + "●".repeat(gas) + "○".repeat(GAS_FULL - gas) + ("   RIPE! Fart!" if gas >= GAS_FULL else "")
	_gas_label.modulate = Color(0.55, 0.75, 0.3) if gas >= GAS_FULL else Color(1, 1, 1)
	# Pip blinks while he can't be hit.
	# With Reduce flashing on, he's held see-through instead of blinking.
	if GameSettings.reduce_flashing:
		pip.sprite.self_modulate.a = 0.6 if _safe > 0.0 else 1.0
	else:
		pip.sprite.self_modulate.a = 0.35 if _safe > 0.0 and fmod(_safe, 0.12) < 0.06 else 1.0


# --- Pip ---

func _bonk() -> void:
	_bonk_wait = BONK_EVERY
	var dir := pip.heading.normalized()
	# A little hop forward.
	_shove_pip(dir * BONK_PUSH * 0.6)
	var t := create_tween()
	t.tween_property(pip.sprite, "scale", Vector2(0.85, 1.15), 0.06)
	t.tween_property(pip.sprite, "scale", Vector2.ONE, 0.14)
	_swipe(dir)
	var to := _ground(pip.position, foe.position)
	var dist := to.length()
	if dist < BONK_REACH and (dist < 0.3 or dir.dot(to.normalized()) > 0.2):
		gas = mini(gas + 1, GAS_FULL)
		_hit_foe(BONK_DAMAGE, to.normalized() * BONK_PUSH)
		if _foe_state in [Foe.APPROACH, Foe.DAZED]:
			_foe_state = Foe.STAGGER
			_foe_timer = 0.25


func _dodge() -> void:
	_dodge_wait = DODGE_EVERY
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dodge_dir = (input if input.length() > 0.2 else -pip.heading).normalized()
	_dodge_left = DODGE_TIME
	_safe = maxf(_safe, DODGE_SAFE)
	pip.talking = true
	pip.running = false


func _step_dodge(delta: float) -> void:
	if _dodge_left <= 0.0:
		return
	var dt := minf(delta, _dodge_left)
	_dodge_left -= dt
	_shove_pip(_dodge_dir * DODGE_DISTANCE * dt / DODGE_TIME)
	if _dodge_left <= 0.0:
		pip.talking = false


func _on_farted(at: Vector2) -> void:
	if _over:
		return
	if gas < GAS_FULL:
		_pop("not ripe yet…", pip, Color(0.6, 0.65, 0.4), 34)
		return
	gas = 0
	var to := _ground(at, foe.position)
	if to.length() <= FART_REACH:
		_pop("FINISHER!" if foe.hp <= FART_DAMAGE else "PFFT!", foe, Color(0.5, 0.7, 0.2), 52)
		_hit_foe(FART_DAMAGE, to.normalized() * FART_PUSH)
		_foe_state = Foe.STAGGER
		_foe_timer = 0.8


func _hurt_pip(from: Vector2) -> void:
	if _safe > 0.0 or _over:
		return
	pip_hp = maxi(pip_hp - FOE_DAMAGE, 0)
	_safe = PIP_SAFE
	_pop("-%d" % FOE_DAMAGE, pip, Color(0.9, 0.2, 0.15), 40)
	var t := create_tween()
	pip.sprite.modulate = GameSettings.flash_colour(Color(2.2, 0.6, 0.5))
	t.tween_property(pip.sprite, "modulate", Color.WHITE, 0.35)
	_shove_pip(_ground(from, pip.position).normalized() * 0.6)
	Feel.rumble(&"hurt")
	Feel.hit_stop(0.08)
	Feel.shake(0.45)
	if pip_hp <= 0:
		_finish("lost")


## Moves Pip by a ground offset (Pip-heights), sliding along the walk area's edge.
func _shove_pip(ground: Vector2) -> void:
	var h := screen.height_at(pip.position.y)
	var step := Vector2(ground.x, ground.y * pip.vertical_factor) * h
	for p: Vector2 in [pip.position + step, pip.position + Vector2(step.x, 0), pip.position + Vector2(0, step.y)]:
		if screen.is_walkable(p):
			pip.position = p
			return


# --- The blob ---

func _step_foe(delta: float) -> void:
	_foe_timer -= delta
	var to_pip := _ground(foe.position, pip.position)
	match _foe_state:
		Foe.STAGGER:
			if _foe_timer <= 0.0:
				_foe_state = Foe.APPROACH
		Foe.APPROACH:
			foe.heading = to_pip.normalized()
			if to_pip.length() <= FOE_WINDUP_AT:
				_foe_state = Foe.WINDUP
				_foe_timer = FOE_WINDUP
				foe.flash(Color(2.0, 0.55, 0.45), FOE_WINDUP)
				create_tween().tween_property(foe.live, "squash", -0.28, FOE_WINDUP * 0.8)
			else:
				foe.move_toward_point(pip.position, FOE_SPEED, delta)
		Foe.WINDUP:
			foe.heading = to_pip.normalized()
			if _foe_timer <= 0.0:
				_foe_state = Foe.LUNGE
				_foe_timer = FOE_LUNGE_TIME
				_lunge_dir = to_pip.normalized()
				var t := create_tween()
				t.tween_property(foe.live, "squash", 0.3, 0.06)
		Foe.LUNGE:
			var target := foe.position + Vector2(_lunge_dir.x, _lunge_dir.y * 0.6) * screen.height_at(foe.position.y)
			foe.move_toward_point(target, FOE_LUNGE_SPEED, delta, false)
			if _ground(foe.position, pip.position).length() < FOE_HIT_REACH:
				_hurt_pip(foe.position)
			if _foe_timer <= 0.0:
				_foe_state = Foe.DAZED
				_foe_timer = FOE_DAZE
				var t := create_tween()
				t.tween_property(foe.live, "squash", -0.15, 0.08)
				t.tween_property(foe.live, "squash", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				_pop("@", foe, Color(0.5, 0.5, 0.7), 40)
		Foe.DAZED:
			if _foe_timer <= 0.0:
				_foe_state = Foe.APPROACH


func _hit_foe(damage: int, push: Vector2) -> void:
	_pop("-%d" % damage, foe, Color(1, 1, 1), 40)
	var target := foe.position + Vector2(push.x, push.y * 0.6) * screen.height_at(foe.position.y)
	var t := create_tween()
	t.tween_method(_slide_foe, foe.position, target, 0.12)
	var last := damage >= foe.hp
	Feel.rumble(&"heavy" if last else &"hit")
	Feel.hit_stop(0.12 if last else 0.05)
	Feel.shake(0.6 if last else 0.2)
	if foe.hurt(damage):
		_finish("won")


## Knockback slides the blob, but never off the walk area.
func _slide_foe(p: Vector2) -> void:
	if foe._in_area(p):
		foe.position = p


func _finish(result: String) -> void:
	if _over:
		return
	_over = true
	_foe_state = Foe.DONE
	_gas_label.visible = false
	pip.talking = true
	pip.sprite.self_modulate.a = 1.0
	if result == "won":
		_banner.text = "Murk blob dispersed!"
		foe.splat()
	else:
		_banner.text = "Pip is pooped…"
		var t := create_tween()
		t.tween_property(pip.sprite, "scale", Vector2(1.3, 0.5), 0.3).set_trans(Tween.TRANS_BOUNCE)
	_banner.visible = true
	await get_tree().create_timer(2.5).timeout
	pip.sprite.scale = Vector2.ONE
	pip.talking = false
	_hud.queue_free()
	ended.emit(result)
	queue_free()


# --- Bits and pieces ---

## Ground offset from a to b in Pip-heights (screen y stretched back, measured at a's depth).
func _ground(a: Vector2, b: Vector2) -> Vector2:
	var d := b - a
	d.y /= pip.vertical_factor
	return d / screen.height_at(a.y)


## A quick arc in front of Pip, where the bonk lands.
func _swipe(dir: Vector2) -> void:
	var arc := Line2D.new()
	arc.width = 10.0
	arc.default_color = Color(1, 0.97, 0.85, 0.9)
	arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
	arc.end_cap_mode = Line2D.LINE_CAP_ROUND
	var h := screen.height_at(pip.position.y)
	var centre := pip.position + Vector2(dir.x, dir.y * pip.vertical_factor) * h * 0.45 + Vector2(0, -h * 0.45)
	var a0 := dir.angle()
	for i in 9:
		var a := a0 - 1.0 + i * 0.25
		arc.add_point(centre + Vector2(cos(a), sin(a) * 0.6) * h * 0.35)
	pip.get_parent().add_child(arc)
	arc.z_index = 50
	var t := arc.create_tween()
	t.tween_property(arc, "modulate:a", 0.0, 0.18)
	t.tween_callback(arc.queue_free)


## A word that rises off someone and fades.
func _pop(text: String, over: Node2D, colour: Color, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	label.add_theme_constant_override("outline_size", 10)
	var h := screen.height_at(over.position.y)
	var at := get_viewport().get_canvas_transform() * (over.global_position + Vector2(0, -h * 1.15))
	_hud.add_child(label)
	label.position = at - Vector2(label.get_minimum_size().x / 2.0, 0)
	var t := label.create_tween()
	t.set_parallel()
	t.tween_property(label, "position:y", label.position.y - 70.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.35)
	t.chain().tween_callback(label.queue_free)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)
	_pip_bar = CombatHpBar.new()
	_pip_bar.position = Vector2(40, 36)
	_hud.add_child(_pip_bar)
	_pip_bar.setup("Pip", Combat.PIP_HP, pip_hp)
	_foe_bar = CombatHpBar.new()
	_foe_bar.position = Vector2(1920 - 460, 36)
	_hud.add_child(_foe_bar)
	_foe_bar.setup(Combat.FOE["name"], foe.max_hp, foe.hp)
	_gas_label = _label(Vector2(48, 122), 30)
	_label(Vector2(40, 1080 - 64), 26).text = "A / E bonk     B / R dodge     X / Q fart (when the gas is ripe)"
	_banner = _label(Vector2(0, 420), 84)
	_banner.size.x = 1920
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false


func _label(at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1, 0.98, 0.92))
	label.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	label.add_theme_constant_override("outline_size", 12)
	_hud.add_child(label)
	return label
