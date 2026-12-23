class_name FireflyCompanion
extends Node3D
## Firefly at Pip's shoulder in the 3D districts (THE-279), once she has joined him: a bright light as he walks, the
## orange beetle whenever she is in the talk (Firefly3D). Near a minigame she hosts herself (the pond's lullaby) she
## flies ahead to its spot and waits there in person. She keeps out of the way while a big scene has a Firefly of its own.
## As they walk she and Pip chat (RoadChat).

## Her size here against the marsh's.
const SIZE := 1.1
## How near Pip comes to her own minigame before she goes over to it, in metres.
const HOST_NEAR := 13.0
## Her light while Pip talks to somebody and she has no line: she listens, and lets them be seen.
const GLOW_ASIDE := 0.34

var _host: Node3D
var _her := Firefly3D.new()
var _spots: Array[Dictionary] = []
var _t := 0.0
var _aside := false
var chat := RoadChat.new()
var errand := Vector3.INF   ## somewhere the game wants her for a moment, instead of at his shoulder


static func attach(host: Node3D) -> FireflyCompanion:
	var c := FireflyCompanion.new()
	c.name = "FireflyCompanion"
	c._host = host
	host.add_child(c)
	return c


## Whether Firefly herself stands at this minigame spot, so nobody else is needed there.
static func hosts(spot: Dictionary) -> bool:
	return String(spot.get("creature", "")) == "firefly_real" and GameState.get_flag(FireflyFollower.FLAG)


func _ready() -> void:
	_her.scale = Vector3.ONE * SIZE
	_her.visible = false
	add_child(_her)
	add_child(chat)
	chat.setup(_host, _her)
	for sp: Dictionary in MinigameSpots.spots():
		if String(sp.get("creature", "")) == "firefly_real" and sp.has("lantern_market"):
			_spots.append({"at": Vector2(sp["lantern_market"][0], sp["lantern_market"][1]), "spot": sp})


func _pip() -> Node3D:
	return _host.get("_pip") as Node3D


## Her place beside him: over his left shoulder, as the camera sees it, so she is never behind his head.
func _shoulder() -> Vector3:
	var pip := _pip()
	var cam := get_viewport().get_camera_3d()
	var side := cam.global_basis.x if cam != null else Vector3.RIGHT
	side = Vector3(side.x, 0.0, side.z).normalized()
	# When somebody else has Pip's ear she keeps to the side he has his back to, and out of the light between them.
	if _aside and side.dot(Vector3(sin(pip.global_rotation.y), 0.0, cos(pip.global_rotation.y))) < 0.0:
		side = -side
	return pip.global_position - side * (1.15 if _aside else 0.95) + Vector3(sin(_t * 1.7) * 0.12, 1.75 + sin(_t * 2.6) * 0.12, cos(_t * 1.3) * 0.1)


func _elsewhere() -> bool:
	if not GameState.get_flag(FireflyFollower.FLAG) or bool(_host.get("_interior_open")):
		return true
	if _host.get_node_or_null(^"Firefly") != null:
		return true  # the first look over the roofs has her
	var story := _host.get("_story") as Story3D
	if story == null or story.cinema == null:
		return false
	return story.cinema.dream != null or story.cinema.cast_position("firefly") != Vector3.INF


func _process(delta: float) -> void:
	_t += delta
	var pip := _pip()
	if pip == null:
		return
	var shown := not _elsewhere()
	var story := _host.get("_story") as Story3D
	_aside = story != null and story.busy and not Firefly3D.on_stage(get_tree())
	_her.glow = move_toward(_her.glow, GLOW_ASIDE if _aside else FireflyFollower.GLOW_REST, delta * 0.8)
	var target := _shoulder()
	var hosting := false
	for s in _spots:
		var at: Vector2 = s["at"]
		if MinigameSpots.is_open(s["spot"]) and at.distance_to(Vector2(pip.global_position.x, pip.global_position.z)) < HOST_NEAR:
			hosting = true
			target = Vector3(at.x, float(_host.call("_ground_y", at.x, at.y)) + 1.0 + sin(_t * 2.6) * 0.1, at.y)
	if errand != Vector3.INF:
		target = errand
	if shown and not _her.visible:
		_her.jump_to(target)
		_her.settle()
	_her.visible = shown
	chat.tick(delta, shown and not hosting and bool(_host.call("free_to_chat")), bool(_host.call("someone_speaks")), String(_host.call("place_name")))
	if not shown:
		return
	_her.stay = hosting and _her.global_position.distance_to(target) < 1.2
	if pip.global_position.distance_to(_her.global_position) > 30.0:
		_her.jump_to(target)  # he has been taken somewhere else
	_her.fly_to(target, delta, 3.5 if hosting else 7.0)
