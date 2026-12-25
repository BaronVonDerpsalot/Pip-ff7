class_name MarshView3D
extends Node
## Shows one of the Prologue's painted marsh screens as a real 3D place in the overworld's look (THE-241).
##
## The painted Screen stays exactly as it is underneath and goes on running everything: Pip's walk area, the story
## scenes, the villagers, the minigame hosts, the exits and the saves. This node hides the painting and, every frame,
## puts the same Pip and the same villagers (their own live models, lifted out of their little viewports) where their
## painting pixels say, in a MarshLand3D seen by a camera that follows Pip. A cutscene's camera steps steer it too.
## So nothing in lines/, in a save or in the route changes with the switch, and it can be flipped at any time.
##
## The switch: `marsh_3d` in release.json is the default, and the debug menu's "Marsh in 3D" overrides it on this machine
## (ViewPrefs.marsh_3d). Recipe: docs/recipes/marsh-3d.md.

## Metres a second on the pad, close to the overworld's.
const WALK := 4.6
const RUN := 8.6
const CREEP := 1.8
const PIP_TALL := 1.5
const LOG_TALL := 0.44
## Pip's height in the live viewports' units (Villager.PIP_UNITS): what scales the lifted models to metres.
const UNIT := PIP_TALL / Villager.PIP_UNITS
## Where the chase camera sits from Pip and what it looks at: a little lower than the 3D arrival's, for the big sky.
const CHASE_FROM := Vector3(0.0, 4.0, 8.8)
const CHASE_AT := Vector3(0.0, 1.85, -4.0)
## The same from ahead of him, looking back (`view ahead`).
const AHEAD_FROM := Vector3(1.3, 2.3, -5.6)
const PRINT := preload("res://scripts/marsh_footprint.gdshader")

var screen: Screen
var land: MarshLand3D
var camera: Camera3D
## Each character on the screen -> the Node3D that stands for them here.
var _people := {}
## Each other thing on the screen (a prop, a glow, a footprint) -> its stand-in.
var _things := {}
var _was := Vector2.ZERO
var _look := Vector3.ZERO
var _lift := 0.0
var _close := 0.0
var _firefly: Firefly3D
var _firefly_ahead := false
var _tilt: TiltShift3D
## Mistle in the air: her wings, how high she hangs, and how lit she was a frame ago.
var _mistle_wings: Array[ShaderMaterial] = []
var _aloft := 0.7
var _mistle_lit := 1.0
## Which side the camera looks from: the usual south, or ahead of Pip looking back (the cutscene step `view ahead`).
var _ahead := false
var _halo_tex: GradientTexture2D
var _grass: GrassStir   ## the reeds that lean and lie down (THE-323)
## Who the tilt-shift blur keeps sharp (TiltShift3D reads this).
var _pip: Node3D:
	get:
		var runner := screen.get_node_or_null(^"World/Squirrel") if _ahead and _close > 0.5 else null
		return _people.get(runner if runner != null else screen.pip) as Node3D


static func covers(on: Screen) -> bool:
	return MarshLand3D.PLACES.has(on.scene_file_path.get_file().get_basename())


## Called by the Screen as it loads. Does nothing on other screens, or with the switch off.
static func attach(on: Screen) -> void:
	if not covers(on):
		return
	if not ViewPrefs.marsh_3d():
		_back_on_the_path.call_deferred(on)
		return
	var view := MarshView3D.new()
	view.name = "MarshView3D"
	view.screen = on
	on.add_child(view)


## A save made in 3D can have Pip a step off the painted path, where the painted screen wouldn't let him move at all:
## puts him on the nearest bit of path.
static func _back_on_the_path(on: Screen) -> void:
	if not is_instance_valid(on) or on.in_walk_area(on.pip.position):
		return
	for ring in range(1, 90):
		for i in 24:
			var at := on.pip.position + Vector2.from_angle(TAU * i / 24.0) * ring * 8.0
			if on.is_walkable(at):
				on.pip.position = at
				return


## Flips the switch on this machine and, on a marsh screen, shows it again the other way with Pip where he stands.
static func choose(on: bool, tree: SceneTree) -> void:
	ViewPrefs.set_marsh_3d(on)
	var here := tree.current_scene as Screen
	if here != null and covers(here) and not ScreenChanger.busy and not Cutscene.running:
		SaveGame.hold_place(here)
		ScreenChanger.go(here.scene_file_path, &"")


