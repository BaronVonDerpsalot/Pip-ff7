class_name MenuSound
extends RefCounted
## The menus' four sounds: MOVE to another row, PICK one, go BACK, and NO (that can't be done).
## The private click (Sfx, `menu_click`) plays when this copy of the game has it, pitched a little for each. A copy
## without it uses CC0 sounds that are in the repo, so the menus are never silent. All on the Effects bus, so the
## Effects volume turns them down.

enum Kind { MOVE, PICK, BACK, NO }

const KENNEY := "res://assets/minigames/platformer/kenney/"
## Kind -> [file, pitch, volume in dB] when there's no private click.
const OURS := {
	Kind.MOVE: ["land.ogg", 1.9, 8.0], Kind.PICK: ["coin.ogg", 1.0, -8.0],
	Kind.BACK: ["jump.ogg", 0.8, -16.0], Kind.NO: ["jump.ogg", 0.55, -14.0],
}
## Kind -> pitch of the private click.
const CLICK := {Kind.MOVE: 1.0, Kind.PICK: 1.15, Kind.BACK: 0.85, Kind.NO: 0.65}
const CLICK_DB := -8.0

static var _players := {}


static func play(kind: Kind) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var p: AudioStreamPlayer = _players[kind] if is_instance_valid(_players.get(kind)) else null
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "MenuSound%d" % kind
		p.process_mode = Node.PROCESS_MODE_ALWAYS  # menus pause the tree
		p.bus = GameSettings.bus("Effects")
		p.stream = Sfx.stream("menu_click")
		if p.stream != null:
			p.pitch_scale = CLICK[kind]
			p.volume_db = CLICK_DB
		else:
			var ours: Array = OURS[kind]
			p.stream = load(KENNEY + String(ours[0])) as AudioStream
			p.pitch_scale = ours[1]
			p.volume_db = ours[2]
		p.autoplay = true
		_players[kind] = p
		tree.root.add_child.call_deferred(p)
	elif p.is_inside_tree():
		p.play()
