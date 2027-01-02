extends Node3D
## Tidesend as one place to walk about in, with no loading screen (THE-378, THE-439, docs/recipes/one-map.md).
## Every district is a map and a scene of its own (grey_town.gd) with a place on one map (data/town_maps/world.json). Between them lies the wild
## country (wilds.gd), which stands the whole time. This holds the one of them Pip is in, and builds all the others behind his back, a little a
## frame, as he comes out onto the open road towards them (`_wanted`). They then stay built, and are drawn from `_seen_from_afar` on; before that
## they are plain boxes of the wild's. While he is about in a town nothing else is built, since that cost it half its frames (2 Jan 2027). A phone
## has no room for that: there one is built as he comes near and taken down again far off. He may walk out of a district anywhere: where one's ground ends the next begins, and there he changes hands.
## The one he is in always stands with its corner at the middle of the world, so none ever has to know where it is: when he changes hands they
## are all moved, not Pip's surroundings as he sees them.
## It is also what a save is made on: `GameState.towns` says which district, and the place is in that district's own metres.
##   godot --headless --path . res://scenes/grey/tidesend.tscn -- --check                       about in The Divide and next door, PASS or FAIL; =road for the Strand road
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/tidesend.tscn -- --around=<id>  out of a district on every side and in again
##   ... -- --shot=<dir>      pictures of the edges and the wild (needs a display, and --fixed-fps 60)

const JOINS := "res://data/town_maps/joins.json"
const KEY := "tidesend"          ## in GameState.towns: {"at": district id}
const FIRST := "divide"
const WILD := "wild"             ## the country between them
const SEEN := 200.0              ## metres off at which a district that stands is drawn (_far_off), times Quality.reach, and
const SEEN_MOST := 400.0         ## never further than this: the haze has it
const SEEN_STILL := 25.0         ## and it goes this much further off than it came
const NEAR := 95.0               ## on a phone: metres off at which a district is begun,
const FAR := 125.0               ## and at which it is put away again
const UNSEEN := 45.0             ## how far off a fight can do without it
const SWAP := 25.0               ## another must be this much nearer before it takes its place
const SETTING_OUT := 80.0        ## on a PC: this near another he is taken to be on his way out of the town he is in
const OPEN: Array[String] = [WILD, "strand_road"]   ## where there is time to build: open country, with little of its own to draw
const CLOSE := 30.0              ## this near one it is built even while another stands, and more of each frame goes into it
const SLICE := 3                 ## milliseconds a frame for building one that is out of sight,
const SOON_SLICE := 6            ## one he could soon see, and for putting away,
const HURRY_SLICE := 10          ## and one he is all but in, or that is in sight when a game has just been loaded
const OVER := 0.6                ## metres past the edge before he changes hands, so he can't flicker between the two
const SAVE_GAP := 10.0           ## seconds between autosaves at the least
## Until the story gets to Tidesend it keeps saves of its own here, so that looking round it never touches the player's game.
const TRYOUT := "user://saves_tidesend/"

static var _kept := {}           ## the player's own run and save folder, put back on the way out
static var _again := false       ## this scene is only starting over
static var start_district := ""  ## set by the review list: open in this district, on its sandbox saves rather than the try-out ones
static var _reviewing := false

var here: Node3D                 ## the district Pip is in, or the wild
var here_id := ""
var wild: Node3D                 ## the wild country, once it stands
var others := {}                 ## id -> the districts that stand besides `here`
var next: Node3D:                ## the nearest of them, or null
	get: return others.get(_nearest(others.keys()))
var next_id: String:             ## which that is, or the one being built
	get: return _coming if others.is_empty() else _nearest(others.keys())
var ready_next: bool:
	get: return not others.is_empty()
var keeps_all := not (OS.has_feature("mobile") or OS.has_feature("web"))   ## all of them stand at once, or only those near him
var building_ms := 0             ## how long the last one took, for the check
var chat: TideChat               ## Pip and Firefly, talking as they go; none in a check
var _maps: Dictionary
var _coming := ""                ## what is being built now
var _making: Node3D
var _no := ""                    ## why he may not leave, when he has just tried
var _tick := 0
var _seen := -1
var _due := false
var _wait := 0.0
const SETTLE := 6                  ## looks in a row, a quarter second apart, before the day moves on in front of him
var _daytime := ""                 ## the daytime look that is on, "" in the evening and at night
var _ripe := 0
var _fading := false
var _probe := not RendererRelaunch.players_run()   ## a check or pictures: nothing is saved, and the player's run is left alone


func _ready() -> void:
	process_physics_priority = 100   # after the districts: what is moved here has settled by the next step
	_maps = JSON.parse_string(FileAccess.get_file_as_string(JOINS))
	var asked := start_district
	start_district = ""
	_reviewing = asked != "" or (_reviewing and SaveGame.folder == ReviewList.SANDBOX)
	if not _probe and not _reviewing and not Release.first_play():
		_try_out()
	var spot := SaveGame.take_arrival(scene_file_path)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--around="):
			asked = a.trim_prefix("--around=")
	here_id = String((GameState.towns.get(KEY, {}) as Dictionary).get("at", FIRST))
	if asked != "":
		here_id = asked
	if not (_maps["districts"] as Dictionary).has(here_id):   # a save from a district that has gone since
		here_id = FIRST
		spot = {}
	here = _make(here_id)
	add_child(here)
	if here_id == WILD:
		wild = here
	_watch(here)
	if spot.get("position") is Vector3:
		here.call("place_pip", spot["position"], float(spot.get("heading", 0.0)))
	_remember()
	if not _probe:
		chat = TideChat.new(self)
		add_child(chat)
	for a in OS.get_cmdline_user_args():
		if a == "--check":
			_check.call_deferred()
		if a == "--check=road":
			_check_road.call_deferred()
		if a.begins_with("--around="):
			_check_around.call_deferred()
		if a.begins_with("--shot="):
			_shots.call_deferred(a.trim_prefix("--shot="))


