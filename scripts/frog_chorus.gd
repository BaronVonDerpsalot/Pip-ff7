class_name FrogChorus
extends Node3D
## A few frogs singing on lily pads at the edge of one pool, with notes rising off them: the place to go to hear the
## marsh frogs (private sound, docs/recipes/music.md). Their croaking grows as Pip comes near and the music makes
## room for it. Without the private file the frogs sit there quietly, with no notes.

const PAD := preload("res://assets/fancy_world/models/lily_large.glb")
## Metres: full volume within NEAR, down to FAR_DB at FAR and beyond.
const NEAR := 6.0
const FAR := 38.0
const NEAR_DB := 2.0
const FAR_DB := -18.0
## How far the music drops right beside them.
const HUSH_DB := -11.0
## Where each frog sits: metres along the bank and out from the rim, and its size.
const SEATS: Array[Vector3] = [Vector3(0.0, 0.0, 1.6), Vector3(-2.0, -0.4, 1.2), Vector3(1.9, -0.8, 1.35)]
const NOTES_PER_FROG := 2

## The pool as (x, z, radius), the way from it to the path, and the water's height.
var pool := Vector3.ZERO
var facing := Vector2.RIGHT
var water_y := 0.0
var listener: Node3D

var _sound: AudioStreamPlayer
var _notes: Array[Label3D] = []
var _heads: Array[Vector3] = []
var _t := 0.0


func _ready() -> void:
	var along := Vector2(-facing.y, facing.x)
	# on the path side of the pool and round towards the south, where the camera looks from, clear of the reeds
	var rim := Vector2(pool.x, pool.y) + (facing + Vector2(0.0, 0.75)).normalized() * pool.z * 0.8
	position = Vector3(rim.x, water_y, rim.y)
	for seat in SEATS:
		var off := along * seat.x + facing * seat.y
		var at := Vector3(off.x, 0.0, off.y)
		var pad := PAD.instantiate() as Node3D
		pad.position = at + Vector3(0.0, 0.12, 0.0)
		pad.scale = Vector3.ONE * seat.z * 1.8
		add_child(pad)
		var frog := KitCreature.new()
		frog.creature = "frog"
		frog.height = seat.z
		frog.position = at + Vector3(0.0, 0.18, 0.0)
		# Turned to the path, and a little to the camera in the south.
		frog.rotation.y = atan2(facing.x, facing.y + 0.8)
		add_child(frog)
		_heads.append(at + Vector3(0.0, seat.z * 1.15, 0.0))
	_sound = Sfx.loop(self, "marsh_frogs", FAR_DB)
	if _sound == null:
		return
	for i in _heads.size() * NOTES_PER_FROG:
		var note := Label3D.new()
		note.text = "♪" if i % 2 == 0 else "♫"
		note.font_size = 96
		note.pixel_size = 0.0075
		note.outline_size = 24
		note.modulate = Color(1.0, 0.95, 0.62)
		note.outline_modulate = Color(0.22, 0.14, 0.08)
		note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(note)
		_notes.append(note)


func _process(delta: float) -> void:
	_t += delta
	for i in _notes.size():
		var k := fposmod(_t * 0.5 + float(i) / _notes.size() * 2.0 + i * 0.13, 1.0)
		var note := _notes[i]
		note.position = _heads[i % _heads.size()] + Vector3(sin(k * TAU + i) * 0.3, k * 1.8, 0.0)
		note.modulate.a = sin(k * PI)
		note.outline_modulate.a = note.modulate.a
	if _sound == null or listener == null:
		return
	var away := Vector2(listener.global_position.x - global_position.x, listener.global_position.z - global_position.z)
	var near := 1.0 - clampf((away.length() - NEAR) / (FAR - NEAR), 0.0, 1.0)
	_sound.volume_db = lerpf(FAR_DB, NEAR_DB, near)
	var music := Music.current()
	if music != null and near > 0.5:
		music.hush(HUSH_DB * (near - 0.5) * 2.0)