func _ready() -> void:
	process_physics_priority = 10  # after Pip has taken his step
	process_priority = 10
	land = MarshLand3D.new()
	land.name = "Land"
	land.setup(screen)
	add_child(land)
	_open_up_the_ground()
	_hide_painting()
	screen.child_entered_tree.connect(_on_screen_child)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.far = 320.0
	add_child(camera)
	camera.make_current()
	_tilt = TiltShift3D.attach(self, camera)
	_halo_tex = FireflyFollower.glow_texture()
	screen.pip.farted.connect(_on_farted)
	screen.pip.fart_blast.connect(_on_blast)
	Sfx.loop(self, "marsh_frogs", -8.0)
	_was = screen.pip.position
	_place_bin()
	_place_bubble()
	PlaceSounds.in_prologue(self, SmallWildlife.in_marsh(self))
	_grass = GrassStir.in_marsh(self)
	MarshSteps.give(self, land, func() -> Vector3: return _stand_in(screen.pip).global_position)
	_settle.call_deferred()


## The camera starts where it belongs, once the screen has put Pip where he came in.
func _settle() -> void:
	_was = screen.pip.position
	_sync()
	_aim(1.0)


# --- the painted screen underneath -----------------------------------------------------------------------------

func _hide_painting() -> void:
	for child in screen.get_children():
		_hide(child)
	for id: String in ["Overhead", "ShaderLab"]:
		var node := screen.get_node_or_null(id)
		if node != null:
			node.process_mode = Node.PROCESS_MODE_DISABLED


func _hide(child: Node) -> void:
	if child is CanvasItem and child != screen.walk_area:
		(child as CanvasItem).visible = false


## Things the game adds to the screen later: a word popping up over Pip moves to where he is seen; the rest is part of
## the painting (ambient life, blown reeds) and stays hidden.
func _on_screen_child(child: Node) -> void:
	if not child is Node2D or child is Camera2D:
		return
	if child.get_child_count() == 1 and child.get_child(0) is Label:
		var label := child.get_child(0) as Label
		var over := _on_view(_stand_in(screen.pip).position + Vector3(0.0, PIP_TALL * 1.3, 0.0)) if _people.has(screen.pip) else Vector2(960, 540)
		var painted := screen.pip.global_position - Vector2(300.0, screen.height_at(screen.pip.position.y) * 1.45 + 40.0)
		(child as Node2D).position = over - Vector2(300.0, 80.0) - painted
		label.z_index = 0
		return
	_hide.call_deferred(child)


func _on_view(at: Vector3) -> Vector2:
	return camera.unproject_position(at)


## The painted path is a narrow strip between painted reeds. Here Pip may step off it: the walk area grows by the place's
## `grow` metres each side, less the water, and the way out at each end grows with it.
func _open_up_the_ground() -> void:
	var pip_at := screen.pip.position
	var grow: float = land.place["grow"]
	var poly := PackedVector2Array()
	var lo := INF
	var hi := -INF
	for p in screen.walk_area.polygon:
		var w := land.to_world(p)
		poly.append(w)
		lo = minf(lo, w.y)
		hi = maxf(hi, w.y)
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()  # offset_polygon would take it for a hole
	var band := PackedVector2Array([Vector2(-60, lo), Vector2(60, lo), Vector2(60, hi), Vector2(-60, hi)])
	var best := PackedVector2Array()
	for wide in Geometry2D.offset_polygon(poly, grow, Geometry2D.JOIN_ROUND):
		if Geometry2D.is_polygon_clockwise(wide):
			continue  # a hole
		for piece in Geometry2D.intersect_polygons(wide, band):
			if Geometry2D.is_point_in_polygon(land.to_world(pip_at), piece) or best.is_empty():
				best = piece
	if best.size() < 3:
		push_warning("MarshView3D: couldn't widen the ground; the painted walk area stays.")
		return
	var out := PackedVector2Array()
	for i in best.size():
		var a := best[i]
		var b := best[(i + 1) % best.size()]
		var bits := maxi(1, ceili(a.distance_to(b) / 0.6))
		for k in bits:
			out.append(land.to_px(a.lerp(b, float(k) / bits)))
	var painted := screen.walk_area.polygon
	screen.walk_area.polygon = out
	screen._build_walk_grid()
	_cut_out_water(painted)
	for exit in screen.exits:
		var box := Rect2(land.to_world(exit.polygon[0]), Vector2.ZERO)
		for p in exit.polygon:
			box = box.expand(land.to_world(p))
		box = box.grow_individual(grow + 0.5, 0.0, grow + 0.5, 0.0)
		exit.polygon = PackedVector2Array([land.to_px(box.position), land.to_px(Vector2(box.end.x, box.position.y)),
				land.to_px(box.end), land.to_px(Vector2(box.position.x, box.end.y))])


