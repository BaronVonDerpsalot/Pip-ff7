class_name LanternTree
extends Landmark
## The Lantern Market's landmark: an old bare tree in the Market Square with a paper lantern on every twig that will hold one.
## They light when the village's windows do (NightLook), and go out with the lamps in the finale. No real lights.

const LANTERN := preload("res://scripts/landmarks/lantern.gdshader")
const BARK := Color("7a5a40")
const PAPER: Array[Color] = [Color("e8503a"), Color("f2b23c"), Color("f2b23c"), Color("f7ead0"), Color("2f9aa4"), Color("ee8a4a")]
const LOWEST := 2.7            ## nothing hangs lower: people walk under it
const LIGHTING_UP := 4.0

var _glow := 0.0


func solids() -> Array[Vector3]:
	return [Vector3(0, 0, 1.15)]


func _make() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var fork := Vector3(0.25, 3.4, 0.1)
	_limb(BARK, Vector3.ZERO, Vector3(-0.12, 1.8, 0.0), 0.72, 0.5, 11)
	_limb(BARK, Vector3(-0.12, 1.7, 0.0), fork, 0.51, 0.42, 11)
	for i in 6:   # roots
		var a := TAU * i / 6.0 + 0.3
		var way := Vector3(cos(a), 0, sin(a))
		_limb(BARK, way * 0.3 + Vector3.UP * 0.55, way * 1.25 - Vector3.UP * 0.1, 0.3, 0.12, 6)
	_ball(BARK, 0.46, fork)
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf_range(-0.2, 0.2)
		var way := Vector3(cos(a), 0, sin(a))
		var high := 1.0 if i % 2 == 0 else 0.55
		var elbow := fork + way * rng.randf_range(1.0, 1.5) + Vector3.UP * (1.0 + 1.5 * high)
		var tip := elbow + way * rng.randf_range(1.4, 2.1) + Vector3.UP * (0.3 + 1.3 * high)
		_limb(BARK, fork - Vector3.UP * 0.1, elbow, 0.27, 0.17)
		_ball(BARK, 0.17, elbow)
		_limb(BARK, elbow, tip, 0.17, 0.07)
		_twigs(elbow, tip, 4, rng)
		for side: float in [-1.0, 1.0]:
			var off := way.rotated(Vector3.UP, side * 0.75)
			var from := elbow.lerp(tip, 0.25 if side < 0.0 else 0.5)
			var end := from + off * rng.randf_range(1.2, 1.8) + Vector3.UP * rng.randf_range(0.2, 0.9)
			_limb(BARK, from, end, 0.1, 0.05, 6)
			_twigs(from, end, 3, rng)


## Lanterns along a branch, the biggest at its end.
func _twigs(a: Vector3, b: Vector3, n: int, rng: RandomNumberGenerator) -> void:
	for i in n:
		var at := a.lerp(b, (i + 1.0) / n)
		var size := rng.randf_range(0.62, 0.8) * (1.25 if i == n - 1 else 1.0)
		if at.y - size * 1.7 < LOWEST:
			continue
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
		_put(0, at, turn.x, turn.y, turn.z, PAPER[rng.randi() % PAPER.size()], 1.0, 1.0, rng.randf(), 0.0)


## One lantern a metre across, hung from the origin by its string. Its paper has alpha 1, its caps and string 0.
func _card_mesh() -> Mesh:
	var dark := Color(0.3, 0.2, 0.16, 0.0)
	var paper := Color(1.0, 1.0, 1.0, 1.0)
	_tube(dark, 0.02, 0.02, 0.5, Vector3(0, -0.5, 0), 4)
	_tube(dark, 0.24, 0.2, 0.1, Vector3(0, -0.58, 0), 10)
	_tube(paper, 0.46, 0.24, 0.24, Vector3(0, -0.82, 0), 10)
	_tube(paper, 0.46, 0.46, 0.24, Vector3(0, -1.06, 0), 10)
	_tube(paper, 0.24, 0.46, 0.24, Vector3(0, -1.3, 0), 10)
	_tube(dark, 0.2, 0.24, 0.08, Vector3(0, -1.38, 0), 10)
	_tube(dark, 0.05, 0.03, 0.3, Vector3(0, -1.68, 0), 5)
	return _mesh()


func _card_shader() -> Shader:
	return LANTERN


func _process(delta: float) -> void:
	super(delta)
	var dark: bool = NightLook.DARK.has(_host.light_now()) and not _host._story.cinema.get("_dark")
	_glow = move_toward(_glow, 1.0, delta / LIGHTING_UP) if dark else 0.0
	_tell(&"glow", _glow)
