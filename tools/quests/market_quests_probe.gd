extends "res://scripts/wickwater_3d.gd"
## Plays the Lantern Market's side quests in the real 3D Wickwater (THE-220, THE-222, THE-223; recipe: docs/recipes/quests.md,
## "Lantern Market stall quests"). It is Wickwater itself with another probe on top, so it needs no change to the game's
## own scripts. A quest is a list of beats: who to talk to, which conversation must play, which flag it must set.
##   godot --headless --fixed-fps 60 --path . res://tools/quests/market_quests_probe.tscn -- --market-quests
## Under a display, `-- --market-quests --shot=<dir>` also saves a picture of the lines named in SHOTS.

const RIPE := [
	["berry_seller", "lm_berries_ripe_ask", "ripe_asked"],
	["berry_seller", "lm_berries_ripe_done", "ripe_told"],
	["berry_seller", "lm_berries_again", ""],
]
const TOWEL := [
	["cloth_seller", "lm_cloth_flannel_ask", "flannel_asked"],
	["cloth_seller", "lm_cloth_flannel_waiting", ""],
	["mistle", "wk_mistle_hello", "mistle_met"],
	["mistle", "lm_cloth_flannel_mistle", "flannel_given"],
	["mistle", "lm_mistle_dry_again", ""],
	["cloth_seller", "lm_cloth_flannel_done", "flannel_told"],
	["cloth_seller", "lm_cloth_sash_ask", "sash_offered"],
]
const CARVER := [
	["carver_seller", "lm_carver_mothrag", "mothrag_carved"],
	["carver_seller", "lm_carver_again", ""],
]
const STACK := [
	["fruit_stack_seller", "lm_fruit_stack_try", "stack_tried"],
	["fruit_stack_seller", "lm_fruit_stack_again", ""],
]
const POT := [
	["pot_seller", "lm_pots_ring_ask", "pot_asked"],
	["pot_seller", "lm_pots_ring_waiting", ""],
	["fennick_glissade", "wk_fennick_pot", "pot_given"],
	["fennick_glissade", "wk_fennick_waiting", ""],
	["pot_seller", "lm_pots_ring_done", "pot_told"],
	["pot_seller", "lm_pots_again", ""],
]
const POT_AFTER := [
	["fennick_glissade", "wk_fennick_finale_pot", "fennick_promised"],
	["fennick_glissade", "wk_fennick_mothrag", "mothrag_stand"],
	["fennick_glissade", "wk_fennick_stand_again", ""],
	["pot_seller", "lm_pots_ring_heard", ""],
]
const DEER := ["deer_sign", "wk_deer_sign_fire", ""]
## Conversation -> the lines (from 0) to photograph.
const SHOTS := {
	"lm_berries_ripe_ask": [0], "lm_berries_ripe_done": [1, 6], "lm_cloth_flannel_ask": [7],
	"lm_cloth_flannel_mistle": [3], "lm_mistle_dry_again": [2],
	"lm_carver_mothrag": [0, 7], "lm_fruit_stack_try": [1, 6], "wk_deer_sign_fire": [0],
	"lm_pots_ring_ask": [1], "wk_fennick_pot": [1], "wk_fennick_finale_pot": [1], "wk_fennick_mothrag": [5], "wk_fennick_stand_again": [0],
}

var _where := {}


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--pot-only"):
		_pot_only.call_deferred()
	elif args.has("--market-quests"):
		_market_probe.call_deferred()
	else:
		super(args)


## `--pot-only`: just the pot that rings, for a quick run with pictures; `--pot-only --stand` just the music stand.
func _pot_only() -> void:
	_where = _story_squares()
	if OS.get_cmdline_user_args().has("--stand"):   # only the picture of the full music stand and what it costs to draw
		_fresh("wk_road")
		for flag: String in ["band_asked", "band_tuned", "wickwater_done", "fennick_promised", "pot_given", "pot_told", "mothrag_carved", "mothrag_stand"]:
			GameState.set_flag(flag)
		await _beat(["fennick_glissade", "wk_fennick_stand_again", ""])
		await _shoot_stand()
	else:
		await _pot()
	_finish()


func _finish() -> void:
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