## Takes the water and the signpost out of the walk grid. What was painted as path stays walkable, bar the odd
## corner that is deep water here.
func _cut_out_water(painted: PackedVector2Array) -> void:
	var grid := screen._walk_grid
	var origin := screen._walk_origin
	var size := grid.get_size()
	const CELL := 6
	for gy in range(0, size.y, CELL):
		for gx in range(0, size.x, CELL):
			var x1 := mini(gx + CELL, size.x) - 1
			var y1 := mini(gy + CELL, size.y) - 1
			if not (grid.get_bit(gx, gy) or grid.get_bit(x1, gy) or grid.get_bit(gx, y1) or grid.get_bit(x1, y1)):
				continue
			var px := Vector2(origin) + Vector2(gx + CELL * 0.5, gy + CELL * 0.5)
			var at := land.to_world(px)
			var deep := land.ground_height(at.x, at.y) < MarshLand3D.WATER_Y - 0.15
			if deep or (land.solid(at.x, at.y) and not Geometry2D.is_point_in_polygon(px, painted)):
				grid.set_bit_rect(Rect2i(gx, gy, x1 - gx + 1, y1 - gy + 1), false)


# --- Pip's step ------------------------------------------------------------------------------------------------

## Pip has just taken his painted step, whose length and slant belong to the painting. When the player is steering, take
## it back and take the same step over this ground instead, so every direction goes where the pad points.
func _physics_process(delta: float) -> void:
	var pip := screen.pip
	var free := not (pip.scripted or pip.talking or pip.farting or pip.rooted or ScreenChanger.busy or Pip.noclip)
	if free and pip.gait != "idle" and pip.can_process() and pip.position.distance_to(_was) < 60.0:
		var pace := RUN if pip.gait == "run" else (CREEP if pip.gait == "creep" else WALK)
		var from := land.to_world(_was)
		pip.position = _was
		pip.shove(land.to_px(from + pip.heading.normalized() * pace * delta) - _was)
	_was = pip.position


# --- showing everybody -----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_sync()
	_aim(1.0 - exp(-5.0 * delta))
	land.show_pip(_stand_in(screen.pip).position)


func _sync() -> void:
	for node in screen.pip.get_parent().get_children():
		if node is Pip or node is Villager:
			_show_person(node as Node2D)
		elif node is FireflyFollower:
			_show_firefly(node as FireflyFollower)
		elif node is MarshBubble:
			_show_bubble(node as MarshBubble)
		elif node is MarshBin:
			_show_bin(node as MarshBin)
		elif node is Sprite2D:
			_show_thing(node as Sprite2D)
	for gone: Variant in _people.keys() + _things.keys():
		if not is_instance_valid(gone):
			var stand: Node3D = _people.get(gone, _things.get(gone))
			stand.queue_free()
			_people.erase(gone)
			_things.erase(gone)


func _stand_in(node: Node2D) -> Node3D:
	return _people.get(node, land)