func _exit_tree() -> void:
	TownDusk.held = ""
	if is_instance_valid(_making):
		_drop(_making, get_tree())
	if _again or String(SaveGame._arrival.get("screen", "")) == scene_file_path:
		return   # coming straight back
	if not _kept.is_empty():
		GameState.from_dict(_kept["run"])
		SaveGame.folder = _kept["folder"]
		SaveGame.last_slot = _kept["slot"]
		_kept = {}


# --- The run ------------------------------------------------------------------------------------------------------------------------

func _try_out() -> void:
	if _again:
		_again = false
		return
	if SaveGame.folder == TRYOUT:
		return
	_kept = {"run": GameState.to_dict(), "folder": SaveGame.folder, "slot": SaveGame.last_slot}
	SaveGame.folder = TRYOUT
	SaveGame.new_game()
	var slot := SaveGame.latest()
	if slot < 0 or SaveGame.restore(slot) != scene_file_path:
		SaveGame.new_game()
		_bring_over()


## What The Divide remembered before it had a save (up to Pip Divide 13), once.
func _bring_over() -> void:
	for old: Array in [["user://divide_quest.json", DivideQuest.KEY], ["user://kart_race.json", KartMemory.KEY]]:
		if FileAccess.file_exists(old[0]):
			var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(old[0]))
			if was is Dictionary:
				GameState.towns[old[1]] = was
			DirAccess.rename_absolute(old[0], String(old[0]) + ".old")


## Everything as if Pip had never come.
func again() -> void:
	SaveGame.new_game()
	_again = true
	get_tree().reload_current_scene()


func _remember() -> void:
	GameState.towns[KEY] = {"at": here_id}


func save_spot() -> Dictionary:
	return {} if _probe or here == null else here.call("save_spot")


func against_the_clock() -> bool:
	return here != null and bool(here.get("held"))


## As in Wickwater: whenever the story has moved, once he is free.
func _process(delta: float) -> void:
	if _probe:
		return
	_wait -= delta
	_tick += 1
	if _tick % 30 != 0:
		return
	var now := hash([GameState.flags, GameState.npcs, GameState.inventory, GameState.pebbles, GameState.towns])
	_due = _due or (_seen != -1 and now != _seen)
	_seen = now
	if _due and _wait <= 0.0 and not ScreenChanger.busy and not save_spot().is_empty() and get_tree().current_scene == self:
		_due = false
		_wait = SAVE_GAP
		SaveGame.autosave(self)


## A phone may close the game without another word once it is put away.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and not _probe and SaveGame.autosave_enabled and not save_spot().is_empty():
		SaveGame.save(SaveGame.AUTOSAVE, self, Image.create_empty(SaveGame.THUMB_SIZE.x, SaveGame.THUMB_SIZE.y, false, Image.FORMAT_RGB8))
		SaveGame.finish_writing()


# --- The districts -------------------------------------------------------------------------------------------------------------------

## The ways out of a district: [{exit, to, to_exit}].
func _ways_out(id: String) -> Array:
	var out := []
	for j: Dictionary in _maps["joins"]:
		for ends: Array in [[j["a"], j["b"]], [j["b"], j["a"]]]:
			if ends[0][0] == id:
				out.append(j.merged({"exit": ends[0][1], "to": ends[1][0], "to_exit": ends[1][1]}))
	return out


func _make(id: String) -> Node3D:
	var town: Node3D = (load(_maps["districts"][id]["scene"]) as PackedScene).instantiate()
	town.set("joins", _ways_out(id))
	town.set("alone", false)
	return town


## Where a district lies, in the metres of the one he is in.
func _spot(id: String) -> Rect2:
	return Rect2(WildGround.corner(id) - WildGround.corner(here_id), _size(id))


var _sizes := {}

func _size(id: String) -> Vector2:
	if not _sizes.has(id):
		var d: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % id)) as Dictionary)["size"]
		_sizes[id] = Vector2(d[0], d[1])
	return _sizes[id]


func _pip_at() -> Vector2:
	var p: Vector3 = (here.get("pip") as Node3D).position
	return Vector2(p.x, p.z)


## How far he is from a district: 0 on the edge of one it is joined to directly.
func _far_off(id: String) -> float:
	var r := _spot(id).grow(TownGround.MARGIN * 2.0)
	var at := _pip_at()
	return at.distance_to(at.clamp(r.position, r.end))


func _nearest(ids: Array) -> String:
	var best := ""
	var least := INF
	for id: String in ids:
		var d := _far_off(id)
		if d < least:
			least = d
			best = id
	return best


