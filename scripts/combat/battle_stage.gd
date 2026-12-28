class_name BattleStage
extends Node3D
## A fight standing in the world itself (THE-151, docs/recipes/road-fights.md, "The fight in 3D"): a battle camera low
## over the ground Pip was walking on, and the fighters' own models on it instead of flat pictures over a painting.
##
## TurnFight still moves flat sprites about a 1920 by 1080 screen. This hides their pictures and, every frame, stands each
## model on the bit of ground that is seen at its sprite's feet. So a move, a number or a puff of anything that was right
## on the screen is right in the world, and nothing in the fight's rules has to know.

const FOV := 38.0
const PITCH := 13.0          ## degrees the camera looks down
const UP := 1.5              ## metres it is above the ground
const CENTRE := Vector2(1000, 640)   ## the spot on the screen where the middle of the clearing goes
const ROOM := 8.0            ## metres round the middle that have to be inside the clearing
const PX_PER_M := 330.0      ## at Pip, for turning a shake in pixels into one in metres

var cam: Camera3D
var _ground: Callable        ## (Vector2) -> float, the height of the floor there
var _low := 0.0              ## the floor's height in the middle
var _bodies: Array[Dictionary] = []


## `place`: {"ground": Callable, "at": Vector2}, in the world's metres.
func _init(place: Dictionary) -> void:
	_ground = place["ground"]
	var at: Vector2 = place["at"]
	_low = _ground.call(at)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.far = 900.0
	cam.rotation_degrees.x = -PITCH
	cam.position = Vector3(at.x, _low + UP, at.y)
	add_child(cam)


func _ready() -> void:
	cam.make_current()
	var middle := on_ground(CENTRE)
	cam.position += Vector3(cam.position.x - middle.x, 0.0, cam.position.z - middle.z)


## Where a clearing's fight is held: as near `at` as leaves room for everybody.
static func middle_for(at: Vector2, home: Vector2, radius: float) -> Vector2:
	return home + (at - home).limit_length(maxf(radius - ROOM, 0.0))


## Takes `model` out of the viewport it was drawn in and stands it here, wherever `sprite` is. `metres`: how big one of
## its units is. One that `flies` keeps level with Pip instead of standing on the ground.
func add(model: Node3D, sprite: Sprite2D, metres: float, flies := false) -> Node3D:
	var body := Node3D.new()
	add_child(body)
	model.reparent(body, false)
	sprite.texture = null
	var paints: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var paint := mi.get_surface_override_material(i) as ShaderMaterial
			if paint != null:
				paints.append(paint)
	_bodies.append({"body": body, "sprite": sprite, "size": sprite.scale.x, "metres": metres, "flies": flies,
			"paints": paints, "tint": Color.WHITE})
	return body


## Puts everybody where their sprites are. `shake` is the flat world's offset in pixels.
func sync(shake: Vector2) -> void:
	cam.h_offset = -shake.x / PX_PER_M
	cam.v_offset = shake.y / PX_PER_M
	for b in _bodies:
		var sprite: Sprite2D = b["sprite"]
		var body: Node3D = b["body"]
		body.position = level_with_pip(sprite.position) if b["flies"] else on_ground(sprite.position)
		# Fading out is melting away: the toon paint has no see-through.
		var there := smoothstep(0.0, 1.0, sprite.modulate.a)
		body.visible = sprite.visible and there > 0.02
		var by := sprite.scale / float(b["size"]) * float(b["metres"]) * maxf(there, 0.02)
		body.rotation.z = -sprite.rotation
		body.scale = Vector3(by.x, by.y, by.x)
		var tint := sprite.modulate * sprite.self_modulate
		if tint != b["tint"]:
			b["tint"] = tint
			for paint: ShaderMaterial in b["paints"]:
				paint.set_shader_parameter("ambient_tint", Vector3(tint.r, tint.g, tint.b))
				paint.set_shader_parameter("ambient_mix", 1.0)


## The ground seen at a spot on the screen.
func on_ground(px: Vector2) -> Vector3:
	var from := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	var y := _low
	var hit := from
	for i in 3:   # the floor there may be a little higher or lower than the middle
		hit = from + dir * ((y - from.y) / minf(dir.y, -0.02))
		y = _ground.call(Vector2(hit.x, hit.z))
	return Vector3(hit.x, y, hit.z)


## The spot in the air, as far from the camera as Pip is, seen at a spot on the screen.
func level_with_pip(px: Vector2) -> Vector3:
	var from := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	return from + dir * ((on_ground(TurnFight.PIP_AT).z - from.z) / dir.z)


## Where something `metres` over the ground is on the screen, standing at the screen's `feet`.
func over(feet: Vector2, metres: float) -> Vector2:
	return cam.unproject_position(on_ground(feet) + Vector3.UP * metres)
