class_name DressedShapes
## The map board's plain blocks and tubes (`"t": "shape"` in data/districts/*.json) drawn as what they stand for (THE-294).
## The board only says "a block here, this big"; the square says what it is: Toad's Gate is a gate, the Hall Steps are steps.
## A shape in no row here is still drawn plain. The footprint Pip walks round stays the block's own.

const AS := {
	"OC.e1/block": "steps", "CH.a1/block": "steps",
	"OC.b1/block": "crates", "RR.b2/block": "crates",
	"OC.b3/block": "boat",
	"OC.c1/cyl": "pipe",
	"OC.c2/cyl": "horn", "OC.c2/block": "nothing",   # the horn's own foot
	"RR.b1/block": "gate",
	"RR.d1/block": "washing_lane",
	"RR.e1/block": "stalls", "BG.c2/block": "stalls", "CH.f1/block": "kitchen",
	"BG.b2/block": "barrows",
	"BG.d1/block": "washing",
	"CH.b2/block": "stone",
	"CH.d1/cyl": "great_tree",
	"CH.d2/block": "stump", "CH.d2/cyl": "nest",
}
const WOOD := Color("a97a52")
const DARK := Color("6e4c32")
const STONE := Color("a39c8c")
const STONE_B := Color("857e70")
const CLOTH: Array[Color] = [Color("f0e6d2"), Color("8fc0c9"), Color("e0a27a")]


## Draws the shape as its square's thing, and says whether it did. size is wide, deep, high.
static func build(host: Node, square: String, shape: String, size: Vector3, base: Vector3, yaw: float) -> bool:
	var what: String = AS.get("%s/%s" % [square, shape], "")
	if what == "":
		return false
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var w := size.x
	var d := size.y
	var h := size.z
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(square) + int(base.x * 10.0)
	match what:
		"washing_lane":   # its two posts, and all the washing over them: drawn once, with the first
			var middle: Vector2 = host.squares[square]["c"]
			if base.x < middle.x:
				WashingLane.new().stand(host, Vector3(middle.x, base.y, middle.y))
		"steps":
			var n := maxi(2, roundi(h / 0.3))
			for i in n:
				var deep := d * (1.0 - 0.72 * i / (n - 1.0))
				host._box(Vector3(w, h / n, deep), host._mat(1, STONE, STONE_B), base + turn * Vector3(0, h * i / n, (deep - d) / 2.0), yaw)
		"crates":
			_crates(host, w, d, h, base, turn, yaw, rng)
		"stalls":
			_stalls(host, "stall-red.glb", w, base, turn, yaw)
		"kitchen":
			_stalls(host, "stall-green.glb", w, base, turn, yaw)
			host._piece(host.C + "props/murk_pot.glb", base + turn * Vector3(w * 0.5 - 0.4, 0, d * 0.5 + 0.2), yaw, 0.0, 1.1, Color.WHITE, 0.03)
		"barrows":
			for s: float in [-1.0, 1.0]:
				host._piece(host.T + "cart.glb", base + turn * Vector3(s * w * 0.27, 0, s * 0.15), yaw + 90.0 + s * 9.0, d, 0.0, Color.WHITE, 0.03)
		"gate":
			var post := Vector3(0.42, h + 0.5, 0.42)
			for s: float in [-1.0, 1.0]:
				host._box(post, host._mat(7, DARK), base + turn * Vector3(s * (w - post.x) / 2.0, 0, 0), yaw)
				var leaf := (w - post.x * 2.0) / 2.0 - 0.04
				for k in 4:
					var plank := leaf / 4.0
					host._box(Vector3(plank - 0.04, h * (0.8 + 0.05 * k), 0.12), host._mat(7, WOOD),
							base + turn * Vector3(s * (leaf - plank * (k + 0.5) + 0.03), 0.12, 0), yaw)
				for y: float in [0.22, 0.62]:
					host._box(Vector3(leaf, 0.18, 0.24), host._mat(7, DARK), base + turn * Vector3(s * (leaf / 2.0 + 0.03), h * y, 0), yaw)
			host._box(Vector3(w + 0.5, 0.34, 0.5), host._mat(7, DARK), base + Vector3(0, h + 0.5, 0), yaw)
		"washing":
			for s: float in [-1.0, 1.0]:
				host._box(Vector3(0.14, h + 0.2, 0.14), host._mat(7, DARK), base + turn * Vector3(s * w / 2.0, 0, 0), yaw)
			for y: float in [0.3, h]:
				host._box(Vector3(w, 0.1, 0.1), host._mat(7, WOOD), base + Vector3(0, y, 0), yaw)
			for k in 3:
				var long := rng.randf_range(0.55, 0.75) * h
				host._box(Vector3(w * 0.27, long, 0.05), host._mat(0, CLOTH[k]), base + turn * Vector3((k - 1) * w * 0.31, h - long, 0), yaw)
		"stone":
			host._shape(host._frustum(w, d * 0.8, w * 0.72, d * 0.5, h * 0.86), host._mat(1, STONE, STONE_B), base, yaw)
			host._shape(host._frustum(w * 0.72, d * 0.5, w * 0.34, d * 0.34, h * 0.14), host._mat(1, STONE, STONE_B), base + Vector3(0, h * 0.86, 0), yaw)
		"pipe":
			_pipe(host, w, h * (1.0 - 0.09 * (absi(roundi(base.x)) % 5)), base, yaw)
		"horn":
			_horn(host, w, h, base, yaw)
		"boat":
			_boat(host, w, d, h, base, turn, yaw)
		"great_tree":
			_great_tree(host, w, h, base, rng)
		"stump":
			host._shape(_tube(w * 0.42, w * 0.5, h, 14), host._mat(7, Color("7a5c40")), base + Vector3(0, h / 2.0, 0), yaw)
			host._shape(_tube(w * 0.37, w * 0.37, 0.06, 14), host._mat(7, Color("d2ac78")), base + Vector3(0, h + 0.02, 0), yaw, null, false)
			for k in 5:
				var a := TAU * k / 5.0 + 0.4
				host._box(Vector3(0.8, 0.5, 1.5), host._mat(7, Color("7a5c40")), base + Vector3(sin(a), 0, cos(a)) * w * 0.5, rad_to_deg(a))
		"nest":
			for k in 3:
				var ring := TorusMesh.new()
				ring.inner_radius = w * (0.34 + 0.05 * k)
				ring.outer_radius = w * (0.62 + 0.07 * k)
				ring.rings = 14
				ring.ring_segments = 6
				host._shape(ring, host._mat(7, Color("8a6a42") if k % 2 == 0 else Color("a8854f")), base + Vector3(0, 0.25 + 0.32 * k, 0), yaw + 25.0 * k)
	return true


