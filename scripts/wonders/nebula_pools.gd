class_name NebulaPools
extends Node3D
## A Tidesend town's nebula pools (docs/recipes/nebula-pools.md): one for each shape on the map's "nebula" layer, and the paint on Pip's feet when he
## has been in one. They glow by night and glint by day, as the town's own light goes (TownDusk).

const PLOPS: Array[AudioStream] = [preload("res://assets/audio/pip/move_splash_1.ogg"), preload("res://assets/audio/pip/move_splash_2.ogg"), preload("res://assets/audio/pip/move_splash_3.ogg")]
const JUMPED := 0.7           ## a splash at least this hard is heard

var pools: Array[NebulaPool] = []
var feet: NebulaFeet
var _town: Node3D
var _ground: TownGround
var _night := -1.0
var _last := Vector2.INF
var _sound := AudioStreamPlayer3D.new()

func _init(town: Node3D) -> void:
	name = "NebulaPools"
	_town = town
	_ground = town.get("ground")


## The slow part, which the town does out of the way when it is built next door.
func prepare() -> void:
	for q in _ground.nebulas:
		var mid: Vector2 = q["mid"]
		var p := NebulaPool.make(q["reach"], func(at: Vector2) -> float: return inside(q["line"], at + mid))
		p.position = Vector3(mid.x, q["y"], mid.y)
		pools.append(p)


func _ready() -> void:
	for p in pools:
		add_child(p)
	_sound.bus = GameSettings.bus("Effects")
	_sound.unit_size = 5.0
	_sound.max_distance = 22.0
	_sound.volume_db = -12.0
	add_child(_sound)
	feet = NebulaFeet.on((_town.get("pip") as TownWalker).look.get_child(0) as Node3D, self)
	feet.height = func(at: Vector2) -> float:
		var here := _town.to_local(Vector3(at.x, 0.0, at.y))
		return _town.to_global(Vector3(0.0, _ground.stand(Vector2(here.x, here.z), (_town.get("pip") as Node3D).position.y + 0.3), 0.0)).y
	feet.in_pool = func(at: Vector2) -> bool:
		var here := _town.to_local(Vector3(at.x, 0.0, at.y))
		return _ground.nebula_at(Vector2(here.x, here.z)) > 0.0


## Metres inside a drawn edge; negative outside it.
static func inside(line: PackedVector2Array, at: Vector2) -> float:
	var near := INF
	for i in line.size():
		near = minf(near, at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[(i + 1) % line.size()])))
	return sqrt(near) * (1.0 if Geometry2D.is_point_in_polygon(at, line) else -1.0)


## The pool at `at`, in the town's own metres, or null.
func at_spot(at: Vector2) -> NebulaPool:
	for i in pools.size():
		if inside(_ground.nebulas[i]["line"], at) > 0.0:
			return pools[i]
	return null


## Somebody has landed in it there.
func splash(at: Vector2, hard := 1.0) -> void:
	var p := at_spot(at)
	if p != null:
		var on := _town.to_global(Vector3(at.x, 0.0, at.y))
		p.splash(Vector2(on.x, on.z), hard)
		if hard >= JUMPED and not (_sound.playing and _sound.get_playback_position() < 0.12):   # somebody jumped: wading has its steps
			_sound.position = Vector3(at.x, p.position.y, at.y)
			_sound.stream = PLOPS.pick_random()
			_sound.pitch_scale = randf_range(1.0, 1.25) / maxf(hard, 0.8)
			_sound.play()


func _process(_delta: float) -> void:
	var dusk := TownDusk.found(_town)
	var n := 0.0 if dusk == null else clampf(float(dusk._now["stars"]), 0.0, 1.0)
	if n != _night:
		_night = n
		for p in pools:
			p.set_night(n, TownEffects.sun_way)
		feet.set_night(n, TownEffects.sun_way)
	var pip := _town.get("pip") as TownWalker
	var at := Vector2(pip.position.x, pip.position.z)
	var deep := _ground.nebula_at(at)
	if deep > 0.1 and pip.position.y < _ground.height(at) + 0.3:
		feet.dip(TownGround.NEBULA_DEEP)
		if _last == Vector2.INF or at.distance_to(_last) > 0.5:
			_last = at
			splash(at, 0.6)
	else:
		_last = Vector2.INF
