class_name DistrictMusic
extends RefCounted
## Which district's music the 3D world plays (THE-176): the shared "district_pool" of assets/music/screen_music.json,
## plus the district's own odd track from "districts". The district
## changes only once Pip has stood on another district's square or street for SETTLE seconds. The open meadow and
## the long roads between districts keep the music he had, so it can't flap at a border.

const SETTLE := 1.5
## Further than this between two ticks is a jump (a load, a debug teleport): switch at once.
const JUMP := 25.0

## The district whose music is on ("" before the first tick).
var district := ""
## Something else (a festival, say) has the music: districts keep quiet until it is false again.
var held := false:
	set(value):
		if held and not value:
			district = ""
		held = value

var _next := ""
var _waited := 0.0
var _last := Vector2.INF


func tick(world: Node, squares: Dictionary, streets: Array[Dictionary], at: Vector2, delta: float) -> void:
	if held:
		return
	var jumped := district == "" or at.distance_to(_last) > JUMP
	_last = at
	var here := _district_at(squares, streets, at, jumped)
	if here == "" or here == district:
		_waited = 0.0
		return
	_waited = _waited + delta if here == _next else 0.0
	_next = here
	if jumped or _waited >= SETTLE:
		district = here
		_waited = 0.0
		var odd: String = ScreenMusic.data().get("districts", {}).get(here, "")
		ScreenMusic.play_pool(world, ScreenMusic.data().get("district_pool", ""), odd)


## The district of the ground under `at`, "" off every district's ground (with `nearest`, the closest one then).
## Where two meet, the one already playing wins.
func _district_at(squares: Dictionary, streets: Array[Dictionary], at: Vector2, nearest: bool) -> String:
	var best := ""
	var best_d := INF if nearest else 0.0
	for sq: Dictionary in squares.values():
		var name_: String = sq.get("district", "")
		var d := at.distance_to(sq["c"]) - float(sq["r"])
		if name_ == district and d <= 0.0:
			return district
		if name_ != "" and d <= best_d:
			best = name_
			best_d = d
	for st: Dictionary in streets:
		var name_: String = st.get("district", "")
		if name_ == "":
			continue  # a road between districts
		var d := at.distance_to(Geometry2D.get_closest_point_to_segment(at, st["a"], st["b"])) - float(st.get("half", 5.0))
		if name_ == district and d <= 0.0:
			return district
		if d <= best_d:
			best = name_
			best_d = d
	return best