## A tube with its middle at the origin.
static func _tube(top: float, bottom: float, h: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return m


## Crates and barrels stacked over the block's footprint, highest in the middle.
static func _crates(host: Node, w: float, d: float, h: float, base: Vector3, turn: Basis, yaw: float, rng: RandomNumberGenerator) -> void:
	var nx := maxi(1, int(w / 0.98))
	var nz := maxi(1, int(d / 0.98))
	for ix in nx:
		for iz in nz:
			var at := turn * Vector3((ix - (nx - 1) / 2.0) * w / nx, 0, (iz - (nz - 1) / 2.0) * d / nz)
			var high := maxi(1, roundi(h / 0.8) - (rng.randi() % 2 if ix > 0 and ix < nx - 1 else 1 + rng.randi() % 2))
			for k in high:
				if k == high - 1 and rng.randf() < 0.35:
					host._cyl(0.78, 0.9, host._mat(7, Color("8a6240")), base + at + Vector3(0, k * 0.8, 0), null, true, 12)
				else:
					host._box(Vector3(0.88, 0.8, 0.88), host._mat(7, Color("b48f58")), base + at + Vector3(0, k * 0.8, 0), yaw + rng.randf_range(-7.0, 7.0))


## Market stalls side by side along the block, their counters to its front (the model's counter runs along its depth).
static func _stalls(host: Node, model: String, w: float, base: Vector3, turn: Basis, yaw: float) -> void:
	for s: float in [-1.0, 1.0]:
		host._piece(host.T + model, base + turn * Vector3(s * w * 0.25, 0, 0), yaw + 90.0, w * 0.48, 0.0, Color.WHITE, 0.03)


## An organ pipe standing in the hill: a foot, a mouth, the long body and its bands.
static func _pipe(host: Node, w: float, h: float, base: Vector3, yaw: float) -> void:
	var tin: Material = host._mat(1, Color("b7a884"), Color("94835f"))
	var band: Material = host._mat(7, DARK)
	host._shape(_tube(w * 0.42, w * 0.2, 1.3, 14), tin, base + Vector3(0, 0.65, 0), yaw)
	host._shape(_tube(w * 0.46, w * 0.42, h - 1.3, 14), tin, base + Vector3(0, 1.3 + (h - 1.3) / 2.0, 0), yaw)
	host._box(Vector3(w * 0.5, 0.42, w * 0.2), host._mat(0, Color("2c2420")), base + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 1.5, w * 0.36), yaw, null, false)
	for y: float in [1.3, h * 0.55, h - 0.25]:
		host._cyl(w * 1.02, 0.2, band, base + Vector3(0, y, 0), null, true, 14)