## Lifts a character's live model out of its viewport the first time, then stands it where the painting has them. Their
## own script goes on animating it: walks, farts, rests, swirling eyes and all.
func _show_person(node: Node2D) -> void:
	if not _people.has(node):
		var holder := Node3D.new()
		holder.name = String(node.name)
		add_child(holder)
		holder.add_child(_shade(0.62 if node is Pip else 0.62 * (node as Villager).height_factor))
		_people[node] = holder
	var stand: Node3D = _people[node]
	var live := node.get_node_or_null(^"Live3D")
	if live != null and live.get(&"viewport") != null:
		var model := live.get(&"_model") as Node3D
		if model != null and model.get_parent() != stand:
			model.reparent(stand, false)
			model.scale *= UNIT
			model.position *= UNIT
			if live is VillagerLive3D:
				(live as VillagerLive3D).model_scale *= UNIT  # an unrigged creature breathes by setting its scale
			(live.get(&"viewport") as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	stand.position = land.spot(node.position)
	var sprite := node.get_node_or_null(^"Sprite") as Node2D
	if sprite != null and node is Villager:
		# A startled hop, and the sway of someone hypnotised.
		stand.position.y += maxf(-sprite.position.y, 0.0) * node.scale.y / screen.height_at(node.position.y) * PIP_TALL
		stand.rotation.z = -sprite.rotation
	if node is Villager:
		var log_ := screen.get_node_or_null(^"World/FrogLog") as Node2D
		if log_ != null:  # the drummer sits on it until he's woken and steps down
			stand.position.y += LOG_TALL * 0.85 * (1.0 - smoothstep(6.0, 70.0, node.position.distance_to(log_.position)))
	if node is MinigameSpot:
		stand.scale = Vector3.ONE * maxf(node.modulate.a, 0.01)   # a late one grows in where the painting's fades in
		_show_title(node as MinigameSpot, stand)
	if node.name == &"Mistle":
		_fly(node as Villager, stand)


## Mistle is never on the ground: she hangs in the air beside the log on buzzing wings, wandering a little. When her light
## fails, so does she: she drops, goes dark, and spits a spark or two.
func _fly(her: Villager, stand: Node3D) -> void:
	var glow := screen.get_node_or_null(^"World/MistleGlow")
	var lit: float = glow.get_meta(&"level", 1.0) if glow != null else 1.0
	if _mistle_wings.is_empty():
		_mistle_wings = _give_wings(stand)
	var delta := get_process_delta_time()
	_aloft = lerpf(_aloft, lerpf(0.5, 0.72, smoothstep(0.1, 0.7, lit)), 1.0 - exp(-delta * 3.0))
	var t := Time.get_ticks_msec() / 1000.0
	var off := Vector3(-0.5 + sin(t * 0.83) * 0.2 + sin(t * 0.37) * 0.12, _aloft + sin(t * 2.1) * 0.06 + sin(t * 1.27) * 0.05, 0.1 + cos(t * 0.61) * 0.16)
	stand.position += off
	stand.rotation.z = -cos(t * 0.83) * 0.07
	var shade := stand.get_node_or_null(^"Shade") as Node3D
	if shade != null:
		shade.position.y = 0.06 - off.y
		shade.scale = Vector3.ONE * 0.75
	var tone := Color(0.70, 0.73, 0.88).lerp(Color(1.08, 1.06, 1.0), lit)
	for mi: MeshInstance3D in stand.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.get_active_material(0) as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter("tint" if mat in _mistle_wings else "base_colour", tone)
	if lit < 0.3 and _mistle_lit > 0.6:
		var sparks := _splash(0.6)
		sparks.amount = 6
		((sparks.mesh as SphereMesh).material as StandardMaterial3D).albedo_color = Color(1.0, 0.95, 0.6)
		sparks.position = stand.position + Vector3(0.0, 0.6, 0.0)
		sparks.finished.connect(sparks.queue_free)
		add_child(sparks)
	_mistle_lit = lit


## Cuts her wings free of her model so that they can beat (BuzzWings). They hang down her back as she was made; in the
## air she holds them out.
func _give_wings(stand: Node3D) -> Array[ShaderMaterial]:
	for mi: MeshInstance3D in stand.find_children("*", "MeshInstance3D", true, false):
		var fill := mi.get_active_material(0) as ShaderMaterial
		if mi.name == &"Shade" or fill == null or not fill.get_shader_parameter("base_tex") is Texture2D:
			continue
		return BuzzWings.give(mi, fill.get_shader_parameter("base_tex"), is_mistle_wing, MISTLE_WINGS)
	return [] as Array[ShaderMaterial]


## `back` is what the user asked for (24 Dec): out behind her in a V, not lying in the plane of her back and wrapping round to the front.
const MISTLE_WINGS := {"root": Vector3(0.12, 0.76, -0.06), "lift": 0.95, "sweep": 0.42, "rate": 10.0, "back": 0.7, "fore_sweep": 0.2, "bind": "Spine"}


## The white, veined parts behind her. Her skin is as pale but pinker, and in front.
static func is_mistle_wing(at: Vector3, colour: Color) -> bool:
	if at.z < -0.03 and absf(at.x) > 0.17 and at.y < 0.8:
		return true  # the dark rims too
	return at.z < -0.02 and at.y < 0.85 and colour.s < 0.22 and colour.v > 0.55


## A minigame host's bobbing title.
func _show_title(host: MinigameSpot, stand: Node3D) -> void:
	var label := stand.get_node_or_null(^"Title") as Label3D
	if label == null:
		label = Label3D.new()
		label.name = "Title"
		label.text = "♪ " + host.title
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 64
		label.outline_size = 16
		label.pixel_size = 0.004
		label.outline_modulate = Color(0.1, 0.08, 0.05)
		stand.add_child(label)
	var a := host._mark.modulate.a
	label.visible = a > 0.01
	label.modulate = Color(1.0, 0.95, 0.75, a)
	label.position.y = PIP_TALL * host.height_factor + 0.45 + sin(Time.get_ticks_msec() / 400.0) * 0.04


## Firefly's place in the air is hers already: how far she is from Pip in the painting, in Pip-heights. Out here she has a
## body, so she keeps a little further off his ear.
func _show_firefly(her: FireflyFollower) -> void:
	var fresh := _firefly == null
	if fresh:
		_firefly = Firefly3D.new()
		_firefly.name = "Firefly"
		add_child(_firefly)
	var tall := screen.height_at(screen.pip.position.y)
	var off := (her.position - screen.pip.position) / tall * PIP_TALL
	var by := Vector3(off.x - 0.32, -off.y, 0.3)
	if _ahead:
		by = Vector3(off.x - 0.2, -off.y - 0.6, 0.0)  # clear of whoever is chasing, and low enough to be in the shot
	var target := _stand_in(screen.pip).position + by
	if fresh or _firefly_ahead != _ahead:
		_firefly.jump_to(target)
	else:
		_firefly.fly_to(target, get_process_delta_time(), 7.0)
	_firefly_ahead = _ahead
	_firefly.glow = her._glow


func _halo(width: float) -> Sprite3D:
	var halo := Sprite3D.new()
	halo.texture = _halo_tex
	halo.pixel_size = width / _halo_tex.width
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return halo


## Props and glows a scene stands on the painting.
func _show_thing(node: Sprite2D) -> void:
	if not _things.has(node):
		_things[node] = _make_thing(node)
	var stand: Node3D = _things[node]
	if node.has_meta(&"holder"):
		# Held out in somebody's paw, towards whoever they face.
		var holder := node.get_meta(&"holder") as Villager
		if is_instance_valid(holder) and _people.has(holder):
			var to := Vector3(holder._heading.x, 0.0, holder._heading.y).normalized()
			stand.position = _stand_in(holder).position + to * 0.42 + to.cross(Vector3.UP) * 0.24 + Vector3(0.0, PIP_TALL * holder.height_factor * 0.34, 0.0)
	else:
		stand.position = land.spot(node.get_meta(&"from", node.position))
	if node.has_meta(&"pocketing"):
		# Up, over and into the pocket, getting smaller all the way (Cutscene._carry).
		var k: float = node.get_meta(&"pocketing")
		var who := node.get_meta(&"into") as Node2D
		var hip := _stand_in(who).position + Vector3(0.0, PIP_TALL * 0.34, 0.0)
		stand.position = stand.position.lerp(hip, smoothstep(0.15, 1.0, k)) + Vector3(0.0, sin(k * PI) * (0.55 if node.get_meta(&"pocketed", true) else 0.25), 0.0)
		stand.scale = Vector3.ONE * Cutscene.pocket_scale(k, node.get_meta(&"pocketed", true))
		var shade := stand.get_node_or_null(^"Shade") as Node3D
		if shade != null:
			shade.visible = false
	elif stand.scale != Vector3.ONE:
		stand.scale = Vector3.ONE
	if node.name == &"MistleGlow":
		var her := screen.get_node_or_null(^"World/Mistle") as Villager
		if her != null:
			stand.position = _stand_in(her).position + Vector3(0.0, PIP_TALL * her.height_factor * 0.55, -0.1)
		(stand as Sprite3D).modulate = node.modulate


func _make_thing(node: Sprite2D) -> Node3D:
	# By its picture, not its name: the second of two footprints on a screen is renamed by the engine.
	var id := String(node.name).to_lower() + (" " + node.texture.resource_path.get_file() if node.texture != null else "")
	var tall := node.texture.get_height() * float(node.get_meta(&"size", node.scale.y)) / screen.height_at(node.position.y) * PIP_TALL
	var stand: Node3D
	if id.contains("glow"):
		stand = _halo(3.2)
	elif id.contains("footprint"):
		stand = _footprint(node.position, tall * 1.5)
	elif id.contains("tub"):
		stand = _model("res://assets/creatures/props/ice_cream_tub.glb", tall)
		_light_up(stand, 0.62)
	elif id.contains("log"):
		stand = _model("res://assets/fancy_world/models/log.glb", LOG_TALL)
		stand.rotation.y = PI * 0.5 - 0.25
		for mi: MeshInstance3D in stand.get_child(0).find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var bark := StandardMaterial3D.new()
				bark.albedo_color = Color(0.62, 0.42, 0.28) if "Bark" in mi.mesh.surface_get_material(i).resource_name else Color(0.95, 0.76, 0.50)
				bark.emission_enabled = true  # the sun is behind it: the near side still has to read as wood
				bark.emission = bark.albedo_color * 0.42
				bark.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				bark.emission_texture = land._wood()
				bark.albedo_texture = land._wood()
				bark.uv1_triplanar = true
				bark.uv1_scale = Vector3(5.0, 5.0, 1.2)
				bark.roughness = 1.0
				mi.set_surface_override_material(i, bark)
	else:
		var card := Sprite3D.new()
		card.texture = node.texture
		card.pixel_size = tall / node.texture.get_height()
		card.offset.y = node.texture.get_height() * 0.5
		card.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		card.shaded = false
		stand = card
	add_child(stand)
	return stand


## A print pressed into the path, its toes the way Pip is going, that the marsh seeps into (marsh_footprint.gdshader). It
## lies on the ground it is in, so it leans with it.
func _footprint(at: Vector2, long: float) -> Node3D:
	var pip := screen.pip
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * long
	var mat := ShaderMaterial.new()
	mat.shader = PRINT
	mat.set_shader_parameter("dirt", PrologueOverworld.DIRT_TILE)
	mat.set_shader_parameter("sky", PrologueOverworld.CLOUDS)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = -1.0  # under everybody's shade
	var spot := land.to_world(at)
	const STEP := 0.25
	var slope := Vector3(land.drawn_height(spot.x - STEP, spot.y) - land.drawn_height(spot.x + STEP, spot.y), STEP * 2.0,
			land.drawn_height(spot.x, spot.y - STEP) - land.drawn_height(spot.x, spot.y + STEP)).normalized()
	var ahead := Vector3(pip.heading.x, 0.0, pip.heading.y)
	if ahead.length() < 0.1:
		ahead = Vector3.FORWARD
	var right := ahead.cross(slope).normalized()
	mi.basis = Basis(right, slope, right.cross(slope))
	mi.position = slope * 0.012 + Vector3(0.0, land.drawn_height(spot.x, spot.y) - land.spot(at).y, 0.0)
	var root := Node3D.new()
	root.add_child(mi)
	root.add_child(_splash(long))
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("seep", v), 0.0, 1.0, 3.2).set_delay(0.35)
	return root


