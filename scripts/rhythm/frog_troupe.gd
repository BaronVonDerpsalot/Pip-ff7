class_name FrogTroupe
extends Node
## A row of live 3D kit frogs for a rhythm game (Later: Minigames): KitCreatures with Pip's toon fill and lines,
## each moved by a BeatFrog, rendered into one transparent viewport that the game shows as a Sprite2D over its
## painted backdrop. Frogs are placed in screen pixels, so a game lays them out like its old drawn ones.
##
## Use: new(), set `area` (the screen rectangle it covers) and `pixels_per_pip`, add_child, then add() each frog,
## and every frame call step(clock.beat_now()).

## The part of the 1920x1080 screen the frogs live in.
var area := Rect2(0, 200, 1920, 700)
## How tall a one-Pip-high frog stands on screen, in pixels.
var pixels_per_pip := 230.0

var viewport: SubViewport
var sprite: Sprite2D
var frogs: Array[KitCreature] = []
var movers: Array[BeatFrog] = []
var _camera: Camera3D


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(area.size)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	# Straight on, orthographic, like the creature probe sheet: one world unit is one Pip.
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.size = area.size.y / pixels_per_pip
	_camera.near = 0.1
	_camera.far = 60.0
	_camera.position = Vector3(0, 0, 20)
	viewport.add_child(_camera)
	sprite = Sprite2D.new()
	sprite.texture = viewport.get_texture()
	sprite.centered = false
	sprite.position = area.position


## A point on the screen (feet), in the frogs' world. `depth` moves it back (negative) or forward.
func to_world(at: Vector2, depth := 0.0) -> Vector3:
	var local := (at - area.get_center()) / pixels_per_pip
	return Vector3(local.x, -local.y, depth)


## Adds a frog standing at `feet` on screen. Options: height (in Pips), skin, tint, width, swirl_eyes, turn
## (radians; positive turns it toward screen right), depth.
func add(feet: Vector2, options := {}) -> BeatFrog:
	var kc := KitCreature.new()
	kc.creature = "frog"
	kc.height = float(options.get("height", 1.0))
	kc.width = float(options.get("width", 1.0))
	kc.skin = String(options.get("skin", ""))
	kc.tint = options.get("tint", Color.WHITE) as Color
	kc.swirl_eyes = bool(options.get("swirl_eyes", false))
	kc.position = to_world(feet, float(options.get("depth", 0.0)))
	kc.rotation.y = float(options.get("turn", 0.0))
	viewport.add_child(kc)
	var mover := BeatFrog.new()
	kc.add_child(mover)
	frogs.append(kc)
	movers.append(mover)
	return mover


## Moves every frog to the music.
func step(beat: float) -> void:
	for m in movers:
		m.beat = beat
