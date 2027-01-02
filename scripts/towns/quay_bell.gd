class_name QuayBell
extends Node3D
## The bell tower, its bell, and the two ways of enjoying them once he is up there: a seat on the ledge while the evening comes in, and a rope down over the
## roofs to the water (docs/plans/quay-story.md, docs/recipes/quay.md). Ringing it turns the tide. The climb up is QuayClimb's.

const TOP := 20.07           ## its floor, over the ground
const HANGS := Vector3(-0.25, 24.2, 0.75)   ## where the bell swings from, in metres from the tower's foot
const LIP := 2.5             ## and how far under that the middle of it is
const SEAT := Vector3(3.95, 20.12, 0.75)
const HOOK := Vector3(2.15, 22.6, 3.5)
const ROPE_END := Vector3(252.5, 3.9, 176.0)
const SAG := 7.0
const SLIDE := 15.0          ## metres a second
const FOOT := Vector3(-5.3, 0.0, 0.2)   ## the bell rope's end, by the front door, once the quest has hung it back up
const SWINGS := 2.1          ## radians a second of its swing, squared below

signal rang(from_below: bool)
signal let_go_over_water

var town: Node3D
var at: Vector3              ## the tower's foot
var bell: Node3D
var light: BellLight
var bats: BatRibbon
var rope_hung := false:      ## the bell can be rung from the ground
	set(on):
		rope_hung = on
		_cord.visible = on
var rings := 0
var busy := false
var film: Array = []         ## [Transform3D, fov]: where the camera is held, or empty
var riding := false
var _tilt := Vector2.ZERO    ## radians, about z and x
var _spin := Vector2.ZERO
var _cord := MeshInstance3D.new()
var _line := PackedVector3Array()
var _drop := false


func _init(for_town: Node3D, foot: Vector3) -> void:
	town = for_town
	at = foot
	name = "Bell"


func _ready() -> void:
	var kit: PlankHouses = town.get("_houses")
	kit.raise("tower", "slate", at, 0.0)
	bell = kit.stand("great_bell", "ox", at + HANGS)
	kit.wear(bell, BeachThings.shade(Color("d9a441")))
	var body := StaticBody3D.new()
	body.add_to_group("climb")
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	(shape.shape as CylinderShape3D).radius = 0.98
	(shape.shape as CylinderShape3D).height = 3.2
	body.add_child(shape)
	body.position = at + HANGS + Vector3.DOWN * 2.2
	add_child(body)
	var a := at + HOOK
	for i in 41:
		var t := i / 40.0
		_line.append(a.lerp(ROPE_END, t) + Vector3.DOWN * SAG * 4.0 * t * (1.0 - t))
	_rope(_line, 0.05)
	var post := MeshInstance3D.new()
	var mast := CylinderMesh.new()
	mast.top_radius = 0.14
	mast.bottom_radius = 0.2
	mast.height = ROPE_END.y + 0.6
	mast.radial_segments = 8
	post.mesh = mast
	post.material_override = BeachThings.shade(Color("7d6248"))
	post.position = Vector3(ROPE_END.x, mast.height * 0.5 - 0.2, ROPE_END.z)
	add_child(post)
	# the bell's own rope, out through the belfry's floor and down the west side
	var cord := ArrayMesh.new()
	cord.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _tube([at + Vector3(-3.05, 23.6, 0.2), at + Vector3(-3.3, 20.0, 0.2), at + Vector3(-4.9, 9.9, 0.2), at + FOOT + Vector3.UP * 0.7], 0.05))
	_cord.mesh = cord
	_cord.material_override = BeachThings.shade(Color("c9ab74"))
	_cord.visible = false
	add_child(_cord)
	var houses: Array[Vector3] = []
	for h in kit.placed:
		var p: Vector2 = h["c"]
		houses.append(Vector3(p.x, TownGround.LAND + 9.0, p.y))
	light = BellLight.new(town, houses)
	add_child(light)
	bats = BatRibbon.new(at + Vector3(-0.25, 22.0, 0.75), Vector3(0.75, 0.16, 0.9).normalized())
	add_child(bats)


func _rope(points: PackedVector3Array, r: float) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _tube(points, r))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = BeachThings.shade(Color("c9ab74"))
	add_child(mi)


