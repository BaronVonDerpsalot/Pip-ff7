class_name MinigameSpots
extends RefCounted
## Where the minigames live in the world (THE-192): the list in data/minigames/spots.json, and the code that
## drops each spot's creature onto its screen as the screen loads (Screen._ready calls populate). One file says
## which minigame stands where, so moving one is an edit to that file and nothing else; the 3D overworld will
## read the same list with a world position in place of a screen and a point. How-to: docs/recipes/minigame-spots.md.

const FILE := "res://data/minigames/spots.json"
const SPOT_SCENE := "res://scenes/minigame_spot.tscn"
const SCREEN_DIR := "res://scenes/screens/"

## Flags for a spot's id: its host has introduced the game, and has thanked Pip for winning it.
const TALKED := "host_talked_"
const THANKED := "host_thanked_"
## What a first win is worth.
const WIN_PEBBLES := 15

static var _data := {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null:
		push_warning("MinigameSpots: no %s" % FILE)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_data = parsed
	else:
		push_warning("MinigameSpots: %s isn't valid JSON" % FILE)


## Every minigame: id -> {scene, title, dimension}.
static func minigames() -> Dictionary:
	_load()
	return _data.get("minigames", {})


## Every spot, as the file lists them.
static func spots() -> Array:
	_load()
	return _data.get("spots", [])


## Whether a host is there to be asked: its `when` checks (QuestLog, joined with +) pass. Most have none.
static func is_open(spot: Dictionary) -> bool:
	for chk in String(spot.get("when", "")).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false
	return true


## The flags that say a quest spot's game (one with `sets`) was got through: its own `won` flag, or a skip.
static func finished_flags(spot: Dictionary) -> Array:
	return [String(spot["won"]), "skipped_" + String(spot["minigame"])] if spot.has("sets") else []


## What a host says to Pip the first time he comes back having won, "" when it isn't due. A game says it was won with the
## flag its `done` names; a spot that is a step in a quest (`sets`) has its own ending.
static func thanks_due(spot: Dictionary) -> String:
	if spot.has("sets") or not has_won(spot) or GameState.get_flag(THANKED + String(spot.get("id", ""))):
		return ""
	return String(spot.get("won_talk", ""))


static func has_won(spot: Dictionary) -> bool:
	var done: String = (minigames().get(String(spot.get("minigame", "")), {}) as Dictionary).get("done", "")
	return done != "" and bool(GameState.get_flag(done, false))


## The host has said it: the pebbles, once.
static func thanked(spot: Dictionary) -> void:
	var flag := THANKED + String(spot.get("id", ""))
	if GameState.get_flag(flag):
		return
	GameState.set_flag(flag)
	Inventory.ensure_started()
	GameState.pebbles += WIN_PEBBLES


## What the host says before a go: `talk` the first time, `again` after that, or `again_won` once Pip has won, if it has one.
static func intro(spot: Dictionary) -> String:
	if not GameState.get_flag(TALKED + String(spot.get("id", ""))):
		return String(spot.get("talk", ""))
	return String(spot.get("again_won", spot.get("again", "")) if has_won(spot) else spot.get("again", ""))


## The scene path a spot's screen id names ("h1_bandstand_day_01" -> res://scenes/screens/h1_bandstand_day_01.tscn).
static func screen_path(screen_id: String) -> String:
	return SCREEN_DIR + screen_id + ".tscn"


## The spots that stand on one screen (by scene path).
static func spots_on(scene_path: String) -> Array:
	var out: Array = []
	for spot: Dictionary in spots():
		if screen_path(spot.get("screen", "")) == scene_path:
			out.append(spot)
	return out


## Drops each of this screen's spots in, under World, beside Pip. Called by Screen._ready, and again by the screen when
## its story scenes are over. False while the story still has something to play here.
static func populate(screen: Node, fade := false) -> bool:
	var world := screen.get_node_or_null("World")
	var spot_scene := load(SPOT_SCENE) as PackedScene
	if world == null or spot_scene == null:
		return true
	if screen is Screen and Prologue.story_waits(screen as Screen):
		return false  # one thing at a time: on a story run the minigame is here once this screen's scenes are over
	for spot: Dictionary in spots_on(screen.scene_file_path):
		var game: Dictionary = minigames().get(spot.get("minigame", ""), {})
		if game.is_empty():
			push_warning("MinigameSpots: spot %s names a minigame that isn't listed" % spot.get("id", "?"))
			continue
		var node := spot_scene.instantiate() as MinigameSpot
		node.name = String(spot.get("id", "spot")).to_pascal_case()
		node.spot_id = spot.get("id", "")
		node.minigame = spot.get("minigame", "")
		node.title = game.get("title", "")
		node.creature = spot.get("creature", "frog")
		if spot.get("skin", "") != "":
			node.skin = "res://assets/creatures/%s/skins/%s" % [node.creature, spot["skin"]]
		node.height_factor = spot.get("height_factor", 0.7)
		var at: Array = spot.get("at", [960, 800])
		node.position = Vector2(at[0], at[1])
		node.talks = spot
		world.add_child(node)
		if fade:
			node.modulate.a = 0.0
			node.create_tween().tween_property(node, "modulate:a", 1.0, 0.8)
	return true


## Whether nobody is standing where one of this screen's hosts goes, so none lands on top of Pip.
static func room_on(screen: Screen) -> bool:
	for spot: Dictionary in spots_on(screen.scene_file_path):
		var at := Vector2(spot["at"][0], spot["at"][1])
		if at.distance_to(screen.pip.position) < screen.height_at(at.y) * 0.8:
			return false
	return true
