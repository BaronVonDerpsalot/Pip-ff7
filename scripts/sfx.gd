class_name Sfx
extends RefCounted
## One-off sounds and ambience loops from the private, git-ignored `local_music/sfx/<name>.ogg` (licensed downloads that
## must not be shared, docs/recipes/music.md, "Private sound effects"). Without it the repo's own of that name plays, if it has one
## (assets/audio/places/: the crickets and the marsh frogs); else there is silence.

const DIR := "res://local_music/sfx/"
const OWN := "res://assets/audio/places/"

static var _streams := {}
static var _players := {}


static func stream(name_: String) -> AudioStreamOggVorbis:
	if not _streams.has(name_):
		var path := DIR + name_ + ".ogg"
		if ResourceLoader.exists(path):   # first: a built game holds only the imported sound, not the .ogg itself
			_streams[name_] = load(path)
		elif FileAccess.file_exists(path):
			_streams[name_] = AudioStreamOggVorbis.load_from_file(path)
		else:
			_streams[name_] = load(OWN + name_ + ".ogg") if ResourceLoader.exists(OWN + name_ + ".ogg") else null
	return _streams[name_]


## Plays `name_` once. The player sits under the tree's root, so a screen change doesn't cut it, and a second call
## restarts it rather than stacking.
static func play(from: Node, name_: String, volume_db := 0.0) -> void:
	var s := stream(name_)
	if s == null or not from.is_inside_tree():
		return
	var p: AudioStreamPlayer = _players[name_] if is_instance_valid(_players.get(name_)) else null
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "Sfx_" + name_
		p.process_mode = Node.PROCESS_MODE_ALWAYS  # menus pause the tree
		p.stream = s
		p.bus = GameSettings.bus("Effects")
		p.autoplay = true
		_players[name_] = p
		from.get_tree().root.add_child.call_deferred(p)
	p.volume_db = volume_db
	if p.is_inside_tree():
		p.play()


## A looping ambience that lives and dies with `parent`; null when the file isn't there.
static func loop(parent: Node, name_: String, volume_db := 0.0) -> AudioStreamPlayer:
	var s := stream(name_)
	if s == null:
		return null
	s.loop = true
	var p := AudioStreamPlayer.new()
	p.name = "Loop_" + name_
	p.stream = s
	p.bus = GameSettings.bus(GameSettings.BEDS)
	p.volume_db = volume_db
	p.autoplay = true
	parent.add_child(p)
	return p