## The squelch as his foot comes out: a few drops of muddy water.
func _splash(wide: float) -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.amount = 12
	drops.lifetime = 0.5
	drops.explosiveness = 0.95
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = wide * 0.2
	drops.direction = Vector3.UP
	drops.spread = 50.0
	drops.initial_velocity_min = 0.7
	drops.initial_velocity_max = 1.7
	drops.gravity = Vector3(0.0, -7.0, 0.0)
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.2
	var dot := SphereMesh.new()
	dot.radius = 0.02
	dot.height = 0.045
	dot.radial_segments = 6
	dot.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.42, 0.45, 0.42)
	dot.material = mat
	drops.mesh = dot
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.emitting = true
	return drops


func _model(path: String, tall: float) -> Node3D:
	var root := Node3D.new()
	var body := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(body)
	var top := 0.01
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (mi.transform * mi.get_aabb()).end.y)
	body.scale = Vector3.ONE * tall / top
	root.add_child(_shade(tall * 0.7))
	return root


## The sun is behind everything here, so a prop's near side is in shade: its own colours light it by `amount`.
func _light_up(stand: Node3D, amount: float) -> void:
	for mi: MeshInstance3D in stand.find_children("*", "MeshInstance3D", true, false):
		if mi.name == &"Shade":
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			if src == null:
				continue
			var mat := src.duplicate() as BaseMaterial3D
			mat.metallic = 0.0
			mat.roughness = 1.0
			mat.emission_enabled = true
			mat.emission = Color(amount, amount, amount)
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission_texture = mat.albedo_texture
			if mat.albedo_texture == null:
				mat.emission = mat.albedo_color * amount
				mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			mi.set_surface_override_material(i, mat)


