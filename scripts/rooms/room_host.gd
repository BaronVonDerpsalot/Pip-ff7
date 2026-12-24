class_name RoomHost
extends CanvasLayer
## Puts a Room3D on the screen in place of the district it was entered from. The room has a world of its own in a
## SubViewport; the district is switched off meanwhile (not drawn, not running), so a room costs what the room costs.
## `ROOMS` is the list of doors that open: a door in the layout whose words aren't here isn't built at all.

signal closed

const ROOMS := {
	"Storeroom door": "res://scripts/rooms/store_room.gd",
	"Visitor's Room door": "res://scripts/rooms/visitors_room.gd",
	"Boiler Room door": "res://scripts/rooms/boiler_room.gd",
	"Backstage Tent door": "res://scripts/rooms/backstage_tent.gd",
	"Fortune teller's nook, the moth": "res://scripts/rooms/moth_nook.gd",
	"Minutes Room door": "res://scripts/rooms/minutes_room.gd",
	"Counting House door": "res://scripts/rooms/counting_house.gd",
	"Lantern Workshop door": "res://scripts/rooms/lantern_workshop.gd",
	"Guest Corridor door": "res://scripts/rooms/guest_corridor.gd",
	"Beached cabin door": "res://scripts/rooms/beached_cabin.gd",
	"Sweet shop door": "res://scripts/rooms/sweet_shop.gd",
}
const FADE := 0.35
## How far the town's music sinks while he's indoors.
const INDOORS_DB := -9.0

var room: Room3D
## The room plays its own music: the town's goes right down.
var _district: Node3D
var _hidden: Array[CanvasLayer] = []
var _silenced: Array[AudioStreamPlayer] = []
var _farts_before := 0
var _fade: ColorRect


static func opens(door: String) -> bool:
	return ROOMS.has(door)


## Builds the room behind `door` and brings it up from black. The district is off from here until `closed`.
func open(district: Node3D, door: String) -> void:
	_district = district
	layer = 5
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_farts_before = int(district.get("farts_let"))
	for other: CanvasLayer in district.find_children("*", "CanvasLayer", true, false):
		if other != self and other.visible:
			other.visible = false
			_hidden.append(other)
	for p: AudioStreamPlayer in district.find_children("*", "AudioStreamPlayer", true, false):
		if p.playing and not p.stream_paused:
			p.stream_paused = true
			_silenced.append(p)
	district.process_mode = Node.PROCESS_MODE_DISABLED
	var outside := get_viewport()
	outside.disable_3d = true
	var frame := SubViewportContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = outside.msaa_3d
	view.screen_space_aa = outside.screen_space_aa
	view.scaling_3d_mode = outside.scaling_3d_mode
	view.scaling_3d_scale = outside.scaling_3d_scale
	view.positional_shadow_atlas_size = 2048
	frame.add_child(view)
	room = (load(ROOMS[door]) as GDScript).new() as Room3D
	view.add_child(room)
	room.left.connect(_close)
	var over := CanvasLayer.new()
	over.layer = 40
	add_child(over)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, FADE).set_delay(0.1)


func _process(_delta: float) -> void:
	if room == null:
		return
	_district.set("farts_let", _farts_before + room.farts)
	var music := Music.current()
	if music != null:
		music.hush(room.get("town_music_db") if room.get("town_music_db") != null else INDOORS_DB)


func _close() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE)
	await tw.finished
	_put_back()
	closed.emit()


func _put_back() -> void:
	if _district == null:
		return
	_district.set("farts_let", _farts_before + room.farts)
	get_viewport().disable_3d = false
	for other in _hidden:
		if is_instance_valid(other):
			other.visible = true
	for p in _silenced:
		if is_instance_valid(p):
			p.stream_paused = false
	_district.process_mode = Node.PROCESS_MODE_INHERIT
	_district = null


## Leaving for the title screen from indoors frees all this at once: the screen after it still needs its 3D.
func _exit_tree() -> void:
	if _district != null:
		get_viewport().disable_3d = false
