class_name CombatFoe
extends Node2D
## The combat spike's foe standing on a painted screen (the murk blob). Its position is where it touches the
## ground. Sized by the screen's depth numbers like Pip, lit by the same light map, with Pip's shadow, and drawn
## by CombatFoeLive3D. On the screen it wanders near home until a fight starts; in an action fight, ActionFight
## moves it with `move_toward_point` and the squash/flash calls here. Throwaway, for the spike.

## How close Pip can walk to it, in Pip-heights along the ground.
@export var block_radius := 0.45
## How far from home it wanders while there's no fight, in Pip-heights.
@export var wander_radius := 1.2
## Wandering speed, in Pip-heights per second.
@export var wander_speed := 0.35

var screen: Screen
var heading := Vector2.DOWN
## Read by the shared shadow script (a blob makes no rings).
var gait := "idle"
## True while a fight runs: it stops wandering and the fight moves it.
var fighting := false
var max_hp: int = Combat.FOE["hp"]
var hp: int = Combat.FOE["hp"]
var home := Vector2.ZERO

var sprite: AnimatedSprite2D
var live: CombatFoeLive3D
var _light: ShaderMaterial
var _wander_to := Vector2.ZERO
var _wander_wait := 1.0
var _flash: Tween


func _ready() -> void:
	add_to_group(&"villagers")
	screen = _find_screen()
	home = position
	_wander_to = position
	live = CombatFoeLive3D.new()
	live.name = "Live3D"
	live.model = load(Combat.FOE["model"])
	live.height = Combat.FOE["height"]
	add_child(live)
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", live.viewport.get_texture())
	sprite = AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	# Feet at pixel (200, 345) of the 400 frame, as the mole's.
	sprite.offset = Vector2(0, -145)
	add_child(sprite)
	var shadow := AnimatedSprite2D.new()
	shadow.name = "Shadow"
	shadow.set_script(preload("res://scripts/pip_shadow.gd"))
	add_child(shadow)
	move_child(shadow, 0)
	_light = Pip.light_material(screen, 0.5, 0.35)
	if _light != null:
		sprite.material = _light
	_apply_depth_scale()


func _process(delta: float) -> void:
	if not fighting:
		_wander(delta)
	live.step(heading, delta)
	_apply_depth_scale()
	if _light != null:
		_light.set_shader_parameter("feet", global_position)


## Whether a point (screen space) is too close to stand on: Screen.is_walkable asks every "villager".
func blocks(point: Vector2) -> bool:
	if screen == null or not visible:
		return false
	return Combat.ground_distance(screen, global_position, point, 0.6) < block_radius


## Steps toward a point on the ground at a speed in Pip-heights per second, staying in the walk area.
## Returns true once it's there.
func move_toward_point(target: Vector2, speed: float, delta: float, turn := true) -> bool:
	var to := target - position
	if to.length() < 2.0:
		return true
	var ground := Vector2(to.x, to.y / 0.6)
	if turn:
		heading = ground.normalized()
	var h := screen.height_at(position.y) if screen != null else 245.0
	var dir := ground.normalized()
	var step := Vector2(dir.x, dir.y * 0.6) * h * speed * delta
	if step.length() >= to.length():
		step = to
	var next := position + step
	if screen == null or _in_area(next):
		position = next
		return false
	return true


## A bright flash (a hit), or a colour held briefly (red for a wind-up).
func flash(colour := Color(2.6, 2.6, 2.6), seconds := 0.25) -> void:
	if _flash:
		_flash.kill()
	sprite.modulate = GameSettings.flash_colour(colour)
	_flash = create_tween()
	_flash.tween_property(sprite, "modulate", Color.WHITE, seconds)


## Takes damage: flashes and jolts. Returns true if that beat it.
func hurt(amount: int) -> bool:
	hp = maxi(hp - amount, 0)
	flash()
	var t := create_tween()
	t.tween_property(live, "squash", -0.3, 0.06)
	t.tween_property(live, "squash", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return hp <= 0


## Beaten: it splats flat and fades.
func splat() -> void:
	fighting = true
	live.wobble = 0.0
	var t := create_tween()
	t.tween_property(live, "squash", 0.25, 0.08)
	t.tween_property(live, "squash", -0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(self, "modulate:a", 0.0, 0.6)
	await t.finished
	visible = false


## Back to full health, at home, for the next fight.
func reset() -> void:
	hp = max_hp
	position = home
	modulate.a = 1.0
	visible = true
	live.squash = 0.0
	live.wobble = 1.0
	fighting = false


func _wander(delta: float) -> void:
	if _wander_wait > 0.0:
		_wander_wait -= delta
		return
	if move_toward_point(_wander_to, wander_speed, delta):
		_wander_wait = randf_range(0.8, 2.2)
		var h := screen.height_at(home.y) if screen != null else 245.0
		for i in 8:
			var p := home + Vector2(randf_range(-1, 1), randf_range(-1, 1) * 0.6) * wander_radius * h
			if screen == null or _in_area(p):
				_wander_to = p
				break


func _in_area(p: Vector2) -> bool:
	# The walk area only: is_walkable would also ask this foe whether it blocks itself.
	return screen._in_walk_area(screen.walk_area.to_local(get_parent().to_global(p)))


func _apply_depth_scale() -> void:
	if screen == null:
		return
	var s := screen.height_at(position.y) / Pip.FRAME_HEIGHT
	scale = Vector2(s, s)


func _find_screen() -> Screen:
	var node := get_parent()
	while node:
		if node is Screen:
			return node
		node = node.get_parent()
	return null