# --- the dustbin at the dead end ----------------------------------------------------------------------------------

func _place_bin() -> void:
	if not land.place.has("bin"):
		return
	var bin := MarshBin.new()
	bin.screen = screen
	bin.position = Vector2(land.place["bin"][0], land.place["bin"][1])
	screen.pip.get_parent().add_child(bin)


func _show_bin(bin: MarshBin) -> void:
	if not _things.has(bin):
		var made := _model("res://assets/fancy_world/furniture/trashcan.glb", 0.95)
		_light_up(made, 0.35)
		made.rotation.y = 0.3
		add_child(made)
		var sign_ := Label3D.new()
		sign_.name = "Title"
		sign_.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_.no_depth_test = true
		sign_.font_size = 64
		sign_.outline_size = 16
		sign_.pixel_size = 0.004
		sign_.render_priority = 12  # over Firefly's glow, who likes to hang just there
		sign_.outline_render_priority = 11
		sign_.position.y = 1.4
		sign_.modulate = Color(1.0, 0.95, 0.75)
		sign_.outline_modulate = Color(0.1, 0.08, 0.05)
		made.add_child(sign_)
		_things[bin] = made
	var stand: Node3D = _things[bin]
	stand.position = land.spot(bin.position)
	var label := stand.get_node(^"Title") as Label3D
	label.visible = bin.in_reach()
	label.text = BinSearch.prompt(MarshBin.FLAG)


