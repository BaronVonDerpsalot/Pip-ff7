class_name FireflyFollower
extends Node2D
## Firefly, once she has caught up with Pip in the Prologue (THE-157): a small glowing light that flies in, then trails
## him over his shoulder from screen to screen. She is kept simple on purpose: a drawn glow and two wing flickers, no
## sprite sheet. Pip's farts make her flare (she eats them, `docs/plans/battle-design.md`), then she settles dim again.
## Prologue.on_screen adds her on every Prologue screen once the story flag FLAG is set.

const FLAG := "firefly_joined"
const NAME := "Firefly"
## Resting glow, and the glow right after a fart.
const GLOW_REST := 0.7
const GLOW_FLARE := 1.6
## Her glow and height (Pip-heights over his feet) when she is nearly out, and her usual height.
## Deep enough to stay gold over blue water.
const GOLD := Color(1.0, 0.66, 0.24)
const GLOW_DIM := 0.22
const HOVER_DIM := -0.95
const HOVER_REST := -1.35

## Where she hovers, in Pip-heights from his feet (over his left shoulder).
var hover := Vector2(-0.55, HOVER_REST)
var _pip: Pip
var _screen: Screen
var _glow := GLOW_REST
## What her glow settles to: lower while she is running out (dim), until the next fart.
var _rest := GLOW_REST
var _t := 0.0
var _form := 0.0
var _tex: GradientTexture2D


## Puts her on `screen` (once). `fly_in` starts her off the left edge so she visibly catches up.
static func attach(screen: Screen, fly_in := false) -> FireflyFollower:
	var existing := screen.get_node_or_null("World/" + NAME) as FireflyFollower
	if existing != null:
		return existing
	var f := FireflyFollower.new()
	f.name = NAME
	screen.get_node("World").add_child(f)
	f._start(screen, fly_in)
	return f


func _start(screen: Screen, fly_in: bool) -> void:
	_screen = screen
	_pip = screen.pip
	z_index = 150  # over the hide-Pip shapes: she is a light, not a thing behind a reed
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	_tex = glow_texture()
	position = _target()
	if fly_in:
		position = Vector2(-120.0, _target().y - 80.0)
	if _pip != null and _pip.has_signal("farted"):
		_pip.farted.connect(_on_farted)


## The soft round glow she is drawn with (Mistle's light uses it too).
static func glow_texture() -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.85, 0.35, 0.35), Color(1.0, 0.8, 0.3, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	tex.gradient = grad
	return tex


func _target() -> Vector2:
	var h := _screen.height_at(_pip.position.y)
	return _pip.position + hover * h


## She runs low: her light sinks and she drops a little, until Pip farts (the cutscene step `firefly dim`).
func dim() -> void:
	_rest = GLOW_DIM
	hover.y = HOVER_DIM


func _on_farted(_at: Vector2) -> void:
	_glow = GLOW_FLARE
	_rest = GLOW_REST
	hover.y = HOVER_REST


func _process(delta: float) -> void:
	if _pip == null or not is_instance_valid(_pip):
		return
	_t += delta
	var bob := Vector2(sin(_t * 2.3) * 10.0, sin(_t * 3.1) * 14.0)
	position = position.lerp(_target() + bob, minf(1.0, delta * 3.2))
	_glow = move_toward(_glow, _rest, delta * 0.35)
	queue_redraw()


func _draw() -> void:
	var h := _screen.height_at(_pip.position.y) if _pip != null else 160.0
	var s := clampf(h / 160.0, 0.5, 1.6)
	var r := 125.0 * s * _glow
	draw_texture_rect(_tex, Rect2(Vector2(-r, -r), Vector2(r, r) * 2.0), false, Color(GOLD, clampf(_glow, 0.0, 1.0)))
	# Between scenes she is only her light, as in 3D (Firefly3D).
	_form = move_toward(_form, 1.0 if Firefly3D.on_stage(get_tree()) else 0.0, get_process_delta_time() / Firefly3D.CHANGE)
	var core := 9.0 * s * (1.0 + sin(_form * PI) * 1.5)
	draw_circle(Vector2.ZERO, core, Color(1.0, 0.95, 0.75, 1.0 - _form))
	if _form <= 0.0:
		return
	s *= _form
	var flap := 0.6 + 0.4 * sin(_t * 38.0)
	draw_circle(Vector2(-11.0, -7.0) * s, 9.0 * s * flap, Color(1, 1, 1, 0.55))
	draw_circle(Vector2(11.0, -7.0) * s, 9.0 * s * flap, Color(1, 1, 1, 0.55))
	draw_circle(Vector2(0.0, -9.0) * s, 5.5 * s, Color(1.0, 0.45, 0.12, 1.0))
	draw_circle(Vector2.ZERO, 9.0 * s, Color(1.0, 0.62, 0.18, 1.0))
