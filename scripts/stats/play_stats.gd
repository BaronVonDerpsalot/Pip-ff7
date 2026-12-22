class_name PlayStats
extends Node
## Christine's stats page: what Pip has really done this run. Counts live in GameState.flags, so they go into
## her save with everything else. A child of GameMenu (the PauseMenu autoload), it watches whatever scene is
## playing instead of being called by it: painted Pips say `farted`, the 3D districts count `farts_let`, ice
## creams are the mushroom snake's score, and the pond is Pip's feet going under the water line.
## Hellos aren't counted here: every conversation already counts `talked` on the villager.

const FARTS := "stat_farts"
const ICE_CREAMS := "stat_icecreams"
const PONDS := "stat_ponds"
## district_3d.gd's LAKE_LEVEL, the height of every pond and lake surface.
const WATER_Y := -0.55
## Pip has to come this far back out before the next walk in counts.
const DRY_MARGIN := 0.12

var _scene_id := 0
var _farts_seen := 0
var _score_seen := 0
var _wet := false
var _pip_heard: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


static func count(stat: String) -> int:
	return int(GameState.get_flag(stat, 0))


static func add(stat: String, n := 1) -> void:
	GameState.set_flag(stat, count(stat) + n)


## Conversations had, with villagers and the odd stone.
static func hellos() -> int:
	var total := 0
	for id: String in GameState.npcs:
		total += int(GameState.get_npc_flag(id, "talked", 0))
	return total


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or ScreenChanger.busy:
		return
	var fresh := scene.get_instance_id() != _scene_id
	_scene_id = scene.get_instance_id()
	if scene is Screen:
		_listen((scene as Screen).pip)
		return
	_watch_farts(scene, fresh)
	_watch_snake(scene, fresh)
	_watch_water(scene, fresh)


func _listen(pip: Node) -> void:
	if pip == null or pip == _pip_heard or not pip.has_signal(&"farted"):
		return
	_pip_heard = pip
	pip.connect(&"farted", func(_at: Vector2) -> void: add(FARTS))


func _watch_farts(scene: Node, fresh: bool) -> void:
	var now: Variant = scene.get("farts_let")
	if now == null:
		return
	if not fresh and int(now) > _farts_seen:
		add(FARTS, int(now) - _farts_seen)
	_farts_seen = int(now)


func _watch_snake(scene: Node, fresh: bool) -> void:
	var script := scene.get_script() as Script
	if script == null or script.resource_path.get_file() != "mushroom_snake.gd":
		return
	var score := int(scene.get("_score"))
	if fresh or score < _score_seen:  # a new game starts the score again
		_score_seen = 0
	if score > _score_seen:
		add(ICE_CREAMS, score - _score_seen)
	_score_seen = score


func _watch_water(scene: Node, fresh: bool) -> void:
	var terrain: Variant = scene.get("_terrain")
	var pip: Variant = scene.get("_pip")
	if terrain == null or not pip is Node3D:
		return
	var at := Vector2((pip as Node3D).position.x, (pip as Node3D).position.z)
	var height := INF
	for pond: Dictionary in terrain.ponds:
		if at.distance_to(pond["c"]) < float(pond["r"]) + 12.0:
			height = terrain.height(at)
			break
	if fresh:  # loaded or arrived already paddling: that walk was counted when he took it
		_wet = height < WATER_Y
	elif not _wet and height < WATER_Y:
		_wet = true
		add(PONDS)
	elif _wet and height > WATER_Y + DRY_MARGIN:
		_wet = false
