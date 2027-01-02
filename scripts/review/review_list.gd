class_name ReviewList
extends CanvasLayer
## The in-game review list: what is waiting for the user's eye or ear, one press from the place to judge it.
## V, or R3 (click the right stick: at once in a game opened with Review, else after V or L3 + R3), opens the list of stops: a fight, a
## part of town, a subject. A stop holds everything that can be judged from there. Picking an item jumps there with the
## story set up and says what to look for; V / R3 again takes the verdict (good, needs work, skip) with a screenshot,
## then shows the rest of the stop. Whatever isn't judged stays on the list. Items are one file each
## in data/review/, so every job adds its own. Verdicts go to `review-results/` in the Pip FF7 folder, beside the
## repo. Jumping runs on a scratch game: the real run is put back afterwards and the real save slots are never
## written. Off in Christine's copy (DebugMenu.enabled). Recipe: docs/recipes/review-list.md.

const DIR := "res://data/review/"
const ACTION := &"review_list"
const PAD_BUTTON := JOY_BUTTON_RIGHT_STICK
const SANDBOX := "user://review/saves/"
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const WORLD := "res://scenes/wickwater_3d.tscn"
const CARD_WIDTH := 500.0  # the what-to-look-for card, small in the bottom right
const ROWS_SHOWN := 10
## Who has to judge an item, its "who", in list order. One without it counts as "benefit".
const GROUPS: Array[String] = ["me", "benefit", "probably", "claude"]
const GROUP_NAMES := {"first": "Most pressing, then your first hour", "me": "Needs you, 100%", "benefit": "Would benefit from you",
		"probably": "Claude can probably do alone", "claude": "Claude can 100% do alone"}
const REASONS: Array[String] = ["Looks wrong", "Sounds wrong", "Feels wrong", "It's broken", "Just needs work"]
const RENDERERS := {"gl_compatibility": "OpenGL", "mobile": "Vulkan", "forward_plus": "Forward+"}
const WORDS := {"good": "Good", "work": "Needs work", "skip": "Skipped"}

## Spots: where items are judged from, an item's "stop", and what the list calls it. One with none, or an unknown one, is
## under OTHER. The list shows spots by number, which is the order to walk them in.
const STOPS := {
	"divide_town": "The Divide, where you arrive",
	"tad": "Tad's garage and Posy's cart",
	"swamp_wood": "The Swamp Wood",
	"divide_race": "The kart race on the Landing",
	"divide_blocks": "The tall shared blocks",
	"divide_land": "The cliff, cave and estuary",
	"road": "The Strand road east, and fights",
	"strand": "Spawnbury's Strand, the beach",
	"reach": "Croaksworth's Reach, in plain grey",
	"quay": "Bell Tower Quay, first version",
	"sluice": "Sluice Works, in plain grey",
	"floating_market": "Floating Market, in plain grey",
	"cypress": "Cypress Banks, in plain grey",
	"sunken": "Sunken Quarter, in plain grey",
	"wilds": "The wild country between districts",
	"divide_tests": "The two test towns",
	"anywhere": "Anywhere: moving, noises and talk",
	"menus": "Anywhere: menus and screens",
	"talk": "Who says what, and how it sounds",
	"title": "Title, menus and controls",
	"marsh": "The marsh",
	"valley": "The valley road into Wickwater",
	"market": "Market Square",
	"bluebells": "The bluebells",
	"quests": "Side quests and who gives them",
	"festival": "The festival, the visitors and the road out",
	"finale": "The finale and the night after",
	"rooms": "Rooms you can walk into",
	"games": "Minigames",
	"lake_and_races": "The lake, the Rec and the barrows",
	"surprises": "Surprises and things to poke",
	"sounds": "Music and sounds about town",
	"looks": "Villagers, models and how Pip moves",
	"world": "Streets, grass and landmarks",
}
## A spot's number, which the user says on a call; its items are lettered under it. Never changed or reused. They start
## high so that no item's own number is one.
const SPOT_NO := {"divide_town": 501, "tad": 502, "divide_race": 503, "divide_blocks": 504, "divide_land": 505, "road": 506,
		"divide_tests": 507, "anywhere": 508, "menus": 509, "talk": 510, "title": 511, "marsh": 512, "valley": 513,
		"market": 514, "bluebells": 515, "quests": 516, "festival": 517, "finale": 518, "rooms": 519, "games": 520,
		"lake_and_races": 521, "surprises": 522, "sounds": 523, "looks": 524, "world": 525, "strand": 526,
		"reach": 527, "quay": 528, "sluice": 529, "floating_market": 530, "cypress": 531, "sunken": 532, "wilds": 533, "swamp_wood": 534, "other": 599}
## How to find a spot without knowing the place names.
const WHERE := {
	"divide_town": "The causeway is the long path you walk in on. The river and both banks are ahead of you.",
	"tad": "Coming up the causeway, the upturned boat on your right. Posy's sunken cart is beside it.",
	"divide_race": "The wooden landing at the top of the causeway, by the hedgehog with the chequered flag.",
	"divide_blocks": "Far side of town, among the houses: the four long, tall blocks.",
	"divide_land": "The high ground at the north end. Each item's page also teleports to its cave, waterfall and reeds.",
	"road": "The road that leaves The Divide eastwards, from the Duchess's bank.",
	"strand": "At the far end of the Strand road. The row of houses and the beach are ahead of you.",
	"reach": "The causeway runs straight ahead of you, up to the manor.",
	"quay": "You are on the road in from The Divide. The bell tower is the tall one, straight ahead up the hill.",
	"sluice": "You are at the bottom. The locks climb away from you, with a towpath on each side.",
	"floating_market": "You are up on the bluff. The town and the water are below you.",
	"cypress": "You are at the top, behind the manor. The road zigzags down to the water, 22 metres below.",
	"sunken": "You are on top of the old breakwater, with the drowned town below. Turn the tide with Talk: it's only walkable at low.",
	"wilds": "You are on the open moor. The tall tower ahead is at Bell Tower Quay; The Divide is behind you, to the south-west.",
	"divide_tests": "Test scenes of their own. Jumping to an item takes you there.",
	"anywhere": "Nothing here needs a particular place.",
	"swamp_wood": "The great dark wood in the wild country, between Croaksworth's Reach and Cypress Banks.",
	"menus": "Press Start or Tab for the pause menu. Nothing here needs a particular place.",
}
## Where "Teleport to this spot" puts Pip: [scene, x, z].
const SPOT_AT := {"divide_town": [DIVIDE, 22.0, 230.0], "tad": [DIVIDE, 38.0, 226.0], "divide_race": [DIVIDE, 39.5, 193.7],
		"divide_blocks": [DIVIDE, 195.0, 72.0], "divide_land": [DIVIDE, 187.0, 13.0],
		"swamp_wood": [DIVIDE, 622.0, 660.0]}
## Parts: the list serves one at a time, in this order, and each is wrapped up and pasted on its own. A spot belongs
## to its place's part, or to REST. An item that is about something met in more than one place says "part": "shared",
## and is judged once, there. tools/review/spots.py reads these two tables for the review call.
const PARTS := {
	"swamp": "The Swamp Wood",
	"strand": "Spawnbury's Strand",
	"quay": "Bell Tower Quay",
	"divide": "The Divide",
	"shared": "Shared things, judged once",
	"rest": "Everything else",
}
const SPOT_PART := {"swamp_wood": "swamp", "strand": "strand", "quay": "quay", "divide_town": "divide", "tad": "divide",
		"divide_race": "divide", "divide_blocks": "divide", "divide_land": "divide"}
const REST := "rest"
const OTHER := "other"
const OTHER_NAME := "Not sorted yet"
## A second item is "here" if it starts this near to where the last jump landed, set up the same way.
const HERE_M := 40.0
const HIDE_ACTION := &"review_card"
const HOLD_HIDE := 0.45  ## seconds R3 is held, with a card up, to hide or show it instead of opening the list
## What the review launcher passes, so R3 works from the start.
const ARG := "--review"
const HIDE_HELP := "U, or hold R3: hide or show the card."
const DEBUG_HELP := "Debug points: F1 (or L3 + R3) > Playtest helper, then K marks a moment and P copies the report."
const DIVIDE := "res://scenes/grey/tidesend.tscn"
## Places a "look" line can name, which the item's page then offers to teleport to: [word in the line, what the row
## says, x, z, how high to look for the ground (INF: the top)]. Wickwater's are its squares (data/districts/).
const DIVIDE_PLACES: Array = [
	["causeway", "the causeway", 22.0, 230.0, INF],
	["garage", "Tad's garage", 38.0, 226.0, INF],
	["sunken cart", "Posy's cart", 38.0, 226.0, INF],
	["landing", "the Landing", 39.5, 193.7, INF],
	["harbour", "the harbour", 39.5, 193.7, INF],
	["ferry", "the ferry", 80.0, 188.0, INF],
	["jammed gate", "the Jammed Gate", 84.0, 204.0, INF],
	["winch house", "the winch house", 107.0, 196.5, INF],
	["lookout", "the lookout", 187.0, 13.0, INF],
	["cave", "the cave mouth", 127.0, 7.0, 0.0],
	["waterfall", "the waterfall", 127.0, 7.0, 0.0],
	["reed isles", "the reed isles", 18.0, 150.0, INF],
	["estuary", "the estuary", 18.0, 150.0, INF],
	["lily pond", "the Lily Pond", 180.0, 56.0, 0.0],
]