# --- the mud bubble (THE-334) ------------------------------------------------------------------------------------------

func _place_bubble() -> void:
	if not land.place.has("bubble"):
		return
	var bubble := MarshBubble.new()
	bubble.screen = screen
	bubble.position = Vector2(land.place["bubble"][0], land.place["bubble"][1])
	screen.pip.get_parent().add_child(bubble)


func _show_bubble(bubble: MarshBubble) -> void:
	if not _things.has(bubble):
		var made := bubble.shape()
		add_child(made)
		_things[bubble] = made
	(_things[bubble] as Node3D).position = land.spot(bubble.position)


## The soft shade somebody stands in.
func _shade(width: float) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width * 2.2, width * 1.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.05, 0.10, 0.09, 0.55), Color(0.05, 0.10, 0.09, 0.35), Color(0.05, 0.10, 0.09, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	mat.albedo_texture = tex
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Shade"
	mi.mesh = mesh
	mi.position.y = 0.06
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- the fart --------------------------------------------------------------------------------------------------

var _power := 1.0


## `fart_blast` comes straight after `farted` in the same breath, so the cloud waits a frame to hear how big it was.
func _on_farted(_at: Vector2) -> void:
	_power = 0.7
	_puff.call_deferred()


func _on_blast(_at: Vector2, power: float) -> void:
	_power = power


## The green cloud, out of his rear and drifting up.
func _puff() -> void:
	var k := clampf(0.5 + _power, 0.6, 2.0)
	var back := Vector3(-screen.pip.heading.x, 0.0, -screen.pip.heading.y).normalized()
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.amount = int(34 * k)
	puff.lifetime = 1.9
	puff.explosiveness = 0.9
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.14
	puff.direction = (back + Vector3(0.0, 0.45, 0.0)).normalized()
	puff.spread = 65.0
	puff.initial_velocity_min = 0.5 * k
	puff.initial_velocity_max = 1.6 * k
	puff.gravity = Vector3(0.0, 0.25, 0.0)
	puff.damping_min = 0.5
	puff.damping_max = 1.0
	puff.scale_amount_min = 0.5 * k
	puff.scale_amount_max = 1.1 * k
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.0))
	puff.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.80, 0.42, 0.6))
	fade.set_color(1, Color(0.62, 0.70, 0.40, 0.0))
	puff.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.75)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	mat.albedo_texture = soft
	quad.material = mat
	puff.mesh = quad
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.position = _stand_in(screen.pip).position + back * 0.4 + Vector3(0.0, PIP_TALL * 0.35, 0.0)
	add_child(puff)
	_grass.blast(puff.position, Vector2(back.x, back.z), k)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


# --- the camera ------------------------------------------------------------------------------------------------