## Whose ground is there, of those that stand: a district's goes on MARGIN past its map, and all the rest is the wild's.
func _whose(p: Vector2, past := 0.0) -> String:
	if here_id != WILD and _spot(here_id).grow(TownGround.MARGIN + past).has_point(p):
		return here_id
	for id: String in others:
		if _spot(id).grow(TownGround.MARGIN - past).has_point(p):
			return id
	return WILD


func _town(id: String) -> Node3D:
	return here if id == here_id else wild if id == WILD else others.get(id)


## Not in the first play of Tidesend: every district but two, and the wild. The Divide's ground meets the Strand road's, so he
## never needs the wild to get from one to the other. They are still built and seen, as always.
static func _shut(id: String) -> bool:
	return Release.first_play() and not id in Release.FIRST_PLAY_OPEN


## He may step onto a neighbour's ground where its own rules let him, unless he is kept in.
func _watch(town: Node3D) -> void:
	var walker: TownWalker = town.get("pip")
	var own := walker.may_stand
	walker.may_stand = func(spot: Vector3, on: CollisionObject3D) -> bool:
		var p := Vector2(spot.x, spot.z)
		var whose := _whose(p)
		if whose == here_id:
			return bool(own.call(spot, on))
		_no = "Not that way. Not yet." if _shut(whose) else String(here.call("kept_in"))
		var there := _town(whose)
		return _no == "" and there != null and (on != there.get("_land") or (there.get("ground") as TownGround).firm(p - (there.get("home") as Vector2)))


func _physics_process(_delta: float) -> void:
	if here == null or not bool(here.get("built")):
		return
	if Engine.get_physics_frames() % 15 == 0 and bool(here.call("at_ease")):
		_day_moves_on()
	var at := _pip_at()
	if wild == null:
		if _coming == "":
			_begin(WILD)
		return
	wild.call("lay_round", at - (wild.get("home") as Vector2))
	var held := bool(here.get("held"))
	if _coming != "":
		if is_instance_valid(_making):
			var off := _far_off(_coming)
			if _coming == WILD:
				_making.set("slice", HURRY_SLICE if _from_edge() < CLOSE * 2.0 else SOON_SLICE)
			else:
				_making.set("slice", HURRY_SLICE if off < CLOSE * 2.0 else SOON_SLICE if off < NEAR else SLICE)
			_making.set("waits", held or (_coming != WILD and not _time_to_build()))   # a race wants the whole of every frame, and so does a town
	elif not held:
		var wanted := _wanted()
		if wanted != "":
			_begin(wanted)
	if not held and not keeps_all:
		var nearest := _nearest(_all())
		for id: String in others.keys():
			var far := _far_off(id)
			if far > FAR or (id != nearest and far > maxf(_far_off(nearest) + SWAP, UNSEEN)):
				_put_away(id)
	if not Combat.on_top:   # a fight hides what it can do without
		_show_near()
	var ground: TownGround = here.get("ground")
	if Engine.get_physics_frames() % 4 == 0:
		for town: Node3D in _standing():
			if town.visible and _wet_wrong(town, ground):
				town.call("water_is", ground.tide, ground.level)
	if _no != "":
		here.call("say", _no)
		_no = ""
	var whose := _whose(at, OVER)
	if whose != here_id and not _shut(whose) and bool(here.call("at_ease")) and here.call("kept_in") == "":
		_cross(whose)


## The next one to build, or "".
func _wanted() -> String:
	if keeps_all:
		var left := _nearest(_all().filter(func(id: String) -> bool: return not others.has(id)))
		return left if left != "" and _time_to_build() and _far_off(left) < maxf(_seen_from_afar(), SETTING_OUT) else ""
	var nearest := _nearest(_all())
	return nearest if not others.has(nearest) and _far_off(nearest) < (NEAR if others.is_empty() else CLOSE if others.size() < 2 else 0.0) else ""


## Whether what he is doing leaves room for building: he is out on the open road, or all but there. On a phone it is begun only as he comes near.
func _time_to_build() -> bool:
	return not keeps_all or here_id in OPEN or _all().any(func(id: String) -> bool: return not others.has(id) and _far_off(id) < SETTING_OUT)


## How far in from the edge of the district he is in.
func _from_edge() -> float:
	if here_id == WILD:
		return 0.0
	var at := _pip_at()
	var far := _size(here_id)
	return minf(minf(at.x, at.y), minf(far.x - at.x, far.y - at.y))


func _wet_wrong(town: Node3D, ground: TownGround) -> bool:
	var g: TownGround = town.get("ground")
	return g.level != ground.level or g.tide != ground.tide


func _seen_from_afar() -> float:
	return minf(SEEN * Quality.reach(), SEEN_MOST)


## Draws the districts near enough to be seen, and plain boxes for the others: one that comes or goes a step. One out of sight is set right (where it
## lies from him, how high its water is) only before it is seen, and so none of them costs anything while he changes hands.
func _show_near() -> void:
	for id: String in others:
		var town: Node3D = others[id]
		var see := _far_off(id) < _seen_from_afar() + (SEEN_STILL if town.visible else 0.0)
		if see != town.visible:
			if see:
				_set_right(id)
			town.visible = see
			_cut_holes()
			return
	for id: String in others:
		if (others[id].get("home") as Vector2) != _spot_of(id):
			others[id].call("move_to", _spot_of(id))
			return
	for id: String in others:   # the ways about in it, worked out before he is there to need them
		var way := others[id].get("way") as TownTrail
		if way != null and not way.paths.ready():
			way.paths.work(TownTrail.WORK_MS)
			break
	for id: String in others:   # where he is and how near, for what only shows or moves close to
		if others[id].visible and _far_off(id) < CLOSE * 2.0 and others[id].has_method("passed_by"):
			others[id].call("passed_by", (here.get("pip") as Node3D).position - Vector3(_spot_of(id).x, 0, _spot_of(id).y))