## How far a town's story can be set, by name: an item's `jump.needs`, and the "Story:" rows of an item's page in The Divide. Each is added to what the
## item already sets, so an item names what it is about and no more. `heard`: talks had; `town`: what has happened there; `flags`: story flags.
const ARRIVED: Array[String] = ["dv_arrive_sight", "dv_arrive", "dv_arrive_quarrel", "dv_arrive_after", "dv_tad_flypast"]
const TAD_DOWN: Array[String] = ["dv_tolliver_gate", "dv_tad_runway", "dv_tad", "dv_tad_measure"]
const BRIDGE: Array[String] = ["dv_tolliver_gate", "dv_tad_runway", "dv_tad", "dv_tad_measure", "dv_winch_empty", "dv_hold_found", "dv_drain", "dv_flood", "dv_gate_murk"]
const STATES := {
	"tad_home": {"say": "Tad is at his boat, garage open", "heard": TAD_DOWN, "flags": {"tad_measured": true}},
	"cousins_met": {"say": "You've met both cousins (they can be raced for)", "heard": ["dv_tolliver_gate", "dv_archduke", "dv_duchess"], "flags": {}},
	"evening": {"say": "Bridge down, dusk, cousins waiting on it", "heard": BRIDGE, "flags": {"divide_bridge": true, "tad_measured": true},
			"town": {"has_drain": true, "has_flood": true, "has_hold": true, "owned_up": true, "drained": true, "flooded": true, "held": true, "done": true}},
	"day_after": {"say": "Bridge down and Tad's first night slept", "heard": BRIDGE + ["dv_tad_evening", "dv_tad_whose_side", "dv_tad_fetches", "dv_tad_bed", "dv_tad_night_1"],
			"flags": {"divide_bridge": true, "tad_measured": true, "tad_bed": true},
			"town": {"has_drain": true, "has_flood": true, "has_hold": true, "owned_up": true, "drained": true, "flooded": true, "held": true, "done": true}},
}

enum Page { CLOSED, LIST, STOP, VERDICT, REASON, NOTE, COPIED, JOT, PRAISE, ADD }
const TYPING: Array[Page] = [Page.NOTE, Page.JOT, Page.PRAISE, Page.ADD]  ## the pages with a box to type in

## Tests point this somewhere else; "" finds the Pip FF7 folder (results_dir).
static var store := ""
## Tests only: parked items count too, so they still have a list when every real item is judged or parked.
static var show_parked := false
static var _current: ReviewList

var page := Page.CLOSED
## The item being looked at, waiting for its verdict ({}: none).
var item := {}
## The stop whose sheet is up, or was last ("": none).
var stop := ""
## The part the list is showing. It stays put until he moves on, so a finished one can still be wrapped up.
var part := ""
var _judged := {}  # id -> verdict given since the game started, so a stop's sheet keeps them in sight
var _at_jump := {}  # the "jump" of the item last gone to, while the scratch run is on
var _kept := {}  # the real run while a scratch one is on
var _rows: Array[Dictionary] = []  # {"text", "note", "do": Callable}
var _sel := 0
var _was_paused := false
var _shot: Image
var _hold := 0.0  # seconds before the prompt shows
var _armed := false  # R3 opens the list: a game opened with Review, or V pressed once
var _card_off := false  # the card is put away until asked for
var _held := -1.0  # seconds R3 has been down with a card up; under 0 it isn't
var _followed := false  # the item's quest is still under way, so say when it's over
var _copy_said := ""  # the heading of the page after "Copy my reviews"
var _copy_note := ""
var _frames := FrameStats.new()  # how the game ran since the last jump
var _shooting := false  # a screenshot is being read back, which stalls a frame

var _window: PanelContainer
var _list: VBoxContainer
var _prompt: PanelContainer
var _prompt_text: Label
var _badge: Label
var _nav: MenuNav
var _edit: LineEdit
var _jot_from := Page.LIST  # where "Write a note" was picked


static func install(tree: SceneTree) -> void:
	if not DebugMenu.enabled() or is_instance_valid(_current):
		return
	LookTrial.add_key(ACTION, KEY_V)
	LookTrial.add_key(HIDE_ACTION, KEY_U)
	_current = ReviewList.new()
	_current.name = "ReviewList"
	tree.root.add_child(_current)


static func current() -> ReviewList:
	return _current if is_instance_valid(_current) else null


## What the phone's card button says: "Hide" or "Show" while an item is in hand, "" when there is no card to speak of.
func card_button() -> String:
	if item.is_empty() or page != Page.CLOSED:
		return ""
	return "Show" if _card_off else "Hide"


## A review item is being played, so things made to happen on demand are allowed.
static func reviewing() -> bool:
	return current() != null and not current()._at_jump.is_empty()


## The title screen calls this as it loads: whatever the scratch run did, the real one is back before Continue.
static func on_title() -> void:
	if current() != null:
		current()._restore()


# --- The items and the verdicts ---

static func items(parked := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	for file in dir.get_files():
		var name_ := file.trim_suffix(".remap")
		if not name_.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + name_))
		if parsed is Dictionary and (parked or show_parked or not (parsed as Dictionary).has("parked")):
			var it: Dictionary = parsed
			it["id"] = name_.trim_suffix(".json")
			out.append(it)
		else:
			if not parsed is Dictionary:
				push_warning("ReviewList: %s isn't valid JSON" % name_)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := int(a.get("order", 1000))
		var y := int(b.get("order", 1000))
		return String(a["id"]) < String(b["id"]) if x == y else x < y)
	return out


## The title with its number in front, which the user reads out on a call: "#12 Stone skimming".
static func named(it: Dictionary) -> String:
	var title := String(it.get("title", it.get("id", "")))
	return "#%d %s" % [int(it["no"]), title] if it.has("no") else title


## Where results.md, results.json and the screenshots go: `review-results/` in the folder that holds the repo, which
## is where the editor runs from and two folders up from builds/windows/. Anywhere else, user://review/.
static func results_dir() -> String:
	if store != "":
		return store
	var at := ProjectSettings.globalize_path("res://").trim_suffix("/") if OS.has_feature("editor") \
			else OS.get_executable_path().get_base_dir()
	for i in 4:
		if FileAccess.file_exists(at.path_join("Pip-ff7/project.godot")):
			return at.path_join("review-results")
		at = at.get_base_dir()
	return "user://review"


static func results() -> Dictionary:
	var path := results_dir().path_join("results.json")
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## The verdict on this version of an item ("" for none yet). A fix bumps the item's "rev", which asks again.
static func verdict_of(it: Dictionary, all: Dictionary) -> String:
	var r: Dictionary = all.get(it["id"], {})
	return String(r.get("verdict", "")) if int(r.get("rev", 1)) == int(it.get("rev", 1)) else ""


static func who_of(it: Dictionary) -> String:
	var who := String(it.get("who", ""))
	return who if who in GROUPS else "benefit"


## The list's heading for an unseen item: "first" (it has a "first", its place in the opening hour) or who judges it.
static func group_of(it: Dictionary) -> String:
	return "first" if it.has("first") else who_of(it)


## What still wants a verdict: the unseen first (the opening hour in play order, then a group at a time), then the
## skipped.
static func pending() -> Array[Dictionary]:
	var all := results()
	var fresh: Array[Dictionary] = []
	var skipped: Array[Dictionary] = []
	for it in items():
		match verdict_of(it, all):
			"":
				fresh.append(it)
			"skip":
				skipped.append(it)
	var out: Array[Dictionary] = fresh.filter(func(it: Dictionary) -> bool: return group_of(it) == "first")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["first"]) < int(b["first"]))
	for who in GROUPS:
		out.append_array(fresh.filter(func(it: Dictionary) -> bool: return group_of(it) == who))
	return out + skipped


static func stop_of(it: Dictionary) -> String:
	var id := String(it.get("stop", ""))
	return id if STOPS.has(id) else OTHER


static func stop_name(id: String) -> String:
	return String(STOPS.get(id, OTHER_NAME))


## What is pending, gathered by stop: {"id", "name", "items"}, in spot number order.
static func stops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_id := {}
	for it in pending():
		var id := stop_of(it)
		if not by_id.has(id):
			by_id[id] = {"id": id, "name": stop_name(id), "items": []}
			out.append(by_id[id])
		(by_id[id]["items"] as Array).append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return spot_no(a["id"]) < spot_no(b["id"]))
	return out


static func part_of(it: Dictionary) -> String:
	var id := String(it.get("part", SPOT_PART.get(stop_of(it), REST)))
	return id if PARTS.has(id) else REST


## The pending items of a part; `fresh` leaves out the skipped ones.
static func in_part(id: String, fresh := false) -> Array[Dictionary]:
	var all := results()
	return pending().filter(func(it: Dictionary) -> bool:
		return part_of(it) == id and (not fresh or verdict_of(it, all) == ""))