## Follows Pip like the overworld's camera. While a cutscene has the view, its camera's point and zoom (painting pixels)
## draw it in on the same spot of ground. Whoever is talking is kept clear of the dialogue box.
func _aim(ease_by: float) -> void:
	var ahead: bool = screen.get_meta(&"view_ahead", false)
	if ahead != _ahead:
		_ahead = ahead
		ease_by = 1.0  # a cut, not a swing through the reeds
		_light_side()
	var pip := _stand_in(screen.pip).position
	var close := 0.0
	var focus := pip
	var zoom := 1.0
	var shake := Vector2.ZERO
	var reading := 0.0  # how much the camera is on something to be read, which must be sharp
	var cam := screen.get_node_or_null(^"CutsceneCamera") as Camera2D
	if cam != null and not cam.is_queued_for_deletion():
		zoom = cam.zoom.x
		close = smoothstep(1.0, 1.25, zoom)
		focus = land.spot(Vector2(cam.global_position.x, _feet_under(cam.global_position.y)))
		for l: Array in land.place.get("looks", []):
			var thing := land.spot(Vector2(l[2], l[3])) + Vector3(0.0, float(l[4]) - 0.8, 0.0)
			var on_it := 1.0 - smoothstep(60.0, 330.0, cam.global_position.distance_to(Vector2(l[0], l[1])))
			reading = maxf(reading, on_it)
			focus = focus.lerp(thing, on_it)
		shake = cam.offset
	else:
		var talker := _talking_to()
		if talker != null:
			# Somebody talks to Pip outside a cutscene: draw in on the two of them.
			focus = pip.lerp(_stand_in(talker).position, 0.55)
			zoom = 1.3
			close = 0.85
	_close = close
	if _tilt != null:
		_tilt.strength = lerpf(_tilt.strength, 1.0 - smoothstep(0.0, 0.35, reading), ease_by)
	var from := CHASE_FROM.lerp(Vector3(0.0, 3.0, 8.4) / maxf(zoom, 1.0) * 1.15, close)
	var at := CHASE_AT
	if _ahead:
		# In front of Pip, looking back past him at whoever is after him.
		from = AHEAD_FROM.lerp(Vector3(0.7, 1.9, -7.4) / maxf(zoom, 1.0), close)
		at = Vector3(0.0, 0.75, 0.0)
		var runner := _people.get(screen.get_node_or_null(^"World/Squirrel")) as Node3D
		if runner != null:
			at += (runner.position - pip) * 0.4
	var target := pip.lerp(focus, close) + from
	target.y = maxf(target.y, land.ground_height(target.x, target.z) + 1.0)
	var box := _box_side()
	_lift = lerpf(_lift, float(box), ease_by)
	var look := pip.lerp(focus, close) + at.lerp(Vector3(0.0, 0.8, 0.0), close)
	# The box along the bottom: look lower, so they sit higher. Along the top: the other way about.
	look.y += _lift * lerpf(1.7 if _lift < 0.0 else 0.0, 0.95 / maxf(zoom, 1.0), close)
	if ease_by >= 1.0:
		_look = look
		camera.position = target
	_look = _look.lerp(look, ease_by)
	camera.position = camera.position.lerp(target, ease_by)
	camera.look_at(_look, Vector3.UP)
	if Feel._node != null and is_instance_valid(Feel._node):
		var kick := Feel._node._trauma * Feel._node._trauma
		shake += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * kick * 26.0
	camera.h_offset = shake.x * 0.008
	camera.v_offset = -shake.y * 0.008


## The toon fill's sun shines from behind the usual camera. From ahead, it has to come round with the view, or
## everybody shows their dark side.
func _light_side() -> void:
	var dir := Vector3(0.378, -0.620, 0.688 if _ahead else -0.688)
	var lit: Array = _people.values()
	if _firefly != null:
		lit.append(_firefly)
	for body: Node3D in lit:
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			for i in mi.get_surface_override_material_count():
				var mat := mi.get_active_material(i) as ShaderMaterial
				if mat != null and mat.shader != null:
					mat.set_shader_parameter("light_dir", dir)


## The villager Pip is talking with, outside a cutscene.
func _talking_to() -> Villager:
	for who: Node in _people:
		if who is Villager and (who as Villager).is_talking():
			return who as Villager
	return null


## -1 with a dialogue box along the bottom, 1 with one along the top, 0 with none.
func _box_side() -> int:
	for box in get_tree().get_nodes_in_group(&"dialogue_box"):
		if not box.is_queued_for_deletion():
			return 1 if box.get(&"_at_top") else -1
	return 0


## A cutscene aims at people's middles; the ground they stand on is half their height lower.
func _feet_under(y: float) -> float:
	var k := (screen.near_height - screen.far_height) / (screen.near_y - screen.far_y)
	return clampf((y + 0.5 * (screen.far_height - k * screen.far_y)) / (1.0 - 0.5 * k), screen.far_y, 1130.0)