static func _tube(points: PackedVector3Array, r: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var on := (points[i + 1] - points[i]).normalized()
		var side := on.cross(Vector3.UP if absf(on.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := side.cross(on)
		for k in 5:
			var n0 := side * cos(TAU * k / 5.0) + up * sin(TAU * k / 5.0)
			var n1 := side * cos(TAU * (k + 1) / 5.0) + up * sin(TAU * (k + 1) / 5.0)
			for v: Array in [[points[i], n0], [points[i], n1], [points[i + 1], n1], [points[i], n0], [points[i + 1], n1], [points[i + 1], n0]]:
				st.set_normal(v[1])
				st.add_vertex((v[0] as Vector3) + (v[1] as Vector3) * r)
	return st.commit_to_arrays()


func _pip() -> TownWalker:
	return town.get("pip")


## What Talk does where he stands: "bell", "ride", "ledge", "cord" or "".
func near() -> String:
	var p := _pip().position - at
	if rope_hung and p.y < 3.0 and Vector2(p.x - FOOT.x, p.z - FOOT.z).length() < 1.8:
		return "cord"
	if p.y < TOP - 0.8 or p.y > TOP + 2.0:
		return ""
	if p.x > 2.3:
		return "ledge"
	if Vector2(p.x - HOOK.x, p.z - HOOK.z).length() < 1.35:
		return "ride"
	return "bell" if Vector2(p.x - HANGS.x, p.z - HANGS.z).length() < 1.9 else ""


func swing(way: Vector2, much := 1.0) -> void:
	_spin += way.normalized() * 1.35 * much


func _process(delta: float) -> void:
	if _tilt.length() + _spin.length() < 0.001:
		return
	_spin += (-_tilt * SWINGS * SWINGS - _spin * 0.33) * delta
	_tilt += _spin * delta
	bell.rotation = Vector3(-_tilt.y, 0.0, _tilt.x)


## He puts his head to it. `big`: seen from outside, all of it.
func headbutt(big := false) -> void:
	if busy:
		return
	busy = true
	var pip := _pip()
	var to := (at + HANGS - pip.position) * Vector3(1, 0, 1)
	var way := to.normalized()
	pip.look.rotation.y = atan2(way.x, way.z)
	var back := clampf(1.75 - to.length(), 0.0, 0.7)
	var go := create_tween()
	go.tween_property(pip.look, "position", -way * back, 0.28).set_trans(Tween.TRANS_SINE)
	go.parallel().tween_property(pip.look, "rotation:x", -0.35, 0.28)
	go.tween_property(pip.look, "position", way * (to.length() - 1.2), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	go.parallel().tween_property(pip.look, "rotation:x", 0.75, 0.11)
	await go.finished
	if not is_inside_tree():
		return
	strike(Vector2(way.x, way.z))
	Feel.rumble(&"fart", 0.9)
	var off := create_tween()
	off.tween_property(pip.look, "position", Vector3.ZERO, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	off.parallel().tween_property(pip.look, "rotation:x", 0.0, 0.3)
	off.tween_property(pip.look, "rotation:z", 0.16, 0.09)   # his whole head hums
	for i in 6:
		off.tween_property(pip.look, "rotation:z", (0.14 - i * 0.02) * (-1.0 if i % 2 == 0 else 1.0), 0.07)
	off.tween_property(pip.look, "rotation:z", 0.0, 0.07)
	rang.emit(false)
	if big:
		await get_tree().create_timer(0.9).timeout
		await watch_it_go()
	else:
		await get_tree().create_timer(0.9).timeout
	busy = false


## By the rope, from the ground.
func pull() -> void:
	if busy:
		return
	busy = true
	var pip := _pip()
	pip.look.rotation.y = atan2(1.0, 0.0)
	var go := create_tween()
	go.tween_property(pip.look, "position:y", 0.9, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	go.tween_property(pip.look, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.5).timeout
	strike(Vector2(1, 0.4))
	rang.emit(true)
	await get_tree().create_timer(0.6).timeout
	busy = false


func strike(way: Vector2) -> void:
	rings += 1
	swing(way)
	light.ring(at + HANGS + Vector3.DOWN * LIP)
	var sounds := town.get("sounds") as PlaceSounds
	if sounds != null:
		sounds.call_out("tide_bell", at + HANGS, 2.0)
		sounds.call_out("res://assets/audio/pokes/gong.ogg", _pip().position, -14.0, 0.6)


## Out over the roofs for a few seconds, to see the light run and the sea go.
func watch_it_go(secs := 6.0) -> void:
	var eye := at + Vector3(-30, 36, 22)
	var to := at + Vector3(44, -6, 26)
	var t := 0.0
	while t < secs and is_inside_tree():
		t += get_process_delta_time()
		var on := smoothstep(0.0, 1.0, t / secs)
		film = [Transform3D(Basis.IDENTITY, eye.lerp(eye + Vector3(16, -6, 14), on)).looking_at(to, Vector3.UP), 58.0]
		await get_tree().process_frame
	film = []


# --- The rope down ------------------------------------------------------------------------------------------------------------------------

func point(t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (_line.size() - 1)
	var i := mini(int(f), _line.size() - 2)
	return _line[i].lerp(_line[i + 1], f - i)


## Hand over the rope and off. Talk lets go; the end of it puts him down in the street.
func ride() -> void:
	if riding:
		return
	riding = true
	_drop = false
	var pip := _pip()
	var long := _line[0].distance_to(_line[-1])
	var anim: AnimationPlayer = town.get("_anim")
	var bones := pip.look.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var paw := bones.find_bone("hand.L")
	var held := 1.2                       # from his feet up to the rope, until his paw is up there
	var hop := create_tween()
	hop.tween_property(pip, "position", point(0.0) + Vector3.DOWN * held, 0.35).set_trans(Tween.TRANS_BACK)
	anim.speed_scale = 1.0
	anim.play(PipLoops.HANG)
	town.set("_gait", "pip_hang")
	await hop.finished
	var t := 0.0
	var pace := 3.0
	var sounds := town.get("sounds") as PlaceSounds
	if sounds != null:
		sounds.call_out("res://assets/audio/pokes/slide_up.ogg", pip.position, -8.0, 0.8)
	var was := pip.position
	while t < 1.0 and not _drop and is_inside_tree():
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		pace = move_toward(pace, SLIDE if t < 0.86 else 5.0, delta * (7.0 if t < 0.86 else 14.0))
		t = minf(1.0, t + pace * delta / long)
		was = pip.position
		held = lerpf(held, (bones.global_transform * bones.get_bone_global_pose(paw).origin).y - pip.global_position.y, minf(1.0, delta * 6.0))
		pip.position = point(t) + Vector3.DOWN * held
		var on := (pip.position - was).normalized()
		pip.look.rotation = Vector3(-0.35 * pace / SLIDE, atan2(on.x, on.z), 0.1 * sin(t * 40.0))
		_from_behind(on, delta, pace / SLIDE)
	if not is_inside_tree():
		return
	var way := (pip.position - was) * Vector3(1, 0, 1)
	pip.look.rotation = Vector3(0, pip.look.rotation.y, 0)
	pip.put(pip.position)
	town.set("_gait", "")
	var wet := false
	var ground: TownGround = town.get("ground")
	for i in 240:                        # down he goes, still going along a bit
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		pip.position += way * maxf(0.0, 1.0 - i / 40.0) * 0.5
		pip.walk(Vector2.ZERO, 0.0, get_physics_process_delta_time())
		if pip.position.y < ground.level - 0.25 and ground.water_at(Vector2(pip.position.x, pip.position.z)) > 0.0:
			wet = true
			break
		if pip.under != null:
			break
	if wet:
		await splash()
	film = []
	riding = false


## Talk, while he's on it.
func drop() -> void:
	_drop = true


func _from_behind(on: Vector3, delta: float, fast: float) -> void:
	var pip := _pip().position
	var side := on.cross(Vector3.UP).normalized()
	var want := Transform3D(Basis.IDENTITY, pip - on * 6.2 + Vector3.UP * 2.6 + side * 2.2).looking_at(pip + on * 9.0 + Vector3.UP * 0.2, Vector3.UP)
	var was: Transform3D = film[0] if film.size() == 2 else (town.get("cam") as Camera3D).transform
	film = [was.interpolate_with(want, minf(1.0, delta * 5.0)), lerpf(46.0, 66.0, fast)]
	town.set("_yaw", atan2(-on.x, -on.z))


## Into the water where he is, and out of it on the nearest dry ground.
func splash() -> void:
	var pip := _pip()
	var p := Vector2(pip.position.x, pip.position.z)
	var tracks: TownTracks = town.get("tracks")
	var ground: TownGround = town.get("ground")
	if tracks != null:
		tracks.splash(p, 1.6)
	var drops := CPUParticles3D.new()
	drops.emitting = false
	drops.one_shot = true
	drops.amount = 46
	drops.lifetime = 0.9
	drops.explosiveness = 0.95
	drops.direction = Vector3.UP
	drops.spread = 32.0
	drops.initial_velocity_min = 3.5
	drops.initial_velocity_max = 8.0
	drops.gravity = Vector3.DOWN * 14.0
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	ball.radial_segments = 6
	ball.rings = 3
	drops.mesh = ball
	drops.material_override = BeachThings.glow(Color("dff3ee"))
	add_child(drops)
	drops.position = Vector3(p.x, ground.level, p.y)
	drops.emitting = true
	drops.finished.connect(drops.queue_free)
	var sounds := town.get("sounds") as PlaceSounds
	if sounds != null:
		sounds.call_out("res://assets/audio/pip/move_splash_2.ogg", drops.position, 4.0, 0.7)
	pip.look.visible = false
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree():
		return
	pip.look.visible = true
	let_go_over_water.emit()
	town.call("_ashore")
