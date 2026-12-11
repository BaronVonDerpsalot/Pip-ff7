extends Node2D
## Fart mirage (Later: Look and polish): when Pip farts, a patch of heat haze billows up from him and bends
## the painting behind it, with two smaller wisps trailing it, then thins out. With `over_characters` (on: the user's
## pick, 9 Dec) it draws over everything and bends Pip and the mole too; off, it lives under World at y 0, so the
## y-sort draws it before the characters and it bends only the painting. A trial: off when the screen loads
## (`enabled`), F9 turns it on and off; Q (fart) sets it off.

@export var enabled := false
## Seconds a patch lasts.
@export var life := 3.2
## Pixels the haze pushes the painting at most, at Pip's full size close to the camera.
@export var strength := 20.0
## How far the main patch rises, and how big it grows, in Pip heights.
@export var rise := 0.9
@export var grow := 1.3
## Draw it over the characters and hide-Pip shapes as well, so it bends them too.
@export var over_characters := true

const TOGGLE := &"debug_look_mirage"

var _screen: Screen
var _pip: Pip
var _square: Texture2D


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_F9)
	if over_characters:
		z_index = Screen.LAYERS_TOP + 5  # over the hide-Pip shapes, so it bends them too
	_screen = owner as Screen
	var white := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_square = ImageTexture.create_from_image(white)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		enabled = not enabled
		LookTrial.announce(self, "Fart mirage: " + ("on" if enabled else "off") + " (Q to fart)")


func _process(_delta: float) -> void:
	if _pip == null and _screen != null:
		_pip = _screen.get_node_or_null("World/Pip") as Pip  # the screen's own `pip` is set after this _ready
		if _pip != null:
			_pip.farted.connect(_on_farted)
		set_process(false)


func _on_farted(at: Vector2) -> void:
	if not enabled:
		return
	var h := _screen.height_at(at.y)
	var k := h / _screen.near_height
	# The main patch from his rear (about hip height), then two smaller wisps a moment later.
	_patch(to_local(at) + Vector2(0, -h * 0.3), h * 1.0, strength * k, 0.0, 1.0)
	_patch(to_local(at) + Vector2(-h * 0.15, -h * 0.15), h * 0.45, strength * k * 0.7, 0.35, 0.8)
	_patch(to_local(at) + Vector2(h * 0.18, -h * 0.2), h * 0.4, strength * k * 0.6, 0.6, 0.7)


func _patch(at: Vector2, size: float, push: float, delay: float, rise_share: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var s := Sprite2D.new()
	s.texture = _square
	s.position = at
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/fart_mirage.gdshader")
	m.set_shader_parameter("strength", push)
	m.set_shader_parameter("seed", randf() * 10.0)
	m.set_shader_parameter("fade", 0.0)
	s.material = m
	add_child(s)
	var h := size / 0.75
	var t := create_tween().set_parallel()
	t.tween_property(s, "position:y", at.y - h * rise * rise_share, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "position:x", at.x + randf_range(-0.15, 0.15) * h, life)
	t.tween_method(func(v: float) -> void:
		s.scale = Vector2.ONE * size * v / 8.0
		m.set_shader_parameter("scale_px", size * v), 1.0, grow, life)
	# In fast, out slowly.
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 0.0, 1.0, life * 0.15)
	t.chain().tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, life * 0.85)
	t.chain().tween_callback(s.queue_free)
