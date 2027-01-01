class_name PocketLink
extends Node
## The phone's end of PhoneLink, which says how the two talk. It waits to be called, asks the person holding the phone the first
## time a game wants to use it, and from then on answers that game by itself.

signal asked(game: String, called: String)     ## a game we don't know is calling
signal given(own: Array)                       ## the list of what Pip owns in the game

const GONE_AFTER := 2.0
const SEND_EVERY := 1.0 / 60.0

var trusted: Array = []       ## ids of the games she has said yes to
var refused := {}             ## and no to, until the app is next opened
var me := ""                  ## this phone's own id
var rev := -1                 ## the list we have
var game := ""                ## the one we're with, "" for none
var playing := false          ## and it wants to be tipped about just now

## What the phone feels, filled in by the app.
var tilt := Vector2.ZERO
var level := 0.0
var blowing := false
var shakes := 0

var _udp := PacketPeerUDP.new()
var _at := ""
var _port := 0
var _heard := 0.0
var _send_in := 0.0
var _n := 0


func _ready() -> void:
	open()


func _exit_tree() -> void:
	_udp.close()


## Opened again when the app comes back to the front: Android may have shut it meanwhile.
func open() -> bool:
	_udp.close()
	if _udp.bind(PhoneLink.PORT) != OK:
		return false
	_udp.set_broadcast_enabled(true)   # on Android this is also what lets calls to everybody through
	return true


func trust(id: String) -> void:
	if not trusted.has(id):
		trusted.append(id)


func _process(delta: float) -> void:
	_heard += delta
	while _udp.get_available_packet_count() > 0:
		var raw := _udp.get_packet()
		_take(raw, _udp.get_packet_ip(), _udp.get_packet_port())
	if game != "" and _heard > GONE_AFTER:
		game = ""
		playing = false
	if not playing:
		return
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = maxf(_send_in + SEND_EVERY, 0.0)
		_n += 1
		_say({"t": "move", "n": _n, "x": snappedf(tilt.x, 0.001), "y": snappedf(tilt.y, 0.001),
			"l": snappedf(level, 0.01), "b": blowing, "s": shakes})


func _say(what: Dictionary) -> void:
	what.merge({"pip": 1, "phone": me, "game": game})
	if _udp.set_dest_address(_at, _port) == OK:
		_udp.put_packet(JSON.stringify(what).to_utf8_buffer())


func _take(raw: PackedByteArray, ip: String, port: int) -> void:
	if raw.size() > 8000:
		return
	var json := JSON.new()
	if json.parse(raw.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var said: Dictionary = json.data
	var who := String(said.get("game", ""))
	if int(said.get("pip", 0)) != 1 or who == "" or (game != "" and who != game):
		return
	if not trusted.has(who):
		if not refused.has(who):
			asked.emit(who, String(said.get("name", "")).left(24))
		return
	game = who
	_at = ip
	_port = port
	_heard = 0.0
	match String(said.get("t", "")):
		"beat":
			playing = bool(said.get("want", false))
		"kit":
			var own: Variant = said.get("own", [])
			if own is Array:
				rev = int(said.get("rev", -1))
				given.emit((own as Array).filter(func(id: Variant) -> bool: return id is String))
	_say({"t": "here", "rev": rev})
