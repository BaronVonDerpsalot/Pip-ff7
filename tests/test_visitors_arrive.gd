extends SmokeTest
## The swirl-eyed visitors aren't there until Mistle asks (`here:`). NpcTurns and VisitorGroups both look at `here:`, and when
## both moved a visitor out of the way one kept the other's "nowhere" as their place: seen, but never woken, so the
## story stopped at the visitors for good.


class Place extends Node3D:
	var _pip := Node3D.new()
	var _active_npcs: Array = []
	var _story: Story3D

	func _init() -> void:
		add_child(_pip)


const ID := "visitor_1"
const HOME := Vector3(3, 0, 0)


## Whichever of the two looks first, both ways round.
func test_visitors_come_back_where_they_were() -> void:
	var had: Variant = GameState.flags.get("visitors_asked")
	for turns_first_away: bool in [true, false]:
		for turns_first_back: bool in [true, false]:
			var place := Place.new()
			add_child(place)
			place._story = Story3D.new()
			place.add_child(place._story)
			place._story.process_mode = Node.PROCESS_MODE_DISABLED
			place._story._host = place
			place._story._npcs = {ID: {"here": "flag:visitors_asked"}}
			var body := Node3D.new()
			place.add_child(body)
			var n := {"pos": HOME, "story": ID, "swirl_node": body, "mist": []}
			place._active_npcs.append(n)
			var turns := NpcTurns.new()
			turns.setup(place, place._pip, null)
			var groups := VisitorGroups.new()
			groups.setup(place)
			GameState.flags.erase("visitors_asked")
			_look(turns, groups, turns_first_away)
			check(VisitorGroups.distance(n, Vector2.ZERO) > 1000.0, "not there before they arrive")
			GameState.flags["visitors_asked"] = true
			_look(turns, groups, turns_first_back)
			check((n["pos"] as Vector3).is_equal_approx(HOME), "back where they stood, not at %s" % n["pos"])
			check(VisitorGroups.distance(n, Vector2.ZERO) < 5.0, "near enough for a fart to wake them")
			turns.free()
			groups.free()
			place.queue_free()
			await frames(1)
	if had == null:
		GameState.flags.erase("visitors_asked")
	else:
		GameState.flags["visitors_asked"] = had


func _look(turns: NpcTurns, groups: VisitorGroups, turns_first: bool) -> void:
	for i in 2:
		if turns_first:
			turns._process(1.0)
			groups._process(1.0)
		else:
			groups._process(1.0)
			turns._process(1.0)