## The pot that rings (THE-223): asked for only once Fennick can take it, a save and load on the way, then the finale's after-talk
## opens on it and the carved Mothrag goes next to it on his stand.
func _pot() -> void:
	_fresh("wk_arrive")
	_talk_is("pot_seller", "lm_pots_hello", "pots_met", "first hello")
	_check(Story3D.more_lines(_story.npc_def("pot_seller"), "lm_pots_hello").is_empty(), "pot: no ask before the festival is got ready")
	_fresh("wk_festival_prep")
	_talk_is("pot_seller", "lm_pots_hello", "pot_asked", "first met during festival prep")
	_check(Story3D.more_lines(_story.npc_def("pot_seller"), "lm_pots_hello").size() == 7, "pot: the hello goes straight on into the ask")
	GameState.set_flag("pots_met")
	await _beat(POT[0])
	_check(QuestLog.is_active("pot_that_rings") and GameState.item_count("ringing_pot") == 1, "pot: the ask starts the quest and gives the pot")
	_marked("pot_that_rings", "fennick_glissade")
	await _beat(POT[1])
	_reload()
	_check(QuestLog.is_active("pot_that_rings") and GameState.item_count("ringing_pot") == 1, "pot: carrying it survives save and load")
	_talk_is("fennick_glissade", "wk_fennick_hello", "band_asked", "he says what he needs before he takes the pot")
	GameState.set_flag("band_asked")
	await _beat(POT[2])
	_check(GameState.item_count("ringing_pot") == 0, "pot: Fennick has it, Pip doesn't")
	_check(_on_stand() == ["pot"], "pot: it is on the music stand (%s)" % [_on_stand()])
	_marked("pot_that_rings", "pot_seller")
	for i in range(3, POT.size()):
		await _beat(POT[i])
	_check(QuestLog.is_done("pot_that_rings"), "pot: the quest is done")
	# after the finale, with the carving in his pocket
	for flag: String in ["band_tuned", "mothrag_carved", "wickwater_done"]:
		GameState.set_flag(flag)
	GameState.add_item("mothrag_carving")
	_reload()
	for beat: Array in POT_AFTER.slice(0, 3):
		await _beat(beat)
	_check(_on_stand() == ["pot", "carving"], "pot: the carving stands next to it (%s)" % [_on_stand()])
	_check(GameState.item_count("mothrag_carving") == 0, "pot: Fennick has the carving")
	await _shoot_stand()
	await _beat(POT_AFTER[3])
	# every other order: the pot after the finale, with and without the carving on the stand
	for carved: bool in [false, true]:
		_fresh("wk_road")
		for flag: String in ["band_asked", "band_tuned", "wickwater_done", "pot_asked"]:
			GameState.set_flag(flag)
		_talk_is("fennick_glissade", "wk_fennick_finale", "fennick_promised", "pot still in his pocket: the plain after-talk first")
		GameState.set_flag("fennick_promised")
		if carved:
			GameState.set_flag("mothrag_carved")
			GameState.set_flag("mothrag_stand")
		_talk_is("fennick_glissade", "wk_fennick_pot_late", "pot_given", "then the pot")
		GameState.set_flag("pot_given")
		_talk_is("fennick_glissade", "wk_fennick_stand_again" if carved else "wk_fennick_pot_again", "", "and afterwards")
		_talk_is("pot_seller", "lm_pots_ring_done_late", "pot_told", "told after the finale")


func _talk_is(id: String, conv: String, flag: String, what: String) -> void:
	var got := Story3D.pick_talk(_story.npc_def(id))
	_check(got[0].get_slice(" ", 0) == conv and got[1] == flag, "%s: %s (%s, plays %s and sets '%s')" % [id, what, conv, got[0], got[1]])


