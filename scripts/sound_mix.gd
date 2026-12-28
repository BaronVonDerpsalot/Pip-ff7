class_name SoundMix
extends Node
## Who may speak, and what sinks to make room for them (docs/recipes/sound-mix.md). One voice at a time: a Babble has a rank, a higher
## one cuts a lower one off, and a lower one that starts meanwhile has its words up and no sound. While anybody speaks the music and
## the beds of ambience go down by what their rank asks, and come back slowly.

## From least to most important. CHAT: Pip and Firefly as they walk. REPLY: somebody answering Pip. OWN: a game, a rap, anything that sees to
## its own music. CALL: somebody who needs him. TALK: a conversation he is in.
enum Rank { CHAT, REPLY, OWN, CALL, TALK }

const NOBODY := -1
## How loud each rank's voice is, in dB. Every voice is first brought to the same loudness (assets/voice/levels.json).
const VOICE_DB := {Rank.CHAT: -3.0, Rank.REPLY: -1.0, Rank.OWN: 0.0, Rank.CALL: 0.0, Rank.TALK: 0.0}
const MUSIC_DB := {Rank.CHAT: -5.0, Rank.REPLY: -5.0, Rank.OWN: 0.0, Rank.CALL: -10.0, Rank.TALK: -7.0}
## The crowd and the places sink by themselves under a conversation (CrowdAmbience, PlaceSounds), so not again here.
const BEDS_DB := {Rank.CHAT: -2.0, Rank.REPLY: -2.0, Rank.OWN: 0.0, Rank.CALL: -10.0, Rank.TALK: 0.0}
const DOWN := 24.0       ## dB a second, making room
const BACK := 4.0        ## and coming back
const HOLD_S := 0.7      ## after the last word, so it doesn't bob up between two sentences

static var _one: SoundMix
static var _voice: Babble          ## who has the floor
static var _held := NOBODY         ## a rank kept by hold()
static var _held_frame := -10

var music_db := 0.0
var beds_db := 0.0
var _last := NOBODY
var _since := INF


## The rank of whoever is speaking now, NOBODY for none.
static func rank_now() -> int:
	var rank := NOBODY
	if is_instance_valid(_voice) and _voice.speaking():
		rank = _voice.rank
	if PipVoice.talking():
		rank = maxi(rank, Rank.REPLY)
	if Engine.get_process_frames() - _held_frame <= 2:
		rank = maxi(rank, _held)
	return rank


## Whether somebody needs Pip, or is telling him something: everybody else leaves off.
static func wanted() -> bool:
	return rank_now() >= Rank.CALL


## `voice` would like to speak. False when somebody more important is; whoever had the floor otherwise stops.
static func take(voice: Babble) -> bool:
	_ensure(voice)
	if rank_now() > voice.rank:
		return false
	if is_instance_valid(_voice) and not is_same(_voice, voice) and _voice.speaking():
		_voice.stop()
	_voice = voice
	return true


## Keeps the floor for `rank` between its lines. Call every frame; stop calling and it is free again.
static func hold(from: Node, rank: Rank) -> void:
	_ensure(from)
	_held = rank
	_held_frame = Engine.get_process_frames()


static func _ensure(from: Node) -> void:
	if is_instance_valid(_one) or not from.is_inside_tree():
		return
	_one = SoundMix.new()
	_one.name = "SoundMix"
	_one.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child.call_deferred(_one)


func _process(delta: float) -> void:
	var rank := rank_now()
	if rank != NOBODY:
		_last = rank
		_since = 0.0
	else:
		_since += delta
		if _since > HOLD_S:
			_last = NOBODY
	music_db = _toward(music_db, MUSIC_DB.get(_last, 0.0), delta)
	beds_db = _toward(beds_db, BEDS_DB.get(_last, 0.0), delta)
	if music_db < 0.0 and Music.current() != null:
		Music.current().hush(music_db)
	var beds := AudioServer.get_bus_index(GameSettings.BEDS)
	if beds >= 0:
		AudioServer.set_bus_volume_db(beds, beds_db)


static func _toward(db: float, want: float, delta: float) -> float:
	return move_toward(db, want, (DOWN if want < db else BACK) * delta)
