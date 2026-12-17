class_name ObjectFxLayer
extends Sprite2D

## One kind of painted object (all the trees, all the lanterns...) moving, drawn over the screen's painting.
## Docs: docs/recipes/object-effects.md. Put one per kind right after `Background` and before `World`, so Pip walks in
## front. It copies the painting, size and place from the sibling `Background`, and shows only where `mask` is white.
## Mask file format (tools/object_fx/make_masks.py, or SAM masks packed the same way): R = mask, G = 0 at an object's
## top to 1 at its bottom, B = a random number per object.

enum Kind { WATER, FOLIAGE, LANTERN, CLOTH, GRASS, CANOPY }

@export var kind: Kind = Kind.WATER:
	set(v):
		kind = v
		_push()
@export var mask: Texture2D:
	set(v):
		mask = v
		_push()
## Lantern only: a blurred copy of the lantern mask, for the glow that reaches past the lantern.
@export var halo: Texture2D:
	set(v):
		halo = v
		_push()
## Pixels of movement at most. -1 uses the kind's preset (water 2.2, foliage 2, cloth 4, grass 3.5, canopy 2).
@export var amp := -1.0:
	set(v):
		amp = v
		_push()
## 1 is the kind's own tempo. -1 uses the preset.
@export var speed := -1.0:
	set(v):
		speed = v
		_push()
## Bigger = broader patterns.
@export var pattern_scale := 1.0:
	set(v):
		pattern_scale = v
		_push()
## Glints (water), light on leaves, flame depth (lantern). -1 uses the preset.
@export var glint := -1.0:
	set(v):
		glint = v
		_push()
## Lantern only: 0..1 from a clock (e.g. the Organ's snore) instead of free flicker; negative = free flicker.
@export_range(-1.0, 1.0, 0.01) var pulse := -1.0:
	set(v):
		pulse = v
		_push()
@export_range(0.0, 1.0, 0.01) var strength := 1.0:
	set(v):
		strength = v
		_push()

# amp, speed, glint per kind (the first test scene's values)
const PRESETS := {
	Kind.WATER: [2.2, 0.45, 0.35], Kind.FOLIAGE: [2.0, 0.8, 0.12], Kind.LANTERN: [0.0, 1.0, 0.5],
	Kind.CLOTH: [4.0, 0.8, 0.5], Kind.GRASS: [3.5, 0.7, 0.0], Kind.CANOPY: [2.0, 0.8, 0.5],
}

var _mat: ShaderMaterial


func _ready() -> void:
	centered = false
	var bg := get_parent().get_node_or_null("Background") as Sprite2D if get_parent() != null else null
	if bg != null:
		texture = bg.texture
		scale = bg.scale
		position = bg.position
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/object_fx.gdshader")
	material = _mat
	_push()


func _push() -> void:
	if _mat == null:
		return
	var p: Array = PRESETS[kind]
	_mat.set_shader_parameter("effect", int(kind))
	_mat.set_shader_parameter("mask", mask)
	_mat.set_shader_parameter("halo", halo if halo != null else mask)
	_mat.set_shader_parameter("amp", amp if amp >= 0.0 else float(p[0]))
	_mat.set_shader_parameter("speed", speed if speed >= 0.0 else float(p[1]))
	_mat.set_shader_parameter("glint", glint if glint >= 0.0 else float(p[2]))
	_mat.set_shader_parameter("scale", pattern_scale)
	_mat.set_shader_parameter("pulse", pulse)
	_mat.set_shader_parameter("strength", strength)
