class_name Release
extends RefCounted
## The release switch (Christmas goal, DECISIONS 2026-12-18): which regions of the game a build lets the player
## into. Read from `res://release.json`. A screen belongs to a region by the prefix of its id (REGION_OF); when
## Pip steps into an exit that leads into a region that isn't open, ScreenChanger sends him to the end card
## ("to be continued") instead. To unlock a region, flip it in release.json and rebuild: saves carry over, since
## nothing here is ever written to a save. How-to: docs/recipes/release.md.
##
## The editor ignores the gate, so every screen can still be run and probed. A build carries only the regions
## that are open (tools/build/set_regions.py writes the export presets' exclude filters from the same file).

const FILE := "res://release.json"
## Export features (export_presets.cfg): both Windows builds carry CHRISTMAS, which turns the gate on and reads the
## `christmas` regions in release.json; Christine's copy also carries GIFT, which turns the debug tools off.
const CHRISTMAS := "christmas"
const GIFT := "gift"
const END_CARD := "res://scenes/end_card.tscn"
## Christine's first look at Tidesend (THE-487): Start opens The Divide with saves of its own, only The Divide and the Strand road
## are open, and Day 1 ends on "to be continued". The export feature, or `-- --first-play` from the editor.
const FIRST_PLAY := "firstplay"
const FIRST_PLAY_ARG := "--first-play"
const FIRST_PLAY_START := "res://scenes/grey/tidesend.tscn"
const FIRST_PLAY_OPEN: Array[String] = ["divide", "strand_road"]   ## districts of data/town_maps/joins.json
## What the end card becomes once Wickwater's finale is over (docs/recipes/ending.md).
const ENDING := "res://scenes/ending.tscn"
## Screen id prefix -> region. The route screens (r12_, r23_) belong to the region they lead into.
const REGION_OF := {
	"m1_": "prologue",
	"h1_": "wickwater",
	"wickwater_": "wickwater",  # the 3D region (scenes/wickwater_3d.tscn)
	"r12_": "tidesend",
	"h2_": "tidesend",
	"r23_": "tendwell",
	"h3_": "tendwell",
	"r34_": "lowmere",
	"h4_": "lowmere",
}
## The region the end card says is next, for each region that can be closed.
const NEXT_UP := {"wickwater": "Wickwater", "tidesend": "Tidesend", "tendwell": "Tendwell", "lowmere": "Lowmere"}

static var _data := {}
static var _loaded := false
## Tests and the debug menu can turn the gate off or on whatever the file says (null: follow the file).
static var gate_override: Variant = null


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_data = parsed
		if OS.has_feature(CHRISTMAS):
			_data = for_christmas(_data)


static func first_play() -> bool:
	return OS.has_feature(FIRST_PLAY) or OS.get_cmdline_user_args().has(FIRST_PLAY_ARG)


## Whether this build has the extras (photo mode, Pip's album, the stats page). The Christmas builds have them
## while release.json's `christmas` block says `"extras": true` (DECISIONS, 2026-12-24).
static func extras() -> bool:
	if not OS.has_feature(CHRISTMAS):
		return true
	_load()
	return bool((_data.get("christmas", {}) as Dictionary).get("extras", false))


## The switch as the Christmas builds read it: the gate on, and the `christmas` block's regions.
static func for_christmas(data: Dictionary) -> Dictionary:
	var out := data.duplicate()
	out["gate"] = true
	out["regions"] = (data.get("christmas", {}) as Dictionary).get("regions", {})
	return out


## Forget what was read (tests that point the switch somewhere else).
static func use(data: Dictionary = {}) -> void:
	_loaded = data.is_empty() == false
	_data = data


static func gating() -> bool:
	_load()
	if gate_override != null:
		return bool(gate_override)
	return bool(_data.get("gate", false)) and (OS.has_feature(CHRISTMAS) or not OS.has_feature("editor"))


## Where "Start" on the title goes in this build, or "" for the title's own default (the slice's marsh).
static func start_scene() -> String:
	_load()
	var path: String = _data.get("start", "")
	return path if path != "" and ResourceLoader.exists(path) else ""


## Whether the Prologue's painted marsh screens show in 3D when nobody has chosen on this machine (ViewPrefs.marsh_3d).
static func marsh_3d() -> bool:
	_load()
	return bool(_data.get("marsh_3d", false))


## The scene "Start" opens first in this build (the fakeout), or "" for none.
static func intro_scene() -> String:
	_load()
	var path: String = _data.get("intro", "")
	return path if path != "" and ResourceLoader.exists(path) else ""


static func region_of(screen_path: String) -> String:
	var id := screen_path.get_file().get_basename()
	for prefix: String in REGION_OF:
		if id.begins_with(prefix):
			return REGION_OF[prefix]
	return ""  # the slice's own screens and anything unprefixed are always open


static func is_open(region: String) -> bool:
	_load()
	if region == "" or not gating():
		return true
	var setting: Variant = (_data.get("regions", {}) as Dictionary).get(region, false)
	return setting is Array or bool(setting)


## True when the screen at `path` is in a region this build keeps shut. A region set to a list of screen ids in
## release.json is open only for those screens (the Prologue is four of the marsh's screens).
static func blocked(path: String) -> bool:
	var region := region_of(path)
	if not is_open(region):
		return true
	if region == "" or not gating():
		return false
	var setting: Variant = (_data.get("regions", {}) as Dictionary).get(region, false)
	return setting is Array and not path.get_file().get_basename() in (setting as Array)


## `path`, or the ending instead of the end card once Wickwater's finale is over.
static func or_ending(path: String) -> String:
	return ENDING if path == END_CARD and GameState.get_flag("wickwater_done") == true else path


## The name shown on the end card for the region that was shut ("Wickwater").
static func next_up_name(path: String) -> String:
	return NEXT_UP.get(region_of(path), "the next part")
