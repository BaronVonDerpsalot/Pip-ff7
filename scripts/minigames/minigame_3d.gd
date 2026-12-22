class_name Minigame3D
extends Node3D
## The contract every fully 3D minigame is written against (docs/plans/minigames-3d.md, section 2). A game does not
## know where it runs: a host (the sealed arena, MinigameArena, or the live district, MinigamePlace) builds the world
## around it, calls `enter`, glides its camera to `camera_mark`, and calls `exit` when the player leaves.
## Input is only the input actions. Meters, prompts and score are a flat HUD on a CanvasLayer the game makes itself.

## The game is done (a round ended, or the player won or lost). `result` is {} or whatever the game wants kept
## (score, best). MinigameLink's hold-Esc/B leave stays the escape and never needs this.
signal finished(result: Dictionary)

var host: Node
## Where Pip stands, as the host gave it (the arena: the origin). Games that need Pip build him with `make_pip`.
var anchor := Transform3D.IDENTITY
## Set before `enter` by the place host (MinigamePlace) only: the world's own Pip and the lake's water material. Null in
## the arena, where a game builds its own set and Pip.
var place_pip: Node3D
var place_water: ShaderMaterial


## Where the host should hold the camera, asked every frame, so a game may move it: position, look_at (points in the game's own space), fov (degrees) and glide (seconds).
func camera_mark() -> Dictionary:
	return {"position": Vector3(0, 3, 8), "look_at": Vector3.ZERO, "fov": 45.0, "glide": 1.0}


## The host calls this once the game is in the tree. A game builds its set here (the arena has nothing in it).
func enter(p_host: Node, p_anchor: Transform3D) -> void:
	host = p_host
	anchor = p_anchor


## True for a game that moves Pip itself in the live district: the district then leaves him where the game puts him.
func drives_pip() -> bool:
	return false


## True for a game that also fetches Pip to his place itself (over water, say): the host then doesn't walk him there.
func brings_pip() -> bool:
	return false


## MinigamePlace calls this once Pip has walked to the anchor.
func pip_arrived() -> void:
	pass


## The host calls this when the player leaves; the return value is the result kept for the played flag and score.
func exit() -> Dictionary:
	return {}


## Pip as the live model hung in the world as a flat sprite (the platformer does the same), feet at the node's origin.
## `height` is how tall he stands in metres. Returns {root, live}: step `live` every frame.
static func make_pip(parent: Node3D, elevation: float, height := 1.75) -> Dictionary:
	var live := PipLive3D.new()
	live.elevation = elevation
	parent.add_child(live)
	var root := Node3D.new()
	parent.add_child(root)
	var sprite := Sprite3D.new()
	sprite.texture = live.viewport.get_texture()
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sprite.pixel_size = height / 239.0
	sprite.position.y = (276.0 - 160.0) * sprite.pixel_size
	root.add_child(sprite)
	return {"root": root, "live": live}