## The first part with something not yet looked at, else with something skipped.
static func first_part() -> String:
	for fresh: bool in [true, false]:
		for id: String in PARTS:
			if not in_part(id, fresh).is_empty():
				return id
	return REST


## The part after `id` that has something pending, going round ("" for no other).
static func part_after(id: String) -> String:
	var ids: Array = PARTS.keys()
	for i in range(1, ids.size()):
		var next: String = ids[(ids.find(id) + i) % ids.size()]
		if not in_part(next).is_empty():
			return next
	return ""


## A spot's number: "502".
static func spot_no(id: String) -> int:
	return int(SPOT_NO.get(id, SPOT_NO[OTHER]))


## What the user says for one item: its spot's number and a letter, "502b". Letters go by item number among the items of
## the spot that aren't parked, judged or not, so they hold still while a build is being played.
static func code(it: Dictionary) -> String:
	var at := stop_of(it)
	var before := 0
	for other in items():
		if stop_of(other) == at and int(other.get("no", 0)) < int(it.get("no", 0)):
			before += 1
	return "%d%s" % [spot_no(at), String.chr("a".unicode_at(0) + before)]


## The letters still pending at a spot, for its line in the list: "a b d".
static func letters(its: Array) -> String:
	var out := PackedStringArray()
	for it: Dictionary in its:
		out.append(code(it).right(1))
	out.sort()
	return " ".join(out)


## The places `it` talks about that can be teleported to: {"say", "at": Vector2, "from"}.
static func places_in(it: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var j: Dictionary = it.get("jump", {})
	var scene := String(j.get("scene", WORLD))
	if j.has("game") or (scene != DIVIDE and scene != WORLD):
		return out
	var text := " ".join(PackedStringArray(it.get("look", []))).to_lower()
	var table: Array = DIVIDE_PLACES if scene == DIVIDE else _squares()
	var taken: Array[Vector2] = []
	for p: Array in table:
		var at := Vector2(p[2], p[3])
		if text.contains(p[0]) and not taken.has(at):
			taken.append(at)
			out.append({"say": p[1], "at": at, "from": p[4]})
	return out


static func _squares() -> Array:
	var out: Array = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json"))
	if parsed is Dictionary:
		for s: Dictionary in (parsed as Dictionary).get("squares", []):
			var c: Array = s.get("c", s.get("at", []))
			if c.size() == 2:
				out.append([String(s["name"]).to_lower(), "the %s" % s["name"], float(c[0]), float(c[1]), INF])
	return out


## Whether what `j` needs is already set up and in reach after going to `there`.
static func covered(j: Dictionary, there: Dictionary) -> bool:
	if there.is_empty() or j.has("game") or there.has("game") or j.has("checks"):
		return false
	for key: String in ["scene", "chapter", "district", "marsh_3d", "entry", "towns", "light"]:
		if str(j.get(key, "")) != str(there.get(key, "")):
			return false
	var has: Dictionary = there.get("flags", {})
	var wants: Dictionary = j.get("flags", {})
	for flag: String in wants:
		if str(has.get(flag, "")) != str(wants[flag]):
			return false
	var a: Array = j.get("at", [])
	var b: Array = there.get("at", [])
	if a.size() == 2 and b.size() == 2:
		return Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1])) <= HERE_M
	return a.size() == b.size()


static func record(it: Dictionary, verdict: String, reason := "", note := "", shot: Image = null, scene := "", spot := "",
		perf := {}) -> void:
	var folder := results_dir()
	DirAccess.make_dir_recursive_absolute(folder)
	var all := results()
	var old: Dictionary = all.get(it["id"], {})
	if int(old.get("rev", 0)) == int(it.get("rev", 1)):   # judged again: what he noted the first time stays
		var kept := String(old.get("note", ""))
		if kept != "" and kept != note:
			note = kept if note == "" else kept + " / " + note
	var entry := {"rev": int(it.get("rev", 1)), "no": int(it.get("no", 0)), "title": it.get("title", it["id"]), "verdict": verdict, "reason": reason,
			"note": note, "at": Time.get_datetime_string_from_system(false, true), "pr": it.get("pr", ""),
			"card": it.get("card", ""), "scene": scene, "spot": spot, "shot": "",
			"renderer": RenderingServer.get_current_rendering_method()}
	if not perf.is_empty():
		entry["perf"] = perf
	if shot != null and verdict == "work":
		var file := "%s_%s.png" % [it["id"], Time.get_datetime_string_from_system().replace(":", "-")]
		if shot.save_png(folder.path_join(file)) == OK:
			entry["shot"] = file
	all[it["id"]] = entry
	var f := FileAccess.open(folder.path_join("results.json"), FileAccess.WRITE)
	if f == null:
		push_error("ReviewList: can't write %s" % folder)
		return
	f.store_string(JSON.stringify(all, "  "))
	f.close()
	_write_md()


