class_name FireflyLight
extends Node3D
## Firefly as a real lamp (THE-452): one light with real shadows that goes where she goes, so every trunk's shadow swings as she moves, and her
## light hanging in the mist, cut into beams by the same trunks (firefly_beams.gdshader). How much she has left is the light itself: how far it
## goes, gold down to ember, and steady down to guttering. Something she eats sends it up like a flare, which dies away in FLARE seconds.
## Whoever owns one says where the upright things are (`trunks`), then calls `shine` every frame. First used by the Swamp Wood (swamp_wood.gd).

const LOOK := preload("res://scripts/towns/firefly_beams.gdshader")
const FULL := 13.0           ## metres her light goes, at her best,
const LAST := 3.5            ## and when she has next to nothing left
const FLARE := 1.8
const FLARED := 5.0          ## metres more at the top of a flare
const GOLD := Color(1.0, 0.7, 0.34)
const EMBER := Color(1.0, 0.36, 0.1)
const GUTTERS := 0.4         ## below this much left she starts to flicker
const AROUND := 256          ## directions in the strip
const CELL := 8.0
const STEPS := [0, 6, 8, 12]   ## looks along each line of sight, by picture quality: none on Low

var flare := 0.0             ## 1 as she eats, down to 0
var beat := 1.0              ## the flicker, for whatever else of hers should keep time with it
var _light := OmniLight3D.new()
var _beams := MeshInstance3D.new()
var _box := BoxMesh.new()
var _paint := ShaderMaterial.new()
var _trunks := {}            ## cell -> PackedVector3Array of x, z, radius
var _strip := PackedFloat32Array()
var _seen := PackedFloat32Array()
var _map: ImageTexture
var _t := 0.0


func _ready() -> void:
	_light.shadow_blur = 1.3
	_light.light_specular = 0.0
	_light.omni_shadow_mode = OmniLight3D.SHADOW_CUBE   # the cheaper kind bends trunks this tall
	add_child(_light)
	_seen.resize(AROUND)
	_strip.resize(AROUND * 2)
	_strip.fill(1000.0)
	_map = ImageTexture.create_from_image(_picture())
	_paint.shader = LOOK
	_paint.render_priority = -2   # behind her own glow
	_paint.set_shader_parameter("blocked", _map)
	_beams.mesh = _box
	_beams.material_override = _paint
	_beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beams)
	rest()


func _picture() -> Image:
	return Image.create_from_data(AROUND, 1, false, Image.FORMAT_RGF, _strip.to_byte_array())


## Something upright that stops her light, in this node's own metres.
func trunk(at: Vector2, radius: float) -> void:
	var cell := Vector2i((at / CELL).floor())
	var list: PackedVector3Array = _trunks.get(cell, PackedVector3Array())
	list.append(Vector3(at.x, at.y, radius))
	_trunks[cell] = list


func ate() -> void:
	flare = 1.0


func rest() -> void:
	_light.visible = false
	_beams.visible = false


## Where she is (in this node's own metres), the ground under her, what she has left (0 to 1), and how dark it is (0: none of this shows).
func shine(her: Vector3, floor_y: float, left: float, dark: float, delta: float) -> void:
	_t += delta
	flare = move_toward(flare, 0.0, delta / FLARE)
	var up := flare * flare
	var weak := clampf(1.0 - left / GUTTERS, 0.0, 1.0) * (1.0 - up)
	beat = 1.0 - weak * (0.28 + 0.22 * sin(_t * 11.0) * sin(_t * 6.7) + 0.12 * sin(_t * 23.0))
	var tint := EMBER.lerp(GOLD, smoothstep(0.1, 0.9, maxf(left, up)))
	var full := pow(left, 1.5)   # it draws in sooner than it runs out, so that he can see it going
	var reach := lerpf(LAST, FULL, full) * lerpf(1.0, beat, 0.4) + FLARED * up
	var tier := Quality.current()
	_light.visible = dark > 0.01
	_light.position = her
	_light.light_color = tint
	_light.omni_range = reach
	_light.light_energy = (lerpf(1.0, 5.5, full) * beat + 5.0 * up) * dark
	_light.shadow_enabled = tier > Quality.Tier.LOW
	var steps: int = STEPS[tier]
	_beams.visible = dark > 0.01 and steps > 0 and TownEffects.on["wood_beams"]
	if not _beams.visible:
		return
	_look_round(Vector2(her.x, her.z), reach)
	_beams.position = her
	_box.size = Vector3.ONE * reach * 2.0
	_paint.set_shader_parameter("colour", Vector3(tint.r, tint.g * tint.g, tint.b * tint.b))
	_paint.set_shader_parameter("strong", (lerpf(0.08, 0.36, full) * beat + 0.4 * up) * dark)
	_paint.set_shader_parameter("reach", reach)
	_paint.set_shader_parameter("ground", floor_y - her.y)
	_paint.set_shader_parameter("steps", steps)


## How far she can see in every direction before a trunk.
func _look_round(her: Vector2, reach: float) -> void:
	_seen.fill(1000.0)
	var from := Vector2i(((her - Vector2.ONE * reach) / CELL).floor())
	var to := Vector2i(((her + Vector2.ONE * reach) / CELL).floor())
	for cz in range(from.y, to.y + 1):
		for cx in range(from.x, to.x + 1):
			var list: PackedVector3Array = _trunks.get(Vector2i(cx, cz), PackedVector3Array())
			for t in list:
				var off := Vector2(t.x, t.y) - her
				var far := off.length()
				if far > reach + t.z or far < t.z + 0.05:
					continue
				var mid := off.angle() / TAU * AROUND - 0.5
				var half := asin(t.z / far) / TAU * AROUND
				for i in range(ceili(mid - half), floori(mid + half) + 1):
					var k := posmod(i, AROUND)
					_seen[k] = minf(_seen[k], far)
	for i in AROUND:
		_strip[i * 2] = _seen[i]
		_strip[i * 2 + 1] = _seen[(i + 1) % AROUND]
	_map.update(_picture())
