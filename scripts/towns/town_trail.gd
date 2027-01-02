class_name TownTrail
extends Node3D
## The way to wherever Pip is going in a town of Tidesend: the dotted trail for the map and the small gold arrow ahead of him. It goes to the waypoint
## he set on the big map (TownWaypoint), in this district or by the road towards the next, and otherwise to where the quest wants him (TownGuide), or with
## nothing else under way, by the road to the district the strip suggests (TidesendDays.next_id).

const ARROW_AHEAD := 2.4
const ARROW_LIFT := 0.3
const LOOK_ALONG := 7.0       ## the arrow points this far along the trail
const OFF_TRAIL := 5.0        ## he has left it: find him another
const MOVED := 6.0            ## and he has come this far since it was found: look again, he may have a shorter way now
const ARRIVED := 8.0          ## metres from a waypoint at which he is there
const WORK_MS := 0.8          ## a frame, on knowing the ways

var town: Node3D
var district := ""
var hud: TownMapHud
var paths: TownPaths
var quest_goal := Vector3.INF         ## set by TownGuide, where there is one
var idle := true                      ## nothing is under way here: TownGuide says, and where there is none nothing ever is
var trail := PackedVector2Array()     ## for the map: the way to go, from Pip
var flag := Vector2.INF               ## for the map: the waypoint, or the road out towards it

var _goal := Vector3.INF
var _trail_to := Vector3.INF
var _trail_from := Vector3.INF
var _trail_made := -1
var _dry := 0.0                       ## metres to the next district by a road that is under water just now, when that is far shorter
var _out := Vector2.ZERO              ## which way the road leads, when the goal is a way out of the district
var _arrow: MeshInstance3D
var _tick := 0.0


func _init(for_town: Node3D, id: String, on: TownMapHud) -> void:
	town = for_town
	district = id
	hud = on
	name = "TownTrail"
	paths = TownPaths.new(town.get("ground"), town)


func _ready() -> void:
	_arrow = MeshInstance3D.new()
	_arrow.mesh = QuestGuide._arrow_mesh()
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.vertex_color_use_as_albedo = true
	am.vertex_color_is_srgb = true
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # drawn after the puddles have read the screen, or it hangs upside down in them
	am.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	_arrow.material_override = am
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.visible = false
	add_child(_arrow)


## The two ends of the ferry ride, if the trail takes one.
func ferry_leg() -> PackedVector2Array:
	var i := paths.ferry_in(trail)
	return PackedVector2Array() if i < 0 else PackedVector2Array([trail[i], trail[i + 1]])


## "35 m", by the trail if there is one, and "by ferry" when that is how.
func how_far(to: Vector3) -> String:
	var pip: Vector3 = (town.get("pip") as Node3D).position
	var far := 0.0
	for i in trail.size() - 1:
		far += trail[i].distance_to(trail[i + 1])
	if trail.is_empty():
		far = Vector2(to.x - pip.x, to.z - pip.z).length()
	far = roundf(far / 5.0) * 5.0
	var said := "here" if far < 10.0 else "%d m" % int(far)
	return said + (", over on Dilly's ferry" if paths.ferry_in(trail) >= 0 else "")


## The strip's words, with the waypoint in front of the quest while he has one.
func told(now: Dictionary) -> Dictionary:
	var to := _bound()
	if to.is_empty():
		return now
	var home := to.has("home")
	var others: Array[String] = []
	if String(now["text"]) != "" and not home and not to.has("next"):
		others.append(String(now["text"]))
	for o: String in now["others"]:
		if others.size() < QuestStrip.MORE:
			others.append(o)
	var where := how_far(_goal) if _goal != Vector3.INF else ""
	if to.has("next"):
		if _goal == Vector3.INF:
			where = "no way on foot at this tide"
		elif district != "wild":
			where = "by the road out" + (", " + where if where != "here" else "")
		return {"text": "Have a look at %s. It's on the map." % String(to["name"]), "where": where, "others": others}
	if district == "wild":
		where = "%s, in %s" % [where, TownWaypoint.district_name(String(to["district"]))] if where != "" else "in %s: no road there at this tide" % TownWaypoint.district_name(String(to["district"]))
	elif String(to["district"]) != district:
		var name_ := TownWaypoint.district_name(String(to["district"]))
		where = "in %s, by the road out" % name_ if _goal != Vector3.INF else "in %s: no way on foot at this tide" % name_
		if _dry > 0.0 and _goal != Vector3.INF:   # a low road is under water, and he would walk a mile round it without being told
			where = "in %s, the long way round. At low tide it's only %d m" % [name_, int(roundf(_dry / 10.0) * 10.0)]
	return {"text": TadDay.HOMEWARD if home else "Go to: %s" % String(to["name"]), "where": where, "others": others}


func _process(delta: float) -> void:
	if bool(town.get("asleep")):
		_arrow.visible = false
		return
	if district != "wild":   # out there are only the roads (WildRoads)
		paths.work(WORK_MS)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_aim()
		_find_trail((town.get("pip") as Node3D).position)
	var folk := town.get("folk") as TownFolk
	var busy := (folk != null and (folk.talking or folk.away)) or bool(town.get("held"))
	_place_arrow(town.get("cam") as Camera3D, busy)


