class_name MinigameSpot
extends Villager
## A creature that hosts a minigame (THE-192): an ordinary kit creature standing on a screen. Talk to it (`talk`,
## close enough, as with any villager), it says what the game is, and the minigame starts; leaving it brings Pip back to where he stood
## (MinigameLink). Which minigame, and where it stands, is data/minigames/spots.json (MinigameSpots), not scene
## editing. A small note bobs over it so it reads as something to try; it dims once the minigame has been played.

var spot_id := ""
var minigame := ""
var title := ""

## Its entry in spots.json: what it says before a go, and after a win.
var talks := {}

var _mark: Label
var _chatting := false
var _ready_at := 0.0


func _ready() -> void:
	conversation = ""
	conversation_awake = ""
	talk_range = 1.5  # generous: it is an invitation, and the creature stands in the walk path
	block_radius = 0.3  # only its feet: a villager's full berth sealed the path at the lily pad pool (THE-239)
	super._ready()
	add_to_group(&"minigame_spots")
	_ready_at = Time.get_ticks_msec() / 1000.0
	_mark = Label.new()
	_mark.text = "♪ " + title
	_mark.add_theme_font_size_override("font_size", 40)
	_mark.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	_mark.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	_mark.add_theme_constant_override("outline_size", 9)
	_mark.position = Vector2(-150, -330)
	_mark.size = Vector2(300, 0)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.modulate.a = 0.0
	add_child(_mark)


func _process(delta: float) -> void:
	super._process(delta)
	# The note shows when Pip is near enough to play, and bobs a little.
	var want := 1.0 if in_talk_range() and not MinigameLink.busy() else 0.0
	_mark.modulate.a = move_toward(_mark.modulate.a, want, delta * 4.0)
	_mark.position.y = -330.0 + sin(Time.get_ticks_msec() / 400.0) * 6.0


	if in_talk_range() and _free() and Time.get_ticks_msec() / 1000.0 - _ready_at > THANKS_AFTER:
		_thank()


## Seconds Pip has been back before the host speaks up.
const THANKS_AFTER := 1.0


func _free() -> bool:
	return not _chatting and _box == null and not _greeting and not MinigameLink.busy() and not Cutscene.running \
			and not bool(_pip.get("talking")) and not bool(_pip.get("scripted"))


## Pip is back from a go: the host has something to say about it, once.
func _thank() -> void:
	var due := MinigameSpots.word_due(talks)
	if due == "":
		return
	MinigameSpots.word_starts()
	await _say(due)
	MinigameSpots.word_said(talks)


## Talking gets what the game is about, and then the game.
func _talk(_id: String) -> void:
	if Time.get_ticks_msec() / 1000.0 - _ready_at < 0.6 or not _free():
		return
	await _say(MinigameSpots.intro(talks))
	GameState.set_flag(MinigameSpots.TALKED + spot_id)
	if is_inside_tree() and not Cutscene.running:
		await MinigameLink.start(self)


## A conversation given as "id res://lines/file.txt".
func _say(spec: String) -> void:
	if spec == "":
		return
	_chatting = true
	lines_file = spec.get_slice(" ", 1)
	await super._talk(spec.get_slice(" ", 0))
	_chatting = false
