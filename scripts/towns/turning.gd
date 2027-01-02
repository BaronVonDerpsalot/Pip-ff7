class_name Turning
extends Node3D
## Whatever goes round, and whatever rides a rope (THE-486): waterwheels, cogs, and iron buckets that go over the roofs from one tower to the next and never
## stop. It moves nodes, so keep it to a few dozen.

var town: Node3D
var _round: Array[Dictionary] = []      ## {node, basis, axis, speed}
var _riders: Array[Node3D] = []
var _rope := Curve3D.new()
var _pace := 2.4
var _gone := 0.0
var _clock := 0.0


func _init(for_town: Node3D) -> void:
	town = for_town
	name = "Turning"


## Turns `node` about `axis`, in its own metres, by `speed` radians a second.
func wheel(node: Node3D, axis: Vector3, speed: float) -> void:
	_round.append({"node": node, "basis": node.basis, "axis": axis, "speed": speed})


## A rope round `posts` and back to the first, sagging between, with `riders` on it at equal distances.
func ride(posts: Array[Vector3], riders: Array[Node3D], paint: Material, sag := 0.02) -> void:
	_riders = riders
	_rope.bake_interval = 1.0
	for i in posts.size() + 1:
		var a := posts[i % posts.size()]
		_rope.add_point(a)
		if i < posts.size():
			var b := posts[(i + 1) % posts.size()]
			for k: float in [0.25, 0.5, 0.75]:
				_rope.add_point(a.lerp(b, k) - Vector3.UP * a.distance_to(b) * sag * 4.0 * k * (1.0 - k) * 2.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := _rope.get_baked_points()
	for i in pts.size() - 1:
		var d := (pts[i + 1] - pts[i]).normalized()
		var s := d.cross(Vector3.UP).normalized() * 0.05
		var u := s.cross(d)
		for side: Array in [[s, u], [u, -s], [-s, -u], [-u, s]]:
			for v: Vector3 in [pts[i] + side[0], pts[i + 1] + side[0], pts[i + 1] + side[1], pts[i] + side[0], pts[i + 1] + side[1], pts[i] + side[1]]:
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	tick(0.0)


func tick(delta: float) -> void:
	_clock += delta
	for w in _round:
		(w["node"] as Node3D).basis = (w["basis"] as Basis) * Basis(w["axis"], fposmod(_clock * float(w["speed"]), TAU))
	if _riders.is_empty():
		return
	var long := _rope.get_baked_length()
	_gone = fposmod(_gone + delta * _pace, long)
	for i in _riders.size():
		var s := fposmod(_gone + long * i / _riders.size(), long)
		var at := _rope.sample_baked(s)
		var ahead := _rope.sample_baked(fposmod(s + 0.6, long)) - at
		_riders[i].position = at
		_riders[i].rotation = Vector3(0.09 * sin(_clock * 1.3 + i * 2.0), atan2(ahead.x, ahead.z), 0.06 * sin(_clock * 0.9 + i))