## The full map looks at all of it from above, for a picture at a time (TownMap3D). _show_near puts it back.
func show_all() -> void:
	for id: String in others:
		_set_right(id)
		others[id].visible = true
	_cut_holes()


func _set_right(id: String) -> void:
	var town: Node3D = others[id]
	if (town.get("home") as Vector2) != _spot_of(id):
		town.call("move_to", _spot_of(id))
	var ground: TownGround = here.get("ground")
	if _wet_wrong(town, ground):
		town.call("water_is", ground.tide, ground.level)


## Every district but the one he is in.
func _all() -> Array:
	return (_maps["districts"] as Dictionary).keys().filter(func(id: String) -> bool: return id != here_id and id != WILD)


## Everything that stands besides what he is in.
func _standing() -> Array:
	return others.values() + ([wild] if wild != null and here_id != WILD else [])


## The neighbours too far off to be missed: a fight goes without them, or a camera turned that way draws all of them.
func out_of_a_fight() -> Array:
	return others.keys().filter(func(id: String) -> bool: return _far_off(id) > UNSEEN).map(func(id: String) -> Node3D: return others[id])


func _begin(id: String) -> void:
	_coming = id
	var begun := Time.get_ticks_msec()
	var path: String = _maps["districts"][id]["scene"]
	ResourceLoader.load_threaded_request(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS or Combat.on_top:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	ResourceLoader.load_threaded_get(path)
	_making = _make(id)
	var town := _making
	town.set("gently", true)
	town.set("slice", SLICE)
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var g: TownGround = town.get("ground")
	g.tide = (here.get("ground") as TownGround).tide
	g.level = (here.get("ground") as TownGround).level
	town.call("_after_tide")
	_watch(town)
	await town.call("stand_next_door", _spot_of(id))   # he may change hands meanwhile: then it is moved with the rest
	if not is_inside_tree():
		return
	_making = null
	_coming = ""
	if id == WILD:
		wild = town
	else:
		town.visible = _far_off(id) < _seen_from_afar()
		others[id] = town
		_set_right(id)
	_cut_holes()
	building_ms = Time.get_ticks_msec() - begun


## Where its corner is, in the metres of the one he is in.
func _spot_of(id: String) -> Vector2:
	return WildGround.corner(id) - WildGround.corner(here_id)


## The wild leaves room for whatever stands in it.
func _cut_holes() -> void:
	if wild != null:
		var ids: Array[String] = []
		ids.assign(others.keys().filter(func(id: String) -> bool: return others[id].visible) + ([here_id] if here_id != WILD else []))
		wild.call("standing", ids)


## The one he has walked into becomes the middle of the world, and all the others are moved to where they now lie from it.
func _cross(to_id: String) -> void:
	var from: Dictionary = here.call("hand_over")
	var by := _spot_of(to_id)
	from["at"] -= Vector3(by.x, 0, by.y)
	from["focus"] -= Vector3(by.x, 0, by.y)
	var to := _town(to_id)
	here.call("fall_asleep")
	if here_id != WILD:
		others[here_id] = here
	others.erase(to_id)
	here = to
	here_id = to_id
	here.visible = true
	for id: String in others:
		if others[id].visible or _far_off(id) < CLOSE:   # the rest when he has time (_show_near)
			others[id].call("move_to", _spot_of(id))
	if is_instance_valid(_making) and bool(_making.get("asleep")):   # it is just being stood there
		_making.call("move_to", _spot_of(_coming))
	if here != wild:
		wild.call("move_to", _spot_of(WILD))
	here.call("move_to", Vector2.ZERO)
	here.call("wake", from)
	_keep_the_hour()
	_cut_holes()
	_remember()


## The F1 menu's time of day: one of TownDusk.LOOKS, or "" to follow the story again.
func set_hour(look: String) -> void:
	TownDusk.held = look
	_keep_the_hour()


## He has rested till night or till morning (KartTown.rest): whatever hour a district was holding, that has gone by.
func hour_changed() -> void:
	for town: Node3D in [here] + _standing():
		if town.has_method("hour_passed"):
			town.call("hour_passed")
	_keep_the_hour()


## The day's main quest has moved on a third (TidesendDays.stage): once he has been at ease for a moment the picture goes dark, and comes
## up on the later hour (the user, 2027-01-02). Anything else about the hour is simply kept.
func _day_moves_on() -> void:
	var divide := here.get("quest") as DivideQuest
	var hour := divide.tad.hour() if divide != null else TadDay.hour_now()
	var held_here := String(here.call("hour_here")) if here.has_method("hour_here") else ""
	var on := _daytime != "" and hour != _daytime and hour in TidesendDays.STAGES and held_here == "" and TownDusk.held == ""
	_ripe = _ripe + 1 if on else 0
	if not on:
		_keep_the_hour()
	elif _ripe >= SETTLE and not _fading and get_tree().get_first_node_in_group("dialogue_box") == null:
		_fade_to_later()


func _fade_to_later() -> void:
	_fading = true
	_ripe = 0
	var walker := here
	walker.set("held", true)
	var cover := CanvasLayer.new()
	cover.layer = 70
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	add_child(cover)
	var t := create_tween()
	t.tween_property(black, "color:a", 1.0, 0.7)
	t.tween_callback(func() -> void:
		_fading = false
		_daytime = ""   # put on at once, under the black
		_keep_the_hour()
		_fading = true)
	t.tween_interval(0.5)
	t.tween_property(black, "color:a", 0.0, 0.9)
	await t.finished
	cover.queue_free()
	if is_instance_valid(walker):
		walker.set("held", false)
	_fading = false


## Evening is the whole town's (TadDay.hour_now): whichever district he walks into has the light of the one he left. The scene that brings the
## evening turns its own district's light slowly, and the rest have it by the time he can see them.
func _keep_the_hour() -> void:
	if _fading:
		return
	var divide := here.get("quest") as DivideQuest
	var hour := divide.tad.hour() if divide != null else TadDay.hour_now()
	if here.has_method("hour_here") and String(here.call("hour_here")) != "":   # he has sat and watched the evening come in (quay.gd)
		hour = here.call("hour_here")
	if TownDusk.held != "":
		hour = TownDusk.held
	_daytime = hour if hour in TidesendDays.STAGES else ""
	for town: Node3D in [here] + _standing():
		var dusk := TownDusk.found(town)
		if (dusk.look if dusk != null else "day") != hour:
			TownDusk.of(town).turn(hour)


## Takes a district down, a little a frame, now that nobody can see it.
func _put_away(id: String) -> void:
	var gone: Node3D = others[id]
	others.erase(id)
	_cut_holes()
	gone.visible = false
	remove_child(gone)
	_drop(gone, get_tree(), SOON_SLICE)


## Frees a district from its twigs down. `slice` 0: at once, unless some of it is still being made on another thread.
static func _drop(town: Node3D, tree: SceneTree, slice := 0) -> void:
	town.set("let_go", true)
	if town.get_parent() != null:
		town.get_parent().remove_child(town)
	while town.has_method("busy_apart") and town.call("busy_apart"):
		await tree.process_frame
	if slice > 0:
		var all := town.find_children("*", "", true, false)
		all.reverse()
		var from := Time.get_ticks_msec()
		for i in all.size():
			if Time.get_ticks_msec() - from >= slice:
				await tree.process_frame
				from = Time.get_ticks_msec()
			if not is_instance_valid(all[i]):   # gone with something that held it: without this the rest of the district stayed in memory
				continue
			var n := all[i]
			if n is VisualInstance3D or n is CollisionObject3D or n is CollisionShape3D:
				n.free()
	town.free()


# --- Checking it --------------------------------------------------------------------------------------------------------------------

var _bad := 0


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		_bad += 1


## Runs him along `path` as a player does, one step a physics frame. Returns {ok, slowest (ms between frames), off (his biggest jump, as the camera sees it)}.
func _run(path: PackedVector2Array, secs: float, done := Callable()) -> Dictionary:
	var i := 0
	var worst := 0
	var jump := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var seen := _seen_from()
	while i < path.size() and t < secs and not (done.is_valid() and done.call()):
		var p: Vector3 = (here.get("pip") as Node3D).position
		var to := path[i] - Vector2(p.x, p.z)
		if to.length() < 0.7:
			i += 1
			continue
		var was := here
		here.call("step", to, 1.0 / 60.0)
		here.call("_follow", 1.0 / 60.0)
		await get_tree().physics_frame
		if not is_inside_tree():
			break
		t += 1.0 / 60.0
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		if now - last > 25000:
			print("  a frame of %d ms at %s in %s, %s" % [(now - last) / 1000, Vector2(p.x, p.z).round(), here_id, "crossing" if was != here else "building " + _coming if _coming != "" else "otherwise"])
		last = now
		if was != here:
			return {"ok": true, "crossed": true, "slowest": worst / 1000.0, "off": jump, "left": path.slice(i)}
		var sees := _seen_from()
		jump = maxf(jump, sees.distance_to(seen))
		seen = sees
	return {"ok": i >= path.size(), "crossed": false, "slowest": worst / 1000.0, "off": jump}


## Where the camera is from Pip: it may not jump when he changes hands.
func _seen_from() -> Vector3:
	return (here.get("cam") as Node3D).position - (here.get("pip") as Node3D).position


func _until(done: Callable, secs := 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call():
		await get_tree().physics_frame
		if not is_inside_tree() or Time.get_ticks_msec() - t0 > secs * 1000.0:
			return false
	return true


## From a way out over the edge into what lies beyond.
func _path_out(exit: String) -> PackedVector2Array:
	var j := (here.get("ground") as TownGround).join(exit)
	return PackedVector2Array([j["at"], (j["at"] as Vector2) + (j["out"] as Vector2) * (TownGround.MARGIN + 3.0)])


## He has come through: on his feet, at the same height, with the camera, the water and the middle of the world gone with him.
func _came_through(from_id: String, level: float) -> bool:
	var walker: TownWalker = here.get("pip")
	var sees := _seen_from()
	var way := walker.velocity
	for i in 3:
		await get_tree().physics_frame
	var high := walker.position.y
	for i in 30:
		here.call("step", Vector2(way.x, way.z), 1.0 / 60.0)
		here.call("_follow", 1.0 / 60.0)
		await get_tree().physics_frame
	var bad := PackedStringArray()
	if walker.under == null or absf(walker.position.y - high) > 2.5:
		bad.append("he isn't on his feet, %.1f m from where he was in height" % (walker.position.y - high))
	if _seen_from().distance_to(sees) > 1.5:
		bad.append("the camera jumped %.1f m" % _seen_from().distance_to(sees))
	if (here.get("home") as Vector2) != Vector2.ZERO or not (here.get("cam") as Camera3D).current or not is_equal_approx((here.get("ground") as TownGround).level, level):
		bad.append("it isn't the middle of the world, or has no camera, or other water")
	for town: Node3D in _standing():
		if (town.get("process_mode") as int) != PROCESS_MODE_DISABLED:
			bad.append("one next door isn't asleep")
	if not bad.is_empty():
		print("  %s into %s: %s" % [from_id, here_id, ", ".join(bad)])
	return bad.is_empty()


## The most two grounds are apart along the edge of `id`, every 2 m all round, and where.
func _gap_round(id: String) -> Array:
	var g: TownGround = _town(id).get("ground")
	var m := float(TownGround.MARGIN)
	var worst := 0.0
	var where := Vector2.ZERO
	for i in range(-int(m), int(maxf(g.size.x, g.size.y) + m) + 1, 2):
		for p: Vector2 in [Vector2(i, -m), Vector2(i, g.size.y + m), Vector2(-m, i), Vector2(g.size.x + m, i)]:
			if p.x > g.size.x + m or p.y > g.size.y + m:
				continue
			var off := absf(g.height(p) - WildGround.world_height(WildGround.corner(id) + p))
			if off > worst:
				worst = off
				where = p
	return [worst, where]


func _check() -> void:
	_ok(here_id == "divide" and others.is_empty(), "he starts in The Divide, and no other district is built")
	_ok(await _until(func() -> bool: return wild != null, 90.0), "the wild country stands %.1f s later" % (building_ms / 1000.0))
	var g: TownGround = here.get("ground")
	here.call("put_pip", g.pin("xCauseway"))
	var start_nodes := get_tree().get_node_count()
	var way: PackedVector2Array = g.way("Spawnbury Bridge")["line"]   # timed while he runs
	here.call("put_pip", way[1])
	here.call("_follow", 1.0, true)
	var walk := await _run(way.slice(1, way.size() - 1), 30.0)
	_ok(walk["ok"], "he runs up the road while the next district is built: slowest frame %.0f ms" % walk["slowest"])
	await _until(func() -> bool: return ready_next)
	print("  built in %.1f s; %d nodes more" % [building_ms / 1000.0, get_tree().get_node_count() - start_nodes])
	for exit: String in ["xStrand", "xDivide", "xStrand", "xDivide"]:
		var id := here_id
		here.call("put_pip", _path_out(exit)[0])
		here.call("_follow", 1.0, true)
		await _until(func() -> bool: return ready_next)
		var level: float = (here.get("ground") as TownGround).level
		var run := await _run(_path_out(exit), 20.0)
		_ok(run["crossed"] and here_id != id and await _came_through(id, level), "%s: he crosses into %s, slowest frame %.0f ms" % [id, here_id, run["slowest"]])
	# off into the wild, where there is no road, and saved there
	here.call("put_pip", Vector2(60.0, 4.0))
	here.call("_follow", 1.0, true)
	var off := await _run(PackedVector2Array([Vector2(60.0, -40.0)]), 20.0)
	_ok(off["crossed"] and here_id == WILD and next_id == "divide", "he walks out of The Divide over its north bank, into %s" % here_id)
	await _back_from_a_save()
	off = await _run(PackedVector2Array([_spot("divide").position + Vector2(60.0, 4.0)]), 30.0)
	_ok(off["crossed"] and here_id == "divide", "and back in")
	_done()


func _done() -> void:
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


## The whole Strand road, to the district at the far end, and back.
func _check_road() -> void:
	await _until(func() -> bool: return wild != null)
	here.call("put_pip", _path_out("xStrand")[0])
	await _until(func() -> bool: return ready_next)
	await _run(_path_out("xStrand"), 20.0)
	var road: PackedVector2Array = (here.get("ground") as TownGround).way("The Strand road")["line"]
	here.call("put_pip", road[0])
	here.call("_follow", 1.0, true)
	var from := Time.get_ticks_msec()
	road.append(_path_out("xNext")[1])
	var along := await _run(road, 90.0)
	if not along["crossed"] or here_id != "strand":   # with no window he runs faster than the clock the building goes by, and has to wait at the edge
		await _until(func() -> bool: return here_id == "strand" or others.has("strand"))
		if here_id != "strand":
			await _run(_path_out("xNext"), 20.0)
	_ok(here_id == "strand", "he runs the whole road and into %s in %.0f s, slowest frame %.0f ms" % [here_id, (Time.get_ticks_msec() - from) / 1000.0, along["slowest"]])
	await _run(_path_out("xDivide"), 20.0)
	await _back_from_a_save()
	_ok(await _until(func() -> bool: return _coming == "" and _all().all(func(id: String) -> bool: return others.has(id) or _far_off(id) >= _seen_from_afar()), 120.0),
			"every district he could see from the road is built behind him, %d of %d" % [others.size(), _all().size()])
	print("  nodes now %d, memory %d MB" % [get_tree().get_node_count(), OS.get_static_memory_usage() / 1000000])
	# on a phone, those far off are put away
	keeps_all = false
	here.call("put_pip", Vector2(130, 106))
	_ok(await _until(func() -> bool: return others.is_empty(), 5.0), "far from both ends of the road, the other districts are put away")
	await get_tree().create_timer(3.0).timeout
	_ok(others.is_empty() and _coming == "", "and nothing is built again while he stays there")
	print("  nodes now %d, memory %d MB" % [get_tree().get_node_count(), OS.get_static_memory_usage() / 1000000])
	# and The Divide itself, people and quest and all, is built again while he walks back to it
	(GameState.towns.get_or_add("divide", {}) as Dictionary).merge({"heard": {"dv_nettle_fart": 1}, "has_drain": true}, true)
	here.call("put_pip", (here.get("ground") as TownGround).pin("xDivide") + Vector2(30, -2))
	here.call("_follow", 1.0, true)
	var back := PackedVector2Array()
	for i in 2000:   # his minutes go by in seconds here, and the building goes by the clock
		back.append((here.get("ground") as TownGround).pin("xDivide") + Vector2(10 if i % 2 == 0 else 30, -1))
	var again_walk := await _run(back, 1500.0, func() -> bool: return others.has("divide"))
	_ok(others.has("divide") and again_walk["slowest"] < 90.0, "he walks about while The Divide is built: slowest frame %.0f ms" % again_walk["slowest"])
	print("  built in %.1f s" % (building_ms / 1000.0))
	await _run(_path_out("xDivide"), 20.0)
	for i in 5:
		await get_tree().physics_frame
	var quest: DivideQuest = here.get("quest")
	_ok(here_id == "divide" and quest != null and quest.has_drain and quest.folk.heard.has("dv_nettle_fart"), "he is back in The Divide, and it remembers the handle he had")
	_done()


## A save made here comes back here.
func _back_from_a_save() -> void:
	await get_tree().physics_frame
	var spot: Dictionary = here.call("save_spot")
	var folder := SaveGame.folder
	SaveGame.folder = "user://saves_tidesend_check/"
	_probe = false
	var wrote := SaveGame.save(1, self)
	_probe = true
	var was := GameState.to_dict()
	GameState.reset()
	var scene := SaveGame.restore(1)
	_ok(spot.has("position") and wrote and scene == scene_file_path and (GameState.towns.get(KEY, {}) as Dictionary).get("at") == here_id, "he is saved in %s" % here_id)
	SaveGame.clear_all()
	SaveGame.folder = folder
	var again_one: Node3D = (load(scene_file_path) as PackedScene).instantiate()
	get_parent().add_child(again_one)
	var there: Node3D = again_one.get("here")
	_ok(again_one.get("here_id") == here_id and (there.get("pip") as Node3D).position.distance_to(spot["position"]) < 0.3, "loaded again, he stands where he was")
	again_one.free()
	GameState.from_dict(was)
	(here.get("cam") as Camera3D).make_current()


## Out of the district he starts in, every 36 m along each side and by every road, and straight in again.
func _check_around() -> void:
	await _until(func() -> bool: return wild != null and bool(here.get("built")))
	here.set("held", false)
	here.call("set_tide", "low", true)
	var id := here_id
	var g: TownGround = here.get("ground")
	var gap := _gap_round(id)
	_ok(float(gap[0]) < 0.05, "%s: its ground meets the wild's all round, %.2f m out at worst, at %s" % [id, gap[0], gap[1]])
	var tries: Array[Array] = []
	for w: Dictionary in _ways_out(id):
		var j := g.join(w["exit"])
		tries.append([w["exit"], j["at"], j["out"]])
	for side: Array in [[Vector2.ZERO, Vector2.RIGHT, Vector2.UP, g.size.x], [Vector2(0, g.size.y), Vector2.RIGHT, Vector2.DOWN, g.size.x], [Vector2.ZERO, Vector2.DOWN, Vector2.LEFT, g.size.y], [Vector2(g.size.x, 0), Vector2.DOWN, Vector2.RIGHT, g.size.y]]:
		var along := 12.0
		while along < float(side[3]):
			tries.append(["", (side[0] as Vector2) + (side[1] as Vector2) * along - (side[2] as Vector2) * 2.0, side[2]])
			along += 36.0
	var out := 0
	var shut := 0   # places where it is too deep or too steep, or a cliff stands
	var stuck := PackedStringArray()
	for t: Array in tries:
		var at: Vector2 = t[1]
		var way: Vector2 = t[2]
		var dry := g.can_walk(at)
		for k in range(1, 40):
			var p := at + way * k
			dry = dry and (t[0] != "" or absf(g.height(p) - g.height(p - way)) < 1.1 and not g.rocks.any(func(r: TownRock) -> bool: return r.inside(p) > -1.0)) and g.can_walk(p) if k < 28 else dry and WildGround.world_height(WildGround.corner(id) + p) > g.level - TownGround.PADDLE
		if not dry:
			if t[0] != "":
				_ok(false, "%s: the road out at %s is under water at low tide" % [id, t[0]])
			shut += 1
			continue
		here.call("put_pip", at)
		here.call("_follow", 1.0, true)
		for i in 12:
			await get_tree().physics_frame
		var near := _nearest(_all())   # with no window he outruns the building
		await _until(func() -> bool: return (_coming == "" or (is_instance_valid(_making) and bool(_making.get("waits")))) and (others.has(near) or _far_off(near) > CLOSE))
		var level: float = g.level
		var run := await _run(PackedVector2Array([at + way * 40.0]), 12.0)
		var there := here_id
		var fine: bool = run["crossed"] and await _came_through(id, level)
		if fine:
			var in_again := _spot(id).position + at
			run = await _run(PackedVector2Array([in_again]), 14.0)
			fine = run["crossed"] and here_id == id and await _came_through(there, level)
		if fine:
			out += 1
		else:
			stuck.append("%s %s%s, stopped at %s in %s" % [at.round(), t[0], " got out" if there != id else "", _pip_at().round(), here_id])
		if here_id != id:   # put him back for the next
			var p := _spot(id).position + at
			(here.get("pip") as TownWalker).position = Vector3(p.x, g.stand(at), p.y)
			_cross(id)
	print("  in %.0f s" % (Time.get_ticks_msec() / 1000.0))
	_ok(stuck.is_empty(), "%s: out and in again at %d of %d places round it%s" % [id, out, tries.size() - shut, "" if stuck.is_empty() else "; not at " + ", ".join(stuck)])
	_done()


## The edges of The Divide, out in the wild, and the whole of it from above.
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.render_loop_enabled = false   # drawn only for the pictures themselves: needs --fixed-fps 60
	await _until(func() -> bool: return wild != null)
	here.set("held", false)
	for shot: Array in [["1_the_drain", "divide", Vector2(84, 6), Vector2(0.1, -1)], ["2_over_the_edge", "divide", Vector2(2, 60), Vector2(-1, -0.2)], ["3_the_tower", "divide", Vector2(226, 40), Vector2(1, -0.62)],
			["4_back_at_the_divide", WILD, Vector2(-70, 40), Vector2(1, 0.2)], ["5_from_the_moor", WILD, Vector2(330, -100), Vector2(0.45, -0.9)], ["6_the_bridge_over_the_road", WILD, Vector2(476, 40), Vector2(0.1, 1)],
			["7_on_the_strand_road", "strand_road", Vector2(172, 70), Vector2(1, -0.1)], ["8_the_dunes", WILD, Vector2(700, 20), Vector2(0.2, 1)]]:   # in the world's metres
		var id: String = shot[1]
		var at: Vector2 = shot[2] if id != "strand_road" else WildGround.corner(id) + (shot[2] as Vector2)
		here.set("_auto", false)
		(here.get("pip") as TownWalker).put(Vector3(at.x, 0, at.y) - _corner_now())
		for i in 3:
			await get_tree().physics_frame
		await _until(func() -> bool: return _coming == "" and (others.has(_nearest(_all())) or _far_off(_nearest(_all())) > SEEN))
		if here_id != id and _town(id) != null:
			_cross(id)
		here.set("_auto", true)
		here.call("put_pip", at - WildGround.corner(id))
		for i in 20:
			await get_tree().physics_frame
		await _look(dir, shot[0], shot[3])
		if shot[0] == "3_the_tower":   # as the talk on the lookout's bench frames it
			var bench := Vector3.ZERO
			for b: Vector3 in (here.get("dressing") as TownDressing).benches:
				bench = b if b.y > bench.y else bench
			var view: Array = here.call("_tower_view", bench)
			(here.get("cam") as Camera3D).look_at_from_position(view[0], view[1])
			here.set_process(false)
			RenderingServer.render_loop_enabled = true
			await here.call("_snap", dir, "3_the_tower_from_the_bench")
			RenderingServer.render_loop_enabled = false
			here.set_process(true)
	var cam: Camera3D = here.get("cam")
	here.set_process(false)
	(cam.get_world_3d().environment as Environment).fog_enabled = false
	if here.get("air") != null:
		(here.get("air") as Look3DAtmosphere).rest(true)
	cam.far = 4000.0
	cam.position = Vector3(150, 900, 1000) - _corner_now()
	cam.look_at(Vector3(150, 0, 100) - _corner_now(), Vector3.UP)
	RenderingServer.render_loop_enabled = true
	await here.call("_snap", dir, "9_above")
	get_tree().quit()


## Where the one he is in has its corner, in the world.
func _corner_now() -> Vector3:
	var c := WildGround.corner(here_id)
	return Vector3(c.x, 0, c.y)


func _look(dir: String, named: String, way: Vector2) -> void:
	here.set("_yaw", atan2(-way.x, -way.y))
	((here.get("pip") as TownWalker).look as Node3D).rotation.y = atan2(way.x, way.y)
	for i in 3:
		await get_tree().physics_frame
	here.call("_follow", 1.0, true)
	RenderingServer.render_loop_enabled = true
	await here.call("_snap", dir, named)
	RenderingServer.render_loop_enabled = false