## Notes that belong to no item, oldest first: {"at", "text", "where", "on"}.
static func free_notes() -> Array:
	var path := results_dir().path_join("notes.json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Array else []


static func record_note(text: String, where := "", shot: Image = null) -> void:
	if text.strip_edges() == "":
		return
	DirAccess.make_dir_recursive_absolute(results_dir())
	var all := free_notes()
	var entry := {"at": Time.get_datetime_string_from_system(false, true), "text": text.strip_edges(), "where": where,
			"on": OS.get_name()}
	var file := "note_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	if shot != null and shot.save_png(results_dir().path_join(file)) == OK:
		entry["shot"] = file
	all.append(entry)
	var f := FileAccess.open(results_dir().path_join("notes.json"), FileAccess.WRITE)
	if f == null:
		push_error("ReviewList: can't write %s" % results_dir())
		return
	f.store_string(JSON.stringify(all, "  "))
	f.close()
	_write_md()


## Notes added to items he hasn't judged yet, so that they pile up while he plays: item id -> [{"at", "text", "where"}]. They go with
## the verdict when he gives it (_decide).
static func drafts() -> Dictionary:
	var path := results_dir().path_join("drafts.json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Dictionary else {}


static func drafts_of(id: String) -> Array:
	return drafts().get(id, [])


static func add_draft(it: Dictionary, text: String, where := "") -> void:
	if text.strip_edges() == "":
		return
	var all := drafts()
	(all.get_or_add(it["id"], []) as Array).append({"at": Time.get_datetime_string_from_system(false, true), "text": text.strip_edges(),
			"where": where, "title": named(it)})
	_store_drafts(all)


static func _store_drafts(all: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(results_dir())
	var f := FileAccess.open(results_dir().path_join("drafts.json"), FileAccess.WRITE)
	if f == null:
		push_error("ReviewList: can't write %s" % results_dir())
		return
	f.store_string(JSON.stringify(all, "  "))
	f.close()
	_write_md()


static func _draft_text(n: Dictionary) -> String:
	return "%s%s" % [n["text"], " (%s)" % n["where"] if String(n.get("where", "")) != "" else ""]


## The notes waiting on items, a line each, for results.md and the copy.
static func _draft_lines(only := "") -> PackedStringArray:
	var out := PackedStringArray()
	var all := drafts()
	var ids: Array = all.keys()
	if only != "":
		var theirs := items(true).filter(func(it: Dictionary) -> bool: return part_of(it) == only).map(func(it: Dictionary) -> String: return it["id"])
		ids = ids.filter(func(id: String) -> bool: return theirs.has(id))
	for id: String in ids:
		for n: Dictionary in all[id]:
			out.append('%s [%s]: "%s" | %s | %s' % [n.get("title", id), id, n["text"], n.get("where", ""), n["at"]])
	return out


static func _free_key(n: Dictionary) -> String:
	return "free:%s:%s" % [n.get("at", ""), n.get("text", "")]


static func _free_text(n: Dictionary, before: Array) -> String:
	var parts := PackedStringArray(['"%s"' % n.get("text", "")])
	for key: String in ["where", "on", "at", "shot"]:
		if String(n.get(key, "")) != "":
			parts.append(String(n[key]))
	if before.has(_free_key(n)):
		parts.append("copied before")
	return " | ".join(parts)


static func _write_md() -> void:
	var folder := results_dir()
	var all := results()
	var lines := PackedStringArray(["# Review verdicts", "", "Written by the game (docs/recipes/review-list.md).", ""])
	for id: String in all:
		var e: Dictionary = all[id]
		lines.append("- **%s%s** `%s` rev %d: %s%s%s (%s, PR %s %s)%s%s" % ["#%d " % int(e["no"]) if int(e.get("no", 0)) > 0 else "", e["title"], id, int(e["rev"]),
				WORDS.get(e["verdict"], e["verdict"]), (", " + String(e["reason"])) if e["reason"] != "" else "",
				(': "%s"' % e["note"]) if e["note"] != "" else "", e["at"], str(e["pr"]).trim_suffix(".0"), e["card"],
				(" shot: " + String(e["shot"])) if e["shot"] != "" else "",
				(" at %s %s" % [e["scene"], e["spot"]]) if e["verdict"] == "work" else ""])
		if e.has("perf"):
			var p: Dictionary = e["perf"]
			lines.append("  - %s. %s: %s." % [FrameStats.say(p), p.get("place", "?"), FrameStats.say_setup(p.get("on", {}))])
	if not free_notes().is_empty():
		lines.append_array(PackedStringArray(["", "## Notes", ""]))
		for n: Dictionary in free_notes():
			lines.append("- " + _free_text(n, []))
	if not drafts().is_empty():
		lines.append_array(PackedStringArray(["", "## Notes so far on items not judged yet", ""]))
		for l in _draft_lines():
			lines.append("- " + l)
	var md := FileAccess.open(folder.path_join("results.md"), FileAccess.WRITE)
	if md != null:
		md.store_string("\n".join(lines) + "\n")


## Where the notes on dialogue lines are (DialogueNotes writes them there).
static func notes_dir() -> String:
	return store.path_join("game-notes") if store != "" else Companion.folder()


## Every note on a line from every run, oldest first: {"key", "day", "entry"}.
static func line_notes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var folder := notes_dir()
	if not DirAccess.dir_exists_absolute(folder):
		return out
	var files := Array(DirAccess.get_files_at(folder))
	files.sort()
	for file: String in files:
		if not file.ends_with(".jsonl"):
			continue
		var at := 0
		for raw in FileAccess.get_file_as_string(folder.path_join(file)).split("\n", false):
			at += 1
			var parser := JSON.new()  # a line half written when the app was killed is passed over, quietly
			if parser.parse(raw) != OK or not parser.data is Dictionary:
				continue
			var e: Dictionary = parser.data
			if e.get("type", "") == "note" and e.get("about", "") == "line":
				out.append({"key": "%s:%d" % [file, at], "day": file.get_slice("_", 0), "entry": e})
	return out


static func _copied_notes() -> Array:
	var path := results_dir().path_join("copied_notes.json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Array else []


static func _note_text(n: Dictionary, before: Array) -> String:
	var e: Dictionary = n["entry"]
	var line: Dictionary = (e.get("moment", {}) as Dictionary).get("line", {})
	var who := String(line.get("who", ""))
	var parts := PackedStringArray(['%s: "%s"' % [who if who != "" else "(over a head)", line.get("text", "")]])
	if String(e.get("tag", "")) != "":
		parts.append(String(e["tag"]))
	if String(e.get("text", "")) != "":
		parts.append('words: "%s"' % e["text"])
	parts.append("%s:%d" % [line["file"], int(line["line"])] if line.has("file") else "made up as the game runs, no file")
	parts.append(String(n["day"]))
	if before.has(n["key"]):
		parts.append("copied before")
	return " | ".join(parts)


## Every verdict and dialogue note saved on this device, as text to paste into the project chat: a phone's files can't
## be reached any other way. It reads what was saved, not the list, so items since changed or gone are in it too. The
## last line says how many there should be, so a paste that was cut shows. "" for nothing saved.
## With `only`, a part: its items' verdicts and waiting notes, and the notes not copied before, so the paste stays short.
static func copy_text(only := "") -> String:
	var path := results_dir().path_join("results.json")
	var all := results()
	var notes := line_notes()
	var jotted := free_notes()
	var waiting := _draft_lines(only)
	if only != "":
		var before := _copied_notes()
		notes = notes.filter(func(n: Dictionary) -> bool: return not before.has(n["key"]))
		jotted = jotted.filter(func(n: Dictionary) -> bool: return not before.has(_free_key(n)))
	var unread := ""
	if all.is_empty() and FileAccess.file_exists(path):
		var raw := FileAccess.get_file_as_string(path)
		if not raw.strip_edges() in ["", "{}"]:
			unread = "The reviews file doesn't read properly, so here it is as saved:\n%s" % raw
	if all.is_empty() and notes.is_empty() and jotted.is_empty() and waiting.is_empty() and unread == "":
		return ""
	var now := {}
	for it in items(true):
		now[it["id"]] = it
	var ids: Array = all.keys()
	if only != "":
		ids = ids.filter(func(id: String) -> bool: return now.has(id) and part_of(now[id]) == only)
		if ids.is_empty() and notes.is_empty() and jotted.is_empty() and waiting.is_empty() and unread == "":
			return ""
	ids.sort_custom(func(a: String, b: String) -> bool:
		var x := int(all[a].get("no", 0))
		var y := int(all[b].get("no", 0))
		return a < b if x == y else x < y)
	var lines := PackedStringArray()
	var shots := PackedStringArray()
	var counts := {}
	var setups := PackedStringArray()  # each said once, and lettered on the lines that had it
	for id: String in ids:
		var e: Dictionary = all[id]
		var verdict := String(e.get("verdict", ""))
		counts[verdict] = int(counts.get(verdict, 0)) + 1
		var rev := int(e.get("rev", 1))
		var name_ := "#%d" % int(e.get("no", 0)) if int(e.get("no", 0)) > 0 else "#?"
		var parts := PackedStringArray(["%s %s [%s]" % [name_, e.get("title", id), id], String(WORDS.get(verdict, verdict))])
		if String(e.get("reason", "")) != "":
			parts.append(String(e["reason"]))
		if String(e.get("note", "")) != "":
			parts.append('note: "%s"' % e["note"])
		parts.append("rev %d" % rev)
		if String(e.get("renderer", "")) != "":
			parts.append("on %s" % RENDERERS.get(e["renderer"], e["renderer"]))
		if not now.has(id):
			parts.append("no longer on the list")
		elif int(now[id].get("rev", 1)) != rev:
			parts.append("item has since changed, now rev %d" % int(now[id].get("rev", 1)))
		if e.get("perf") is Dictionary:
			var p: Dictionary = e["perf"]
			var on := FrameStats.say_setup(p.get("on", {}))
			if not setups.has(on):
				setups.append(on)
			parts.append("%s (setup %s)" % [FrameStats.say(p), String.chr("A".unicode_at(0) + setups.find(on))])
		if String(e.get("shot", "")) != "":
			parts.append("has a screenshot")
			shots.append(name_)
		lines.append(" | ".join(parts))
	var total := PackedStringArray()
	for verdict: String in counts:
		total.append("%d %s" % [counts[verdict], String(WORDS.get(verdict, verdict)).to_lower()])
	lines.insert(0, "MY REVIEWS: %d%s" % [ids.size(), " (%s)" % ", ".join(total) if not total.is_empty() else ""])
	if only != "":
		lines.insert(1, "PART: %s" % PARTS[only])
	for i in setups.size():
		lines.append("SETUP %s: %s" % [String.chr("A".unicode_at(0) + i), setups[i]])
	if unread != "":
		lines.append(unread)
	if not shots.is_empty():
		lines.append("Screenshots stay on the device. These have one: %s." % ", ".join(shots))
	if not jotted.is_empty():
		var before := _copied_notes()
		var fresh := jotted.filter(func(n: Dictionary) -> bool: return not before.has(_free_key(n))).size()
		lines.append("NOTES: %d (%d new)" % [jotted.size(), fresh])
		for n: Dictionary in jotted:
			lines.append(_free_text(n, before))
	if not waiting.is_empty():
		lines.append("NOTES SO FAR, NOT JUDGED YET: %d" % waiting.size())
		lines.append_array(waiting)
	if not notes.is_empty():
		var before := _copied_notes()
		var fresh := notes.filter(func(n: Dictionary) -> bool: return not before.has(n["key"])).size()
		lines.append("NOTES ON LINES: %d (%d new)" % [notes.size(), fresh])
		for n in notes:
			lines.append(_note_text(n, before))
	var count := ids.size() + jotted.size() + waiting.size() + notes.size()
	lines.append("END: %d of %d" % [count, count])
	return "\n".join(lines)


func _copy(only := "") -> void:
	var text := copy_text(only)
	var count := results().size()
	var notes := line_notes()
	var jotted := free_notes()
	var keys := notes.map(func(n: Dictionary) -> String: return n["key"])   # all are now copied, here or before
	keys.append_array(jotted.map(_free_key))
	if only != "":   # say what is in this paste
		var before := _copied_notes()
		var now := {}
		for it in items(true):
			now[it["id"]] = it
		count = results().keys().filter(func(id: String) -> bool: return now.has(id) and part_of(now[id]) == only).size()
		notes = notes.filter(func(n: Dictionary) -> bool: return not before.has(n["key"]))
		jotted = jotted.filter(func(n: Dictionary) -> bool: return not before.has(_free_key(n)))
	DisplayServer.clipboard_set(text)
	if DisplayServer.clipboard_get() == text:
		_copy_said = "Copied %d review%s, %d note%s and %d line note%s" % [count, "" if count == 1 else "s",
				jotted.size(), "" if jotted.size() == 1 else "s", notes.size(), "" if notes.size() == 1 else "s"]
		DirAccess.make_dir_recursive_absolute(results_dir())
		var f := FileAccess.open(results_dir().path_join("copied_notes.json"), FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(keys))
		_copy_note = "Paste it into the project chat.\nThe last line should start with END. If it doesn't, the paste was cut short."
	else:
		_copy_said = "The copy didn't work"
		_copy_note = "The clipboard didn't hold all of it. Your reviews are still saved. Say so in the project chat."
	_open(Page.COPIED)


# --- Jumping ---

## Sets the story up and goes to the item's place, on a scratch run.
func jump(it: Dictionary, arrived := false) -> void:
	if ScreenChanger.busy:
		return
	_close()
	_prompt.visible = false
	if PauseMenu.is_open:
		PauseMenu.close()
	if MinigameLink.active():
		MinigameLink.drop()
	_keep()
	_frames.reset()
	item = it
	stop = stop_of(it)
	var j: Dictionary = it.get("jump", {})
	_at_jump = j
	SaveGame.new_game()
	j = with_needs(j)
	_set_up(j)
	_show_prompt()
	var at: Array = j.get("at", [])
	if j.has("game"):
		var spot := _spot_of_game(String(j["game"]))
		await MinigameLink.start_game(get_tree(), j["game"], WORLD, Vector3(spot.x, 0.0, spot.y), 0.0)
		return
	var scene := String(j.get("scene", WORLD))
	if j.has("district"):   # Tidesend: which district `at` is in
		load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	if at.size() == 2:
		SaveGame.place_at(scene, Vector3(at[0], 0.0, at[1]), float(j.get("heading", 0.0)))
	if (arrived or j.get("told", false)) and not j.has("towns"):   # an item with its own state of the story keeps it
		# A teleport is to look at one thing: The Divide's walk-in story is taken as told, or it takes the camera.
		GameState.towns["divide"] = {"heard": {"dv_arrive_sight": 1, "dv_arrive": 1, "dv_arrive_quarrel": 1, "dv_arrive_after": 1,
				"dv_tolliver_gate": 1, "dv_tad_flypast": 1}}
	await ScreenChanger.go(scene, StringName(j.get("entry", "")))
	if at.size() == 2:
		_onto_open_ground(Vector2(at[0], at[1]))
	if j.has("light"):
		_light(String(j["light"]))


## Turns a Tidesend town's light to one of TownDusk's looks, whatever the story says the time is.
func _light(to: String) -> void:
	TownDusk.held = to
	for i in 40:   # the town may still be going up
		var dusks := get_tree().root.find_children("TownDusk", "CanvasLayer", true, false)
		for d in dusks:
			d.call("turn", to)
		if not dusks.is_empty():
			return
		var town: Node3D = get_tree().current_scene.get("here") if get_tree().current_scene != null else null
		if i > 3 and town != null and town.get("built"):   # no story has made an evening here: it gets one for the look
			var dusk := TownDusk.new(town)
			town.add_child(dusk)
			dusk.turn(to)
			return
		await get_tree().create_timer(0.5).timeout


## `j` with every state in its "needs" written into its town, flags and district.
static func with_needs(j: Dictionary) -> Dictionary:
	if not j.has("needs"):
		return j
	var out := j.duplicate(true)
	out["district"] = out.get("district", "divide")
	var towns: Dictionary = out.get_or_add("towns", {})
	var divide: Dictionary = towns.get_or_add("divide", {})
	var heard: Dictionary = divide.get_or_add("heard", {})
	var flags: Dictionary = out.get_or_add("flags", {})
	var needs: Array = out["needs"]
	if needs.size() > 0:
		for id: String in ARRIVED:
			heard[id] = 1
	for need: String in needs:
		var state: Dictionary = STATES.get(need, {})
		for id: String in state.get("heard", []):
			heard[id] = 1
		for key: String in state.get("town", {}):
			divide[key] = state["town"][key]
		for flag: String in state.get("flags", {}):
			if not flags.has(flag):   # an item that says otherwise about one keeps its say
				flags[flag] = state["flags"][flag]
	return out


## Sets the story to `need` and goes back to the item's place.
func switch_story(it: Dictionary, need: String) -> void:
	var there := it.duplicate(true)
	var j: Dictionary = there.get_or_add("jump", {})
	var needs: Array = j.get_or_add("needs", [])
	if not needs.has(need):
		needs.append(need)
	await jump(there)


static func _set_up(j: Dictionary) -> void:
	ViewPrefs.marsh_for_now = j.get("marsh_3d", false)
	QuestNudge.focus.assign(_quests_of(j))
	QuestNudge.people = j.get("people", {})
	QuestNudge.look_at(_sights_of(j))
	if j.has("chapter"):
		_finish_earlier(j["chapter"])
		StorySpine.jump(j["chapter"])
		for c in StorySpine.chapters():
			GameState.flags["linked:" + String(c["id"])] = true  # no catch-up talk on arrival
	for chk: String in j.get("checks", []):   # what has to be true besides flags, such as who is awake
		_pass_check(chk)
	var flags: Dictionary = j.get("flags", {})
	for flag: String in flags:
		GameState.flags[flag] = flags[flag]
	var towns: Dictionary = j.get("towns", {})   # how far a town's own story has got, as a save keeps it
	for town: String in towns:
		GameState.towns[town] = (towns[town] as Dictionary).duplicate(true)
	for thing: String in j.get("items", []):   # what has to be in his bag, such as a hat
		if not GameState.has_item(thing):
			GameState.add_item(thing)
	if j.has("pebbles"):   # to shop with
		Inventory.ensure_started()
		GameState.pebbles = int(j["pebbles"])
	QuestLog.refresh(true)


## The quests an item is about, `jump.quest`: one id or a list, in the order to do them.
static func _quests_of(j: Dictionary) -> Array:
	var q: Variant = j.get("quest", [])
	return q if q is Array else [q]


## The places an item is about, `jump.see`. An item in the town with no quest, people or places points at the spot it
## starts from, never at whatever the chapter wants next.
static func _sights_of(j: Dictionary) -> Array:
	if j.has("see") or j.has("quest") or j.has("people"):
		return j.get("see", [])
	if j.has("game"):
		var spot := _spot_of_game(String(j["game"]))
		return [{"at": [spot.x, spot.y], "say": "The minigame starts here."}] if spot != Vector2.ZERO else []
	return [{"at": j["at"]}] if j.has("at") and String(j.get("scene", WORLD)) == WORLD else []


## The chapters before `chapter` as if played: their main quests done, what they set set, and what they had Pip find found.
## Without it the first chapter's letter stays the thing to do, whichever chapter an item is in.
static func _finish_earlier(chapter: String) -> void:
	var targets: Dictionary = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater_map.json"))
	if parsed is Dictionary:
		targets = (parsed as Dictionary).get("quests", {})
	for c in StorySpine.chapters():
		if c["id"] == chapter:
			return
		for chk: String in c["done"]:
			_pass_check(chk)
		for q: String in c["main"]:
			for step: Dictionary in QuestLog.quest(q).get("steps", []):
				_pass_check(step["check"])
			for list: Array in (targets.get(q, {}) as Dictionary).values():
				for t: String in list:
					if t.begins_with("item:") or t.begins_with("hunt:"):
						GameState.flags[t.get_slice(":", 1) + "_found"] = true
			QuestLog.settle(q)


## Makes one quest check true. Straight into the run, so nothing toasts.
static func _pass_check(chk: String) -> void:
	var p := chk.split(":")
	match p[0]:
		"flag":
			GameState.flags[p[1]] = int(p[2]) if p.size() > 2 else true
		"woken":
			_set_woken(p[1])
		"wake_all":
			for v in QuestLog.villager_roster():
				if p[1] == "*" or v["area"] == p[1]:
					_set_woken(v["npc"])


static func _set_woken(npc: String) -> void:
	var flags: Dictionary = GameState.npcs.get_or_add(npc, {})
	flags["woken"] = true


static func _spot_of_game(game: String) -> Vector2:
	for s: Dictionary in MinigameSpots.spots():
		if s.get("minigame", "") == game:
			var at: Array = s.get("lantern_market", [0, 0])
			return Vector2(at[0], at[1])
	return Vector2.ZERO


## A spot written by hand may be inside a stall: step to the nearest open ground.
func _onto_open_ground(p: Vector2) -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("_free") or not (scene.get("_pip") is Node3D):
		return
	var pip := scene.get("_pip") as Node3D
	var put := p
	# The town is still being built round him as it opens, so a house may go up on the spot after he is stood there: look
	# again for a few seconds, for as long as he hasn't walked off.
	for i in 16:
		if Vector2(pip.position.x, pip.position.z).distance_to(put) > 0.6:
			return
		if not bool(scene.call("_free", put)):
			put = _nearest_free(scene, p)
			pip.position = Vector3(put.x, pip.position.y, put.y)
		await scene.get_tree().create_timer(0.3).timeout
		if not is_instance_valid(scene) or not is_instance_valid(pip):
			return


static func _nearest_free(scene: Node, p: Vector2) -> Vector2:
	for ring in range(1, 16):
		for k in 16:
			var q := p + Vector2.from_angle(TAU * k / 16.0) * ring
			if bool(scene.call("_free", q)):
				return q
	return p


## Puts the real run aside and sends every save to the sandbox.
func _keep() -> void:
	if not _kept.is_empty():
		return
	var scene := get_tree().current_scene
	_kept = {"run": GameState.to_dict(), "folder": SaveGame.folder, "slot": SaveGame.last_slot,
			"scene": scene.scene_file_path if scene != null else TITLE_SCENE, "spot": SaveGame.spot_of(scene)}
	SaveGame.folder = SANDBOX
	SaveGame.clear_all()


func _restore() -> void:
	if _kept.is_empty():
		return
	GameState.from_dict(_kept["run"])
	SaveGame.folder = _kept["folder"]
	SaveGame.last_slot = _kept["slot"]
	ViewPrefs.marsh_for_now = false
	_at_jump = {}
	QuestNudge.focus.clear()
	QuestNudge.people = {}
	QuestNudge.look_at([])
	_kept = {}


## Ends reviewing: the real run comes back, and Pip goes where he was when it began.
func finish() -> void:
	if ScreenChanger.busy:
		return
	_close()
	item = {}
	_prompt.visible = false
	if _kept.is_empty():
		return
	var scene: String = _kept["scene"]
	var spot: Dictionary = _kept["spot"]
	if MinigameLink.active():
		MinigameLink.drop()
	_restore()
	if not spot.is_empty():
		SaveGame.place_at(scene, spot["position"], spot["heading"])
	ScreenChanger.go(scene, &"")


## Goes to the item if the game isn't set up for it, and waits until the place is there. False if it couldn't.
func _go_to(it: Dictionary, arrived := false) -> bool:
	if not _is_there(it):
		await jump(it, arrived)
	else:
		item = it
		stop = stop_of(it)
		_close()
		_show_prompt()
	for i in 600:
		if not is_inside_tree():
			break
		if not ScreenChanger.busy and get_tree().current_scene != null:
			return item == it
		await get_tree().process_frame
	return false


## Puts Pip at one of the item's places.
func teleport(it: Dictionary, place: Dictionary) -> void:
	if not await _go_to(it, true):
		return
	var scene := get_tree().current_scene
	var at: Vector2 = place["at"]
	var town: Variant = scene.get("here")
	if town is Node and (town as Node).has_method("put_pip"):
		(town as Node).call("put_pip", at, place["from"])
	elif scene.get("_pip") is Node3D:
		var pip := scene.get("_pip") as Node3D
		pip.position = Vector3(at.x, pip.position.y, at.y)
		_onto_open_ground(at)


## Sets off what the item otherwise waits for, its "make": "rain" or "clock".
func make_happen(it: Dictionary) -> void:
	if not await _go_to(it):
		return
	for i in 40:  # the square may still be filling up
		var scene := get_tree().current_scene
		match String(it.get("make", "")):
			"rain":
				if scene.get("rain") != null:
					scene.get("rain").start()
					return
			"clock":
				if scene.get("clock") != null and scene.get("clock").begin():
					return
		await get_tree().create_timer(0.5).timeout


# --- Pages ---

func _open(which: Page) -> void:
	if page == Page.CLOSED:
		RoadFight.hold(true)
		_was_paused = get_tree().paused
		get_tree().paused = true
		_nav.rest()
	page = which
	_prompt.visible = false
	_window.visible = true
	_sel = 0
	_rows = []
	var title := ""
	match which:
		Page.LIST:
			var all := results()
			if part == "":
				part = first_part()
			var count := in_part(part, true).size()
			var skipped_here := in_part(part).size() - count
			for group in stops():
				var its: Array = (group["items"] as Array).filter(func(it: Dictionary) -> bool: return part_of(it) == part)
				if its.is_empty():
					continue
				var names := PackedStringArray()
				for it: Dictionary in its.slice(0, 4):
					names.append("%s %s" % [code(it).right(1), named(it)])
				if its.size() > 4:
					names.append("and %d more" % (its.size() - 4))
				var skipped := its.filter(func(it: Dictionary) -> bool: return verdict_of(it, all) == "skip").size()
				var mark := "  (%d skipped)" % skipped if skipped > 0 else ""
				_rows.append({"text": "%d  %s  (%s)%s" % [spot_no(group["id"]), group["name"], letters(its), mark], "note": "\n".join(names),
						"do": _open_stop.bind(group["id"]), "stop": group["id"]})
			var wrap: Array[Dictionary] = []
			if copy_text(part) != "":
				wrap.append({"text": "Wrap up this part", "note": "Copies what you judged here, and any new notes, to paste into the project chat.",
						"do": _copy.bind(part)})
			var next := part_after(part)
			if next != "":
				wrap.append({"text": "Next part: %s  (%d)" % [PARTS[next], in_part(next).size()],
						"note": "What you haven't judged here stays on the list.", "do": _show_part.bind(next)})
			title = "Part %d of %d: %s\n" % [PARTS.keys().find(part) + 1, PARTS.size(), PARTS[part]]
			if count > 0:
				title += "To review: %d" % count
			else:
				title += ("All looked at, %d skipped." % skipped_here) if skipped_here > 0 else "All done."
				title += " Wrap it up, then the next part." if not wrap.is_empty() else ""
			if count == 0:   # done: wrapping up is the thing to do
				_rows = wrap + _rows
			else:
				_rows.append_array(wrap)
			_rows.append(_jot_row())
			if not _kept.is_empty():
				_rows.append({"text": "Finish reviewing", "note": "Back to where you were. Your save hasn't been touched.", "do": finish})
			if copy_text() != "":
				_rows.append({"text": "Copy my reviews", "note": "Every verdict and note on a line, as text to paste into the project chat.", "do": _copy})
			_rows.append({"text": "Close", "note": "", "do": _close})
		Page.STOP:
			var all := results()
			var left := 0
			for it in _on_stop(stop):
				var verdict := verdict_of(it, all)
				if verdict == "" or verdict == "skip":
					left += 1
				var mark := "" if verdict == "" else "  (%s)" % String(WORDS.get(verdict, verdict)).to_lower()
				if verdict == "" and covered(it.get("jump", {}), _at_jump):
					mark = "  (here)"
				_rows.append({"text": "%s  %s%s" % [code(it).right(1), named(it), mark], "note": "\n".join(PackedStringArray(it.get("look", []))),
						"do": _pick.bind(it), "id": it["id"], "open": verdict == ""})
			title = "%d  %s: %d to judge" % [spot_no(stop), stop_name(stop), left]
			if WHERE.has(stop):
				title += "\n" + String(WHERE[stop])
			var spot := _spot_row(stop)
			if not spot.is_empty():
				_rows.append(spot)
			_rows.append(_jot_row())
			_rows.append({"text": "All the spots", "note": "", "do": _open.bind(Page.LIST)})
			_rows.append({"text": "Close", "note": "Carry on looking. V / R3 brings this back.", "do": _close})
		Page.VERDICT:
			title = "%s · %s" % [code(item), named(item)]
			var look := "\n".join(PackedStringArray(item.get("look", [])))
			var there := _is_there(item)
			var go := {"text": "Start it again" if there else "Take me there", "note": look, "do": jump.bind(item)}
			if not there:
				_rows.append(go)
			var so_far := drafts_of(item["id"])
			if not so_far.is_empty():
				title += "\n%d note%s so far" % [so_far.size(), "" if so_far.size() == 1 else "s"]
			_rows.append({"text": "Good", "note": look, "do": _decide.bind("good")})
			_rows.append({"text": "Good, and here's why...", "note": "Type what's great about it, or what it makes you think of. Enter saves it.", "do": _open.bind(Page.PRAISE)})
			_rows.append({"text": "Needs work", "note": look, "do": _open.bind(Page.REASON)})
			_rows.append({"text": "Add a note, and carry on", "note": "Keeps it open. The notes pile up here, and go in with your verdict." + _so_far(so_far), "do": _open.bind(Page.ADD)})
			_rows.append({"text": "Skip for now", "note": look, "do": _decide.bind("skip")})
			if there:
				_rows.append({"text": "Keep looking", "note": look, "do": _close})
				_rows.append(go)
			if item.has("make"):
				_rows.append({"text": "Make it happen now", "note": "Sets it off, without waiting for chance.", "do": make_happen.bind(item)})
			for place: Dictionary in places_in(item):
				_rows.append({"text": "Teleport: %s" % place["say"], "note": look, "do": teleport.bind(item, place)})
			if String((item.get("jump", {}) as Dictionary).get("scene", "")) == DIVIDE:
				for need: String in STATES:
					_rows.append({"text": "Story: %s" % STATES[need]["say"], "note": "Starts the item again with this already done.", "do": switch_story.bind(item, need)})
			if there:
				_rows.append({"text": "Put it down", "note": "Takes its card away, unjudged. It stays on the list.", "do": _drop})
			_rows.append(_jot_row())
			_rows.append({"text": "Others at this spot", "note": "Judge any of them, in any order.", "do": _open_stop.bind(stop_of(item))})
			_rows.append({"text": "All the spots", "note": "", "do": _open.bind(Page.LIST)})
		Page.REASON:
			title = "What's wrong?"
			var so_far := drafts_of(item["id"])
			if not so_far.is_empty():
				_rows.append({"text": "Send my %d note%s" % [so_far.size(), "" if so_far.size() == 1 else "s"], "note": _so_far(so_far).strip_edges(), "do": _decide.bind("work")})
			for reason in REASONS:
				_rows.append({"text": reason, "note": "Saved with a screenshot of what you just saw.", "do": _decide.bind("work", reason)})
			_rows.append({"text": "Type a note...", "note": "Enter saves it.", "do": _open.bind(Page.NOTE)})
		Page.NOTE:
			title = "Note, then Enter"
		Page.JOT:
			title = "Note about anything, then Enter"
		Page.PRAISE:
			title = "What's good about it? Then Enter"
		Page.ADD:
			title = "A note for this one, then Enter"
		Page.COPIED:
			title = _copy_said
			_rows.append({"text": "Back to the list", "note": _copy_note, "do": _open.bind(Page.LIST)})
			_rows.append({"text": "Close", "note": _copy_note, "do": _close})
	_draw(title)


func _draw(title: String) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_list.add_child(_text(title, 52, Color(1.0, 0.87, 0.45)))
	if page in TYPING:
		_edit = LineEdit.new()
		_edit.add_theme_font_size_override("font_size", 40)
		match page:
			Page.JOT:
				_edit.text_submitted.connect(_jot)
			Page.ADD:
				_edit.text_submitted.connect(_add_note)
			Page.PRAISE:
				_edit.text_submitted.connect(func(note: String) -> void: _decide("good", "", note))
			_:
				_edit.text_submitted.connect(func(note: String) -> void: _decide("work", "", note))
		_list.add_child(_edit)
		_edit.grab_focus()
		return
	var first := clampi(_sel - ROWS_SHOWN + 1, 0, maxi(0, _rows.size() - ROWS_SHOWN))
	for i in range(first, mini(first + ROWS_SHOWN, _rows.size())):
		_list.add_child(_text(("►  " if i == _sel else "     ") + String(_rows[i]["text"]), 36 if page == Page.LIST else 40,
				Color(1.0, 0.87, 0.45) if i == _sel else Color.WHITE))
	var note := String(_rows[_sel]["note"]) if _sel < _rows.size() else ""
	if note != "":
		_list.add_child(HSeparator.new())
		_list.add_child(_text(note, 32, Color(0.82, 0.9, 1.0)))
	var jumps := "Left / right changes stop.   " if page == Page.STOP else ""
	_list.add_child(_text("Talk / Enter / A picks.   " + jumps + ("Esc / B closes." if page == Page.LIST else "Esc / B goes back."), 24, Color(0.65, 0.7, 0.8)))
	_list.add_child(_text("%s\n%s" % [HIDE_HELP, DEBUG_HELP], 22, Color(0.65, 0.7, 0.8)))


## Esc / B: a step up, and out from the top.
func _back() -> void:
	match page:
		Page.STOP:
			var from := stop
			_open(Page.LIST)
			for i in _rows.size():
				if _rows[i].get("stop", "") == from:
					_sel = i
			_draw(_title())
		Page.REASON:
			_open(Page.VERDICT)
		Page.COPIED:
			_open(Page.LIST)
		Page.JOT:
			_open(_jot_from)
		Page.PRAISE, Page.ADD:
			_open(Page.VERDICT)
		Page.VERDICT when _at_jump.is_empty() or item.get("jump", {}) != _at_jump:
			_open_stop(stop_of(item))
		_:
			_close()


func _close() -> void:
	if page == Page.CLOSED:
		return
	if (page in TYPING or page in [Page.VERDICT, Page.REASON]) and not item.is_empty() and not _is_there(item):
		item = {}  # only read about, never gone to
	page = Page.CLOSED
	_window.visible = false
	get_tree().paused = _was_paused
	RoadFight.hold(false)


## "Teleport to this spot", by way of the first item here that is played in the spot's scene.
func _spot_row(id: String) -> Dictionary:
	if not SPOT_AT.has(id):
		return {}
	var spot: Array = SPOT_AT[id]
	for it in _on_stop(id):
		if String((it.get("jump", {}) as Dictionary).get("scene", "")) == spot[0]:
			var place := {"at": Vector2(spot[1], spot[2]), "from": INF}
			return {"text": "Teleport to this spot", "note": String(WHERE.get(id, "")), "do": teleport.bind(it, place)}
	return {}


func _jot_row() -> Dictionary:
	return {"text": "Write a note", "note": "About anything, no number needed. It comes out with Copy my reviews.", "do": func() -> void:
		_jot_from = page
		_open(Page.JOT)}


## Saves a note with where he was, and goes back to the page it was picked on.
func _jot(text: String) -> void:
	var where := PackedStringArray()
	if _jot_from == Page.VERDICT and not item.is_empty():
		where.append("while on %s %s" % [code(item), named(item)])
	where.append(_where_now())
	record_note(text, " ".join(where).strip_edges(), _shot)
	_open(_jot_from)


## Keeps a note with the item in hand, which stays open, and lets him play on.
func _add_note(text: String) -> void:
	add_draft(item, text, _where_now() if _is_there(item) else "")
	_close()


static func _so_far(notes: Array) -> String:
	return "\nSo far:\n" + "\n".join(notes.map(func(n: Dictionary) -> String: return "• " + String(n["text"]))) if not notes.is_empty() else ""


## Where he is and which way the camera looks, in words: "in tidesend, strand_road (56.0, 1.2, 38.0), looking (0.9, -0.2, 0.3)". The place a save
## would use isn't enough, as there is none in a talk, a fight or the air.
func _where_now() -> String:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path in ["", TITLE_SCENE]:
		return ""
	var out := "in %s" % scene.scene_file_path.get_file().get_basename()
	var place: Variant = SaveGame.spot_of(scene).get("position")
	var town: Variant = scene.get("here")
	if town is Node3D:   # Tidesend: the district, and his place in its own metres
		out += ", %s" % scene.get("here_id")
		if (town as Node3D).get("pip") is Node3D:
			place = ((town as Node3D).get("pip") as Node3D).position
	elif place == null and scene.get("_pip") is Node3D:
		place = (scene.get("_pip") as Node3D).position
	if place != null:
		out += " %s" % place.snappedf(0.1)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		out += ", looking %s" % (-cam.global_basis.z).snappedf(0.1)
	return out


## A stop's items in the part being shown: the pending ones, and those judged this time, so a verdict can be changed.
func _on_stop(id: String) -> Array[Dictionary]:
	var all := results()
	var out: Array[Dictionary] = []
	for it in items():
		var verdict := verdict_of(it, all)
		if stop_of(it) == id and (part == "" or part_of(it) == part) and (verdict == "" or verdict == "skip" or _judged.has(it["id"])):
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("no", 0)) < int(b.get("no", 0)))
	return out


## The place an item would have in the list whatever its verdict, so rows don't move as they are judged.
static func _rank(it: Dictionary) -> Array:
	var first := int(it.get("first", 0)) if it.has("first") else 0
	var who := -1 if it.has("first") else GROUPS.find(who_of(it))
	return [who, first, int(it.get("order", 1000)), String(it["id"])]


## Whether the game is set up for `it` now: gone to, or covered by where the last jump landed.
func _is_there(it: Dictionary) -> bool:
	var j: Dictionary = it.get("jump", {})
	return not _at_jump.is_empty() and (j == _at_jump or covered(j, _at_jump))


func _show_part(id: String) -> void:
	part = id
	stop = ""
	_open(Page.LIST)


## The sheet for a stop, with the cursor on the first item still to judge.
func _open_stop(id: String) -> void:
	stop = id
	if _on_stop(id).is_empty():   # a spot of another part, such as one he was at before moving on
		for it in pending():
			if stop_of(it) == id:
				part = part_of(it)
				break
	if not item.is_empty() and not _is_there(item):
		item = {}
	_open(Page.STOP)
	for i in _rows.size():
		if _rows[i].get("open", false):
			_sel = i
			break
	_draw(_title())


func _pick(it: Dictionary) -> void:
	item = it
	if not _is_there(it):
		_shot = null  # nothing on screen is of this one
	_open(Page.VERDICT)


## Backs out of the item in hand without a verdict.
func _drop() -> void:
	item = {}
	_close()


func _title() -> String:
	return (_list.get_child(0) as Label).text


func _decide(verdict: String, reason := "", note := "") -> void:
	var scene := get_tree().current_scene
	if verdict != "skip":   # what he noted on the way goes in with it
		var all_notes := drafts()
		if all_notes.has(item["id"]):
			var said := PackedStringArray((all_notes[item["id"]] as Array).map(_draft_text))
			if note != "":
				said.append(note)
			note = " / ".join(said)
			all_notes.erase(item["id"])
			_store_drafts(all_notes)
	record(item, verdict, reason, note, _shot, scene.scene_file_path if scene != null else "",
			str(SaveGame.spot_of(scene).get("position", "")), _perf())
	_judged[item["id"]] = verdict
	var at := stop_of(item)
	item = {}
	var all := results()
	if _on_stop(at).any(func(it: Dictionary) -> bool: return verdict_of(it, all) == ""):
		_open_stop(at)
	else:
		_open(Page.LIST)


## The frame rate to keep with a verdict on the item in hand: none for one only read about.
func _perf() -> Dictionary:
	if not _is_there(item):
		return {}
	var perf := _frames.summary()
	if not perf.is_empty():
		perf["place"] = stop_name(stop_of(item))
		perf["on"] = FrameStats.setup(get_viewport())
		_frames.taken = true
	return perf


## Counts a frame if he is playing the item: not in this list or the debug menu, nor over a loading screen.
func _count_frame() -> void:
	var scene := get_tree().current_scene
	if _kept.is_empty() or page != Page.CLOSED or _shooting or ScreenChanger.busy or DebugMenu.is_showing() \
			or scene == null or scene.scene_file_path == TITLE_SCENE:
		_frames.hold()
	else:
		_frames.tick(Time.get_ticks_usec())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_frames.hold()   # time spent in another app isn't a stutter


## V / R3: the verdict on what's being looked at, or else the list.
func _toggle() -> void:
	if page != Page.CLOSED:
		_close()
		return
	if ScreenChanger.busy or OptionsMenu.is_open() or DebugMenu.is_showing():
		return
	RoadFight.hold(true)   # from here, so that it can't end while the picture is taken
	if item.is_empty():
		var scene := get_tree().current_scene
		# Back at a stop with things still to judge: its sheet, with a picture of what is on screen for "needs work".
		var at_stop := not _kept.is_empty() and stop != "" and scene != null and scene.scene_file_path != TITLE_SCENE \
				and stops().any(func(g: Dictionary) -> bool: return g["id"] == stop)
		if scene != null and scene.scene_file_path != TITLE_SCENE:   # a note about anything keeps it too
			await _take_shot()
		else:
			_shot = null
		if PauseMenu.is_open:
			PauseMenu.close()
		if page != Page.CLOSED:
			return
		if at_stop:
			_open_stop(stop)
		else:
			_open(Page.LIST)
		return
	await _take_shot()
	if PauseMenu.is_open:  # after the picture, or it shows the menu half faded out
		PauseMenu.close()
	if page == Page.CLOSED:
		_open(Page.VERDICT)


## The picture is of the game, without this list's own words.
func _take_shot() -> void:
	_prompt.visible = false
	if DisplayServer.get_name() != "headless":
		_shooting = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_shot = get_viewport().get_texture().get_image()
		_shooting = false


## The other unjudged items of this stop that need nothing more than what is already set up.
func _also_here() -> Array[Dictionary]:
	var all := results()
	return _on_stop(stop_of(item)).filter(func(it: Dictionary) -> bool:
		return it["id"] != item["id"] and verdict_of(it, all) == "" and covered(it.get("jump", {}), _at_jump))


func _show_prompt() -> void:
	_card_off = false
	var lines := PackedStringArray(["%s · %s" % [code(item), named(item)]])
	for l: String in item.get("look", []):
		lines.append("• " + l)
	var near := _also_here()
	if not near.is_empty():
		var names := PackedStringArray()
		for it: Dictionary in near.slice(0, 3):
			names.append("%s %s" % [code(it), named(it)])
		if near.size() > 3:
			names.append("%d more" % (near.size() - 3))
		lines.append("While you're here: %s." % ", ".join(names))
	_followed = QuestNudge.following()
	_prompt_says(lines)


func _prompt_says(lines: PackedStringArray) -> void:
	if _on_touch():  # no keys to name, and every line is screen
		lines.append("Review judges · Hide, up top, puts this away")
	else:
		lines.append("V / R3 judge · U / hold R3 hide")
		lines.append("Debug point: K (Playtest helper on, from F1)")
	_prompt_text.text = "\n".join(lines)
	_hold = float(item.get("hold", 0.0))


# --- The node ---

## Whether the phone's buttons are on screen.
func _on_touch() -> bool:
	return get_tree().root.find_children("*", "TouchControls", true, false).any(func(t: Node) -> bool: return (t as TouchControls).visible)


## Whether R3 is the list's: a review to hand, and the debug menu not in front (which slides away on R3).
func takes_r3() -> bool:
	return (_armed or DebugMenu.unlocked) and not DebugMenu.is_showing()


func _ready() -> void:
	_armed = OS.get_cmdline_user_args().has(ARG)
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	_prompt = _panel()
	(_prompt.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(12)
	_prompt_text = _text("", 22, Color.WHITE)
	_prompt_text.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	_prompt.add_child(_prompt_text)
	_window = _panel()
	_window.position = Vector2(410, 60)
	_window.custom_minimum_size = Vector2(1100, 0)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(1050, 0)
	_window.add_child(_list)
	_badge = _outlined(36)
	_badge.position = Vector2(30, 1010)
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.13, 0.93)
	style.border_color = Color(1.0, 0.85, 0.35)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	add_child(panel)
	return panel


func _text(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UIStyle.menu_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


func _outlined(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UIStyle.menu_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.visible = false
	add_child(l)
	return l


func _process(delta: float) -> void:
	_count_frame()
	var scene := get_tree().current_scene
	var on_title := scene != null and scene.scene_file_path == TITLE_SCENE
	var talking := DialogueBox.is_open(get_tree())  # it can sit where the prompt would
	if _held >= 0.0:
		_held += delta
		if _held >= HOLD_HIDE:
			_held = -1.0
			_card_off = not _card_off
	var shows := not item.is_empty() and page == Page.CLOSED and not talking and not ScreenChanger.busy and not _card_off
	if shows and _hold > 0.0:
		_hold -= delta
	if shows and _followed and not QuestNudge.following():
		_followed = false
		_prompt_says(PackedStringArray([named(item), "That's the end of this one."]))
		_hold = 0.0
	_prompt.visible = shows and _hold <= 0.0
	if _prompt.visible:  # the text wraps a frame after it changes, so the corner is found again each time
		_prompt.reset_size()
		var screen := _prompt.get_viewport_rect().size
		var small := _fit(_prompt, screen.y - 40.0)
		_prompt.position = screen - _prompt.size * small - Vector2(20, 20)
		if _on_touch():
			_prompt.position.x = (screen.x - _prompt.size.x * small) * 0.5  # Talk and Fart have that corner
	if _window.visible:
		_window.reset_size()
		var screen := _window.get_viewport_rect().size
		var small := _fit(_window, screen.y - 30.0)
		_window.position = Vector2((screen.x - _window.size.x * small) * 0.5, clampf(60.0, 15.0, maxf(15.0, screen.y - 15.0 - _window.size.y * small)))
	var was := _badge.visible
	_badge.visible = on_title and page == Page.CLOSED and item.is_empty() and takes_r3()
	if _badge.visible and not was:
		var n := pending().size()
		_badge.text = "V / R3: %d thing%s to review" % [n, "" if n == 1 else "s"]
		_badge.visible = n > 0


## Shrinks a sheet that is taller than `room`, so that none of it runs off the screen. Gives back the scale.
static func _fit(panel: Control, room: float) -> float:
	var small := minf(1.0, room / maxf(panel.size.y, 1.0))
	panel.scale = Vector2.ONE * small
	return small


## The next stop's sheet (step 1) or the last one's (step -1), round and round.
func _turn_stop(step: int) -> void:
	var ids := stops().filter(func(g: Dictionary) -> bool:
		return (g["items"] as Array).any(func(it: Dictionary) -> bool: return part_of(it) == part)) \
		.map(func(g: Dictionary) -> String: return g["id"])
	if not ids.is_empty():
		var at := ids.find(stop)
		_open_stop(ids[wrapi(at + step, 0, ids.size()) if at >= 0 else 0])


func _on_moved(dir: Vector2i, _repeated: bool) -> void:
	if page == Page.CLOSED or page in TYPING or _rows.is_empty():
		return
	if dir.y != 0:
		_sel = wrapi(_sel + dir.y, 0, _rows.size())
	elif page == Page.STOP:
		_turn_stop(dir.x)
		MenuSound.play(MenuSound.Kind.MOVE)
		return
	else:
		return
	MenuSound.play(MenuSound.Kind.MOVE)
	_draw(_title())


func _input(event: InputEvent) -> void:
	if DialogueNotes.is_open():
		return  # typing or picking a note on a line: V, U and the pad are its, not this list's
	var pad := event as InputEventJoypadButton
	if page == Page.CLOSED and event.is_action_pressed(HIDE_ACTION) and not event.is_echo() and not item.is_empty():
		_card_off = not _card_off
		get_viewport().set_input_as_handled()
		return
	var asked := event.is_action_pressed(ACTION) and not event.is_echo()
	if asked:
		_armed = true
	if pad != null and pad.button_index == PAD_BUTTON and takes_r3():
		# With a card up, a press is told from a hold by when it is let go.
		var card := page == Page.CLOSED and not item.is_empty()
		if pad.pressed:
			if card:
				_held = 0.0
				get_viewport().set_input_as_handled()
				return
			asked = true
		elif _held >= 0.0:
			_held = -1.0
			asked = true
	if asked and not page in TYPING:
		get_viewport().set_input_as_handled()
		_toggle()
		return
	if page == Page.CLOSED:
		return
	if page in TYPING:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if page == Page.NOTE:
				_open(Page.REASON)
			else:
				_back()
		return
	get_viewport().set_input_as_handled()
	if _nav.feed(event) or event.is_echo():
		return
	if MenuNav.is_pick(event) and _sel < _rows.size():
		MenuSound.play(MenuSound.Kind.PICK)
		(_rows[_sel]["do"] as Callable).call()
	elif MenuNav.is_back(event):
		MenuSound.play(MenuSound.Kind.BACK)
		_back()