## Where he has said he is going, or home to Tad's of an evening, or with nothing to do here, on to the next place.
func _bound() -> Dictionary:
	var own := TownWaypoint.current()
	if own.is_empty() and district != DivideQuest.KEY:
		own = TadDay.homeward()
	if not own.is_empty() or not idle or Release.first_play():
		return own
	var next := TidesendDays.next_id(district)
	return {} if next == "" else {"district": next, "name": TownWaypoint.district_name(next), "next": true}


## Where to, this time.
func _aim() -> void:
	var to := _bound()
	_out = Vector2.ZERO
	flag = Vector2.INF
	if to.is_empty():
		_goal = quest_goal
		return
	var ground: TownGround = town.get("ground")
	var pip: Vector3 = (town.get("pip") as Node3D).position
	if String(to["district"]) == district:
		var p := Vector2(float(to["at"][0]), float(to["at"][1]))
		_goal = Vector3(p.x, ground.stand(p, -INF), p.y)
		flag = p
		if Vector2(pip.x, pip.z).distance_to(p) < ARRIVED and hud.active():
			TownWaypoint.clear()
			town.call("say", "%s. Here we are." % String(to["name"]))
			_goal = quest_goal
			flag = Vector2.INF
		return
	_goal = Vector3.INF
	_dry = WildRoads.shorter_when_dry(district, String(to["district"]), ground.level) if district != "wild" else 0.0
	if district == "wild":
		var wild := ground as WildGround
		trail = WildRoads.trail(Vector2(pip.x, pip.z) + wild.origin, String(to["district"]), ground.level)
		for i in trail.size():
			trail[i] -= wild.origin
		if not trail.is_empty():
			flag = trail[-1]
			_goal = Vector3(flag.x, ground.stand(flag, INF), flag.y)
		return
	for exit: String in WildRoads.exits_towards(district, String(to["district"]), ground.level):
		var j := ground.join(exit)
		if j.is_empty():
			continue
		var at: Vector2 = j["at"] - (j["out"] as Vector2) * 1.0
		var goal := Vector3(at.x, ground.stand(at, -INF), at.y)
		if paths.ready() and paths.route(pip, goal).is_empty():
			continue   # that road is under water just now: try another
		_goal = goal
		_out = j["out"]
		flag = at
		return


## The way to the goal, from where he is now. It is looked for again when he has left it or come a fair way along, or it leads to the wrong place.
func _find_trail(pip: Vector3) -> void:
	if district == "wild" and _goal != Vector3.INF:
		return   # _aim has it already
	if _goal == Vector3.INF:
		trail = PackedVector2Array()
		_trail_to = Vector3.INF
		return
	var here := Vector2(pip.x, pip.z)
	var same := _trail_to.distance_to(_goal) < 3.0 and _trail_made == paths.made
	if same and not trail.is_empty() and _trail_from.distance_to(pip) < MOVED:
		var near := 0
		var off := INF
		for i in mini(trail.size() - 1, 12):
			var d := Geometry2D.get_closest_point_to_segment(here, trail[i], trail[i + 1]).distance_to(here)
			if d <= off:
				off = d
				near = i
		if off < OFF_TRAIL:
			trail = trail.slice(near)   # what is behind him goes
			trail[0] = here
			return
	elif same and trail.is_empty() and _trail_from.distance_to(pip) < MOVED:
		return   # there was none, and there still isn't
	trail = paths.route(pip, _goal)
	if not trail.is_empty():
		trail[0] = here
	_trail_to = _goal
	_trail_from = pip
	_trail_made = paths.made


func _place_arrow(cam: Camera3D, hide: bool) -> void:
	_arrow.visible = false
	var pip := town.get("pip") as Node3D
	if hide or cam == null or _goal == Vector3.INF:
		return
	var here := Vector2(pip.position.x, pip.position.z)
	var to := Vector2(_goal.x, _goal.z) - here
	var leaving := _out != Vector2.ZERO and (to.length() < 6.0 or to.dot(_out) < 0.0)   # on the road out: keep going
	if leaving:
		to = _out
	elif to.length() < 5.0 or (to.length() < 40.0 and cam.is_position_in_frustum(town.to_global(_goal + Vector3.UP * 2.0))):
		return
	var left := LOOK_ALONG
	for i in trail.size() - 1:   # round the houses, not through them
		if leaving:
			break
		if i == paths.ferry_in(trail):   # he waits at the landing, so point at that
			if trail[i].distance_to(here) > 1.5:
				to = trail[i] - here
			break
		var long := trail[i].distance_to(trail[i + 1])
		if long >= left or i == trail.size() - 2:
			to = trail[i].lerp(trail[i + 1], minf(left / maxf(long, 0.01), 1.0)) - here
			break
		left -= long
	if to.length() < 0.5 and not leaving:
		return
	var dir := to.normalized()
	_arrow.rotation.y = lerp_angle(_arrow.rotation.y, atan2(dir.x, dir.y), minf(1.0, get_process_delta_time() * 6.0))
	var ahead := Vector2(sin(_arrow.rotation.y), cos(_arrow.rotation.y)) * (ARROW_AHEAD + 0.12 * sin(Time.get_ticks_msec() * 0.004))
	_arrow.position = Vector3(pip.position.x + ahead.x, pip.position.y + ARROW_LIFT, pip.position.z + ahead.y)
	_arrow.visible = true
