class_name PhoneLink
extends Node
## The game's end of Pip on the phone (docs/recipes/pip-phone.md, THE-447). The phone is a tilt sensor and a microphone for the
## games that ask for the cartridge's (CartridgeTilt), and what Pip has been given to wear here turns up there.
## The game does the calling: it asks the home network whether anybody is there, and the phone answers. That way round Windows has
## nothing to ask about its firewall, and nobody types an address. Everything is small JSON packets over UDP, each of which makes
## sense by itself, so a lost one costs nothing. The phone never sends sound, only how loud it is and whether somebody is blowing.
## On only where the debug menu is, until it has been tried on a real phone: not in Christine's copy yet. ScreenChanger starts it.

const PORT := 8790            ## the phone listens here
const CALL_EVERY := 2.0       ## seconds between "anybody there?" while there is no phone
const BEAT_EVERY := 0.25      ## and between words to one that is
const GONE_AFTER := 2.0       ## silence this long and it has gone
const STILL_AFTER := 0.4      ## without a fresh reading for this long the stick is let go
const MOVES: Array[String] = ["move_left", "move_right", "move_up", "move_down"]

static var _current: PhoneLink

var phone := ""               ## the phone we are talking to, "" for none
var tilt := Vector2.ZERO
var level := 0.0              ## 0 to 1, how loud it is at the phone
var blowing := false
var shakes := 0               ## counts up with every good shake
## For probes: where to call in place of the whole network.
var only_to: PackedStringArray = []

var _udp := PacketPeerUDP.new()
var _at := ""                 ## its address
var _port := 0
var _seq := -1
var _heard := 0.0             ## seconds since it last said anything
var _moved := 99.0            ## and since its last reading
var _beat := 0.0
var _phone_kit := -1          ## what the phone says it has: the `rev` of the last list it took
var _held := false
var _talk := false
var _id := ""


static func install(host: Node) -> void:
	if is_instance_valid(_current) or not wanted():
		return
	_current = PhoneLink.new()
	_current.name = "PhoneLink"
	host.add_child(_current)


static func wanted() -> bool:
	if OS.get_cmdline_user_args().has("--no-phone") or OS.has_feature("mobile") or OS.has_feature("web"):
		return false
	return DebugMenu.enabled() and DisplayServer.get_name() != "headless"


## A phone is there, being tipped about by somebody: it can stand in for the cartridge.
static func here() -> bool:
	return is_instance_valid(_current) and _current.phone != "" and _current._moved < GONE_AFTER


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_id = "%08x" % (hash(OS.get_unique_id() + OS.get_user_data_dir()) & 0xffffffff)   # the same every time, so the phone need only ask once
	if _udp.bind(0) != OK:
		set_process(false)
		return
	_udp.set_broadcast_enabled(true)


func _exit_tree() -> void:
	_let_go()
	_udp.close()
	if _current == self:
		_current = null


func _process(delta: float) -> void:
	_heard += delta
	_moved += delta
	while _udp.get_available_packet_count() > 0:
		var raw := _udp.get_packet()
		_take(raw, _udp.get_packet_ip(), _udp.get_packet_port())
	if phone != "" and _heard > GONE_AFTER:
		print("Phone: gone")
		phone = ""
	_beat -= delta
	if _beat <= 0.0:
		_beat = BEAT_EVERY if phone != "" else CALL_EVERY
		_speak()
	_steer()


func _speak() -> void:
	if phone == "":
		for ip in only_to if not only_to.is_empty() else everywhere():
			_send({"t": "hi", "game": _id, "name": OS.get_environment("COMPUTERNAME").capitalize()}, ip, PORT)
		return
	var own := kit()
	var rev := kit_rev(own)
	_send({"t": "beat", "game": _id, "want": CartridgeTilt.wants_phone(), "rev": rev}, _at, _port)
	if _phone_kit != rev:
		_send({"t": "kit", "game": _id, "rev": rev, "own": own}, _at, _port)


func _send(what: Dictionary, ip: String, port: int) -> void:
	what["pip"] = 1
	if _udp.set_dest_address(ip, port) == OK:
		_udp.put_packet(JSON.stringify(what).to_utf8_buffer())


## The whole of every home network this computer is on. Windows sends a plain 255.255.255.255 out of one adapter only, which may
## be a virtual machine's, so each one's own is tried as well (nearly every home network is a /24).
static func everywhere() -> PackedStringArray:
	var out: PackedStringArray = ["255.255.255.255"]
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			var all := ip.left(ip.rfind(".")) + ".255"
			if not out.has(all):
				out.append(all)
	return out


func _take(raw: PackedByteArray, ip: String, port: int) -> void:
	if raw.size() > 2000:
		return
	var json := JSON.new()
	if json.parse(raw.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var said: Dictionary = json.data
	if int(said.get("pip", 0)) != 1 or String(said.get("game", "")) != _id:
		return
	var who := String(said.get("phone", ""))
	if who == "" or (phone != "" and who != phone):
		return   # one phone at a time
	if phone == "":
		phone = who
		_seq = -1
		_moved = 99.0
		_beat = 0.0
		print("Phone: here")
	_at = ip
	_port = port
	_heard = 0.0
	match String(said.get("t", "")):
		"here":
			_phone_kit = int(said.get("rev", -1))
		"move":
			var n := int(said.get("n", 0))
			if n <= _seq and _seq - n < 1000:
				return   # overtaken on the way
			_seq = n
			_moved = 0.0
			tilt = Vector2(clampf(float(said.get("x", 0.0)), -1.0, 1.0), clampf(float(said.get("y", 0.0)), -1.0, 1.0))
			level = clampf(float(said.get("l", 0.0)), 0.0, 1.0)
			blowing = bool(said.get("b", false))
			shakes = int(said.get("s", 0))


## The tilt is the left stick and a blow is the talk button, as they are on the cartridge, and only while a game wants it.
func _steer() -> void:
	if phone == "" or not CartridgeTilt.allowed():
		_let_go()
		return
	var lean := tilt if _moved < STILL_AFTER else Vector2.ZERO
	_held = true
	for i in 4:
		var much := maxf([-lean.x, lean.x, -lean.y, lean.y][i], 0.0)
		if much > 0.0:
			Input.action_press(MOVES[i], much)
		else:
			Input.action_release(MOVES[i])
	_say_talk(blowing and _moved < STILL_AFTER)


func _let_go() -> void:
	if _held:
		_held = false
		for move in MOVES:
			Input.action_release(move)
	_say_talk(false)


## Sent as an event, so a card waiting for the button hears it too.
func _say_talk(on: bool) -> void:
	if on == _talk:
		return
	_talk = on
	var event := InputEventAction.new()
	event.action = "talk"
	event.pressed = on
	Input.parse_input_event(event)


## Everything he owns that can be seen on him: hats, things round his neck, what he bonks with.
static func kit() -> Array[String]:
	var out: Array[String] = []
	for id: String in GameState.inventory:
		if (id == PipHat.ITEM or PipWear.place_of(id) != "" or Gear.slot_of(id) == "bonk") and GameState.has_item(id):
			out.append(id)
	out.sort()
	return out


static func kit_rev(own: Array[String]) -> int:
	return ",".join(own).hash() & 0x7fffffff
