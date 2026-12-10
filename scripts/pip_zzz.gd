class_name PipZzz
extends Node2D
## The Zs that float up off Pip's head while he snores (Pip.snore_after, a Look and polish trial). Each snore
## puffs out three, small to big, that drift up and sideways, sway, and fade. A child of Pip, so they scale with
## him and the hide-Pip shapes cover them as they cover him.

## Seconds each Z lives, and between the three of one snore.
const LIFE := 2.8
const STAGGER := 0.4
## Its size in Pip's frame pixels (he is 245 tall) as it leaves his head, and when it fades.
const SIZE_FROM := 22.0
const SIZE_TO := 46.0
## How far it travels over its life, in the same pixels: up, and off to one side.
const RISE := 150.0
const DRIFT := 60.0
const INK := Color(0.16, 0.11, 0.09)
const FILL := Color(0.98, 0.95, 0.86)

var _zs: Array[Dictionary] = []


## Three Zs from `at` (Pip's local space), one after another.
func puff(at: Vector2) -> void:
	for k in 3:
		_zs.append({"at": at, "age": -STAGGER * k, "grow": 0.75 + 0.25 * k, "side": 1.0 if k % 2 == 0 else 0.6})


func _process(delta: float) -> void:
	if _zs.is_empty():
		return
	for z in _zs:
		z.age += delta
	_zs = _zs.filter(func(z: Dictionary) -> bool: return z.age < LIFE)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for z in _zs:
		if z.age < 0.0:
			continue
		var t: float = z.age / LIFE
		var size := roundi(lerpf(SIZE_FROM, SIZE_TO, t) * z.grow)
		var alpha := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.6, 1.0, t))
		var p: Vector2 = z.at + Vector2(DRIFT * t * z.side + sin(z.age * 2.6) * 8.0, -RISE * t)
		p.x -= size * 0.3  # the letter's own middle, not its left edge
		draw_string_outline(font, p, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(size / 5, 3), Color(INK, alpha))
		draw_string(font, p, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(FILL, alpha))
