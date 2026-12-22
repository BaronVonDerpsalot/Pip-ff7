class_name CartridgeTilt
extends Node
## The NES cartridge's tilt only counts in games built for it (docs/recipes/cartridge.md). The cartridge is an
## ordinary pad whose left stick is its tilt, so left alone it would walk Pip about. Instead the game gives it a
## joypad mapping of its own with the blow button and no sticks: nothing downstream (actions, menus, get_joy_axis)
## ever sees the tilt. A game that wants it adds `CartridgeTilt.new()` as a child; for as long as that node is in
## the tree and the game isn't paused, the sticks are mapped. Every other pad is left alone.

## Seeed's USB vendor id (the XIAO board), as Input.get_joy_info gives it.
const SEEED := "10374"

static var _allowed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_process(0.0)


func _process(_delta: float) -> void:
	allow(not get_tree().paused)  # so a card over the game isn't steered by a tipped cartridge


func _exit_tree() -> void:
	allow(false)


static func allow(on: bool) -> void:
	if on == _allowed:
		return
	_allowed = on
	for pad in Input.get_connected_joypads():
		apply(pad)


static func allowed() -> bool:
	return _allowed


## Over Bluetooth it is "Pip Cartridge"; over USB it goes by the board's own name or maker.
static func is_cartridge(pad_name: String, info: Dictionary) -> bool:
	var names := (pad_name + " " + String(info.get("raw_name", ""))).to_lower()
	return names.contains("pip cartridge") or names.contains("xiao") or String(info.get("vendor_id", "")) == SEEED


## A mapping in Godot's (SDL's) format: blow is button A, and with `tilt` the two left stick axes too.
static func mapping(guid: String, pad_name: String, tilt: bool) -> String:
	var sticks := "leftx:a0,lefty:a1," if tilt else ""
	return "%s,%s,a:b0,%s" % [guid, pad_name.replace(",", " "), sticks]


## Called for every pad at boot and as each is plugged in (game_menu.gd).
static func apply(pad: int) -> void:
	var pad_name := Input.get_joy_name(pad)
	var info := Input.get_joy_info(pad)
	# The line to look for in the log if a cartridge ever walks Pip: what the computer called it.
	print("pad %d: '%s' %s cartridge=%s" % [pad, pad_name, info, is_cartridge(pad_name, info)])
	if not is_cartridge(pad_name, info):
		return
	if not _allowed:
		# Let go of whatever it was holding, or the last tilt would stay held for good.
		for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var still := InputEventJoypadMotion.new()
			still.device = pad
			still.axis = axis
			still.axis_value = 0.0
			Input.parse_input_event(still)
	Input.add_joy_mapping(mapping(Input.get_joy_guid(pad), pad_name, _allowed), true)