## With `--shot`, a close look at the music stand with both on it, from the side Fennick reads it.
func _shoot_stand() -> void:
	var stand := find_child("MusicStand", true, false) as MusicStand
	if _shot_dir == "" or stand == null:
		return
	cam_scene = {"at": stand.global_position + Vector3(0, 0.8, 0), "yaw": stand.global_rotation.y + 0.45, "pitch": 0.3, "dist": 3.4}
	_cam_focus = cam_scene["at"]
	for i in 200:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("music_stand.png"))
	for shown: bool in [false, true]:
		stand.visible = shown
		for i in 3:
			await RenderingServer.frame_post_draw
		print("DRAWS music stand %s: %d" % ["shown" if shown else "hidden", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_viewport().disable_3d = true
	cam_scene = {}


## What is on Fennick's music stand now, from the pot's end.
func _on_stand() -> Array:
	var stand := find_child("MusicStand", true, false) as MusicStand
	if stand == null:
		return []
	stand._look(true)
	return stand._on.keys()


func _market_probe() -> void:
	print("PROBE Lantern Market side quests")
	_where = _story_squares()
	_fresh("wk_arrive")
	var pebbles := GameState.pebbles
	# A taste for ripe: one stall, two talks, one berry
	_check(not QuestLog.is_active("taste_for_ripe"), "ripe: not started before the ask")
	await _beat(RIPE[0])
	_check(QuestLog.is_active("taste_for_ripe"), "ripe: the ask starts the quest")
	_marked("taste_for_ripe", "berry_seller")
	await _beat(RIPE[1])
	_check(QuestLog.is_done("taste_for_ripe"), "ripe: the face finishes the quest")
	await _beat(RIPE[2])
	_check(GameState.item_count("ripe_bogberry") == 1, "ripe: one berry, once")
	# Not a towel: the flannel goes from the stall to Mistle, with a save and load while Pip carries it
	await _beat(TOWEL[0])
	_check(QuestLog.is_active("not_a_towel") and GameState.item_count("small_flannel") == 1, "towel: the ask starts the quest and gives the flannel")
	_marked("not_a_towel", "mistle")
	await _beat(TOWEL[1])
	_reload()
	_check(QuestLog.is_active("not_a_towel") and GameState.item_count("small_flannel") == 1, "towel: carrying the flannel survives save and load")
	await _beat(TOWEL[2])
	await _beat(TOWEL[3])
	_check(GameState.item_count("small_flannel") == 0, "towel: Mistle has the flannel, Pip doesn't")
	_marked("not_a_towel", "cloth_seller")
	for i in range(4, TOWEL.size()):
		await _beat(TOWEL[i])
	_check(QuestLog.is_done("not_a_towel"), "towel: every step done, the quest is done")
	_check(GameState.pebbles == pebbles + 15, "towel: fifteen pebbles, once (%d)" % (GameState.pebbles - pebbles))
	_reload()
	_check(QuestLog.is_done("not_a_towel") and QuestLog.is_done("taste_for_ripe") and GameState.item_count("ripe_bogberry") == 1, "both quests and the berry survive save and load")
	_mistle_order()
	await _jokes()
	await _pot()
	_finish()


## The carver, the fruit stack and the deer sign: each gives its thing once, and Fennick gets the carving after the finale.
func _jokes() -> void:
	_fresh("wk_arrive")
	for beat: Array in CARVER + STACK + [DEER]:
		await _beat(beat)
	_check(GameState.item_count("mothrag_carving") == 1 and GameState.item_count("sauce_spoon") == 1, "jokes: one carving and one spoon")
	_reload()
	var fennick := _story.npc_def("fennick_glissade")
	_fresh("wk_road")
	for flag: String in ["mothrag_carved", "band_asked", "band_tuned"]:
		GameState.set_flag(flag)
	GameState.flags.erase("wickwater_done")
	GameState.add_item("mothrag_carving")
	_check(_fennick() == "wk_fennick_after", "fennick: nothing about the carving before the finale")
	GameState.set_flag("wickwater_done")
	_check(_fennick() == "wk_fennick_finale", "fennick: the band's promise comes first")
	GameState.set_flag("fennick_promised")
	_check(_fennick() == "wk_fennick_mothrag", "fennick: then the carving")
	GameState.set_flag("mothrag_stand")
	Story3D.apply_on_set(fennick, "mothrag_stand")
	_check(_fennick() == "wk_fennick_mothrag_again" and GameState.item_count("mothrag_carving") == 0, "fennick: he keeps it")


func _fennick() -> String:
	return String(Story3D.pick_talk(_story.npc_def("fennick_glissade"))[0]).get_slice(" ", 0)


## Mistle also carries a main quest (wake the visitors). Whatever state that is in, the flannel can still be given, and
## it never swallows one of the main quest's talks.
func _mistle_order() -> void:
	_fresh("wk_visitors")
	GameState.set_flag("flannel_asked")
	_takes("wk_mistle_visitors", "never met, visitors chapter: the main quest's ask comes first")
	GameState.set_flag("visitors_asked")
	_takes("lm_cloth_flannel_mistle", "visitors under way: she takes the flannel")
	GameState.set_flag("flannel_given")
	_takes("wk_mistle_waiting", "flannel given: back to the visitors")
	GameState.set_flag("visitors_woken")
	_takes("wk_mistle_after_visitors", "visitors awake: her own line, not the flannel's")
	GameState.flags.erase("flannel_given")
	_takes("lm_cloth_flannel_mistle", "visitors awake, flannel late: she still takes it")


func _takes(conv: String, what: String) -> void:
	var got := String(Story3D.pick_talk(_story.npc_def("mistle"))[0]).get_slice(" ", 0)
	_check(got == conv, "mistle: %s (%s, plays %s)" % [what, conv, got])


func _fresh(chapter: String) -> void:
	GameState.reset()
	QuestLog.refresh(true)
	Inventory.ensure_started()
	_skip_story_triggers()
	StorySpine.jump(chapter)
	GameState.set_flag(FireflyFollower.FLAG)


## Out to the JSON a save file holds, and back in.
func _reload() -> void:
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	GameState.reset()
	QuestLog.refresh(true)
	GameState.from_dict(saved)


## The map and minimap point at `target` for the quest's current step. A stall's keeper gets a mark only once the map
## knows where stalls' keepers stand (WorldMapData.story_pos).
func _marked(quest: String, target: String) -> void:
	if not _map_hud.data.story_pos.has(target):
		print("NOTE  %s: the map can't mark %s yet (a stall's keeper isn't in story_pos)" % [quest, target])
		return
	var at: Array[String] = []
	for m: Dictionary in _map_hud.data.quest_markers():
		if m["quest"] == quest:
			at.append(String(m["target"]))
	_check(at.size() == 1 and at[0] == target, "%s: the map points at %s (points at %s)" % [quest, target, at])


## One beat of a quest: walk up, check who is in reach and which talk they have, press Talk to the end.
func _beat(beat: Array) -> void:
	var id: String = beat[0]
	var conv: String = beat[1]
	get_viewport().disable_3d = true   # building squares under a software renderer is slow with the view on
	var ok := await _go_to_npc(id, _where.get(id, ""))
	_check(ok and _story_npc_near() == id and _free(Vector2(_pip.position.x, _pip.position.z)), "%s: Pip can stand in front of them, clear of everything" % id)
	var def := _story.npc_def(id)
	var got := String(Story3D.pick_talk(def)[0]).get_slice(" ", 0)
	_check(got == conv, "%s: plays %s (plays %s)" % [id, conv, got])
	if _shot_dir != "" and SHOTS.has(conv):
		await _shoot_talk(id, conv)
	else:
		_check(await _talk_through(id), "%s: %s opens and ends" % [id, conv])
	if String(beat[2]) != "":
		_check(GameState.get_flag(beat[2]) == true, "%s: flag %s set" % [id, beat[2]])


func _shoot_talk(id: String, conv: String) -> void:
	var at := npc_position(id)
	_cam_yaw = atan2(_pip.position.x - at.x, _pip.position.z - at.z)
	_cam.position = Vector3.ZERO
	_cam_focus = _pip.position + Vector3(0, 1.0, 0)   # not INF: a talk that lays things out moves the view from here
	_story.talk(id)
	for i in 3:
		await get_tree().process_frame
	var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	_check(box != null, "%s: %s opens" % [id, conv])
	if box == null:
		return
	for want: int in SHOTS[conv]:
		while is_instance_valid(box) and box._at < want:
			await _story_click()
		if box._revealing():
			await _story_click()   # the whole line, and its choices
		if not cam_scene.is_empty():   # the view is on its way round to what he laid out
			for i in 150:
				await get_tree().process_frame
		get_viewport().disable_3d = false
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(_shot_dir)
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("%s_%d.png" % [conv, want]))
		print("SHOT %s line %d" % [conv, want])
		get_viewport().disable_3d = true
	while _story.busy:
		await _story_click()