## The Listening Horn: a great ear trumpet on a stone foot, tipped to the sky.
static func _horn(host: Node, w: float, h: float, base: Vector3, yaw: float) -> void:
	host._cyl(w * 0.62, 0.9, host._mat(1, STONE, STONE_B), base, null, true, 12)
	var holder := Node3D.new()
	holder.position = base + Vector3(0, 0.8, 0)
	holder.rotation_degrees = Vector3(28.0, yaw, 0.0)
	host.add_child(holder)
	var brass: Material = host._mat(7, Color("c79a4b"))
	var y := 0.0
	for part: Array in [[0.16, 0.10, 0.34], [0.24, 0.16, 0.26], [0.36, 0.24, 0.18], [0.54, 0.36, 0.10]]:
		var tall: float = h * float(part[2])
		host._shape(_tube(w * float(part[0]), w * float(part[1]), tall, 18), brass, Vector3(0, y + tall / 2.0, 0), 0.0, holder)
		y += tall
	host._shape(_tube(w * 0.48, w * 0.48, 0.04, 18), host._mat(0, Color("3a2a1e")), Vector3(0, y + 0.01, 0), 0.0, holder, false)


## A rowing boat turned over on the bank.
static func _boat(host: Node, w: float, d: float, h: float, base: Vector3, turn: Basis, yaw: float) -> void:
	var hull := SphereMesh.new()
	hull.is_hemisphere = true
	hull.radius = 0.5
	hull.height = 0.5
	hull.radial_segments = 18
	hull.rings = 5
	var mi: MeshInstance3D = host._shape(hull, host._mat(7, Color("9a6b45")), base, yaw)
	mi.scale = Vector3(w, h * 1.3, d * 0.85)
	host._box(Vector3(w * 0.7, 0.16, 0.14), host._mat(7, DARK), base + Vector3(0, h * 0.62, 0), yaw)
	for s: float in [-1.0, 1.0]:   # its oars, leant along it
		host._box(Vector3(w * 0.62, 0.08, 0.1), host._mat(7, WOOD), base + turn * Vector3(s * 0.4, 0.02, d * 0.5 + 0.18 + s * 0.12), yaw + s * 4.0)


static func _great_tree(host: Node, w: float, h: float, base: Vector3, rng: RandomNumberGenerator) -> void:
	var bark: Material = host._mat(7, Color("7a5c40"))
	host._shape(_tube(w * 0.34, w * 0.55, h, 12), bark, base + Vector3(0, h / 2.0, 0), 0.0)
	for k in 5:
		var a := TAU * k / 5.0
		host._box(Vector3(0.6, 0.5, 1.4), bark, base + Vector3(sin(a), 0, cos(a)) * w * 0.55, rad_to_deg(a))
	for k in 7:
		var a := TAU * k / 6.0
		var out := 0.0 if k == 6 else 2.5
		var leaf := SphereMesh.new()
		leaf.radius = rng.randf_range(2.1, 2.7) if k < 6 else 3.1
		leaf.height = leaf.radius * 1.7
		leaf.radial_segments = 12
		leaf.rings = 6
		host._shape(leaf, host._mat(0, Color("4f9a4e") if k % 2 == 0 else Color("5fae55")), base + Vector3(sin(a) * out, h - 0.6 + (2.0 if k == 6 else rng.randf_range(-0.7, 0.7)), cos(a) * out), 0.0)
