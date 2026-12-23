class_name Screen
extends Node2D
## One painted screen: a flat backdrop, foreground cut-outs, a walk area,
## and two numbers for how tall Pip is far away and close up.

## Screen y (Pip's feet) at the far end of the walk area, and Pip's height there in pixels.
@export var far_y := 215.0
@export var far_height := 72.0
## Screen y at the near end, and Pip's height there.
@export var near_y := 1075.0
@export var near_height := 253.0
## Where Pip's shadow falls: his head's shadow lands this far from his feet, per unit of his height
## (screen x, y). Away from the painting's sun.
@export var shadow_dir := Vector2(0.3, 0.35)
@export_range(0.0, 1.0) var shadow_strength := 0.7
## The painting's depth map (tools/depth/depth.py), which Pip's shadow bends over. Optional.
@export var depth_map: Texture2D
## On a painting wider than the view, how far (view pixels) the camera trails Pip, and how far he can
## move from the middle of the view before it follows: FF7's scrolling screens keep him near the middle.
@export var camera_smoothing := 4.0
@export var camera_dead_zone := 0.12
## How steeply the camera looks down at live 3D characters on this screen (Pip, live villagers), in degrees above
## the ground: 22 matches the sprite renders; raise it for a screen painted from higher up. Feet stay put.
## Changing it while the game runs (the Remote tree) re-aims Pip and the live villagers at once, for tuning by eye.
@export_range(0.0, 89.0, 0.5) var camera_elevation := PipLive3D.ELEVATION:
	set(value):
		camera_elevation = value
		if is_inside_tree():
			for n: Node in get_tree().get_nodes_in_group(&"villagers") + [get_node_or_null(^"World/Pip")]:
				var live := n.get_node_or_null(^"Live3D") if n else null
				if live and "elevation" in live:
					live.set(&"elevation", value)
## Whether the ground here is soft enough for Pip to sink into when left alone (his escalating idles, Pip.sink_after).
## Off where he stands on something hard, like the boardwalk's planks: he stops at lying down.
@export var soft_ground := true
## A conversation (in res://lines/slice.txt) that plays the first time Pip arrives here, with Pip held still,
## such as his arrival lines. It plays once per game: a story flag "heard_<conversation>" remembers it.
@export var first_visit_conversation := ""

## The view the game draws (project settings: 1920x1080).
const VIEW := Vector2(1920, 1080)

@onready var walk_area: Polygon2D = $WalkArea
@onready var pip: Pip = $World/Pip
## ScreenExit zones (under an Exits node) and ScreenEntry points (under Entries).
var exits: Array[ScreenExit] = []
var camera: Camera2D


func _ready() -> void:
	# The slice's music starts with the first screen and plays on through every change (Music).
	Music.ensure(self)
	ScreenMusic.apply(self)  # a district's own track, if this screen has one (assets/music/screen_music.json)
	var exit_nodes := get_node_or_null("Exits")
	if exit_nodes:
		for node in exit_nodes.get_children():
			if node is ScreenExit:
				exits.append(node)
	# The walk area and exits show in the editor for drawing, but not in the game (F toggles them).
	_show_guides(false)
	_add_camera()
	_hosts_wait = not MinigameSpots.populate(self)  # creatures that host a minigame stand here (data/minigames/spots.json)
	_find_layers()
	MarshView3D.attach(self)  # the Prologue's marsh in 3D over the painting, if its switch is on (THE-241)
	_arrive()
	if camera != null:
		_follow(true)
	# Ambient life (a trial, asleep until B): birds, fish, fireflies and reed wind, read off the painting.
	MarshLife.attach(self)


func _process(_delta: float) -> void:
	if camera != null:
		_follow(false)
	_order_layers()
	if _hosts_wait and Engine.get_process_frames() % 20 == 0:
		_bring_hosts()


## The minigame hosts who stood back for this screen's story scenes (MinigameSpots.populate) come in once those are over.
var _hosts_wait := false


func _bring_hosts() -> void:
	if Prologue.story_waits(self) or Cutscene.running or ScreenChanger.busy or pip.talking or pip.scripted \
			or not MinigameSpots.room_on(self):
		return
	_hosts_wait = false
	MinigameSpots.populate(self, true)


## Each character with the shapes that hide them (under Overhead), drawn back to front by how far down the
## screen their feet are. A shape hiding Pip's legs behind a bank must not paint over the mole standing in front
## of him; nor the mole's over Pip in front of the mole. Shapes that hide everyone ("Over" layers) stay on top.
var _layers := {}  # character -> Array of the shapes that hide them


func _find_layers() -> void:
	var overhead := get_node_or_null("Overhead")
	if overhead == null:
		return
	for shape in overhead.get_children():
		if not shape is CanvasItem:
			continue
		var who: Node = pip
		var target: Variant = shape.get("target")
		if target is NodePath:
			who = get_node_or_null(target)
		elif shape.get("sort") == false:
			(shape as CanvasItem).z_index = LAYERS_TOP
			continue
		if who != null:
			if not _layers.has(who):
				_layers[who] = []
			_layers[who].append(shape)


## z_index for shapes that hide everyone, above every character's pair of layers.
const LAYERS_TOP := 100


func _order_layers() -> void:
	if _layers.size() < 2:
		return  # one character: tree order already puts his shapes over him
	var people: Array = _layers.keys().filter(func(p: Node) -> bool: return is_instance_valid(p))
	people.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.y < b.global_position.y)
	for rank in people.size():
		(people[rank] as CanvasItem).z_index = rank * 2
		for shape: CanvasItem in _layers[people[rank]]:
			shape.z_index = rank * 2 + 1


## The painting's size in screen pixels (the Background's texture); 1920x1080 on a screen without one.
## Shaders that turn screen pixels into texture coordinates take this, so a wide painting works as a normal one.
## Children ask for it in their own _ready, before this node's, so it's read from the Background each time.
func painting_size() -> Vector2:
	var bg := get_node_or_null("Background") as Sprite2D
	if bg == null or bg.texture == null:
		return VIEW
	return bg.texture.get_size() * bg.scale


## A painting bigger than the view gets a camera that follows Pip and stops at its edges.
func _add_camera() -> void:
	var size := painting_size()
	if size.x <= VIEW.x + 1.0 and size.y <= VIEW.y + 1.0:
		return
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = camera_smoothing
	camera.drag_horizontal_enabled = true
	camera.drag_vertical_enabled = true
	camera.drag_left_margin = camera_dead_zone
	camera.drag_right_margin = camera_dead_zone
	camera.drag_top_margin = camera_dead_zone
	camera.drag_bottom_margin = camera_dead_zone
	add_child(camera)
	camera.make_current()


## Puts the camera on Pip (his middle, not his feet). `snap` jumps straight there, for arriving on the screen.
func _follow(snap: bool) -> void:
	var height := height_at(pip.global_position.y)
	camera.global_position = pip.global_position - Vector2(0, height * 0.5)
	if snap:
		camera.reset_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_walk_area"):
		_show_guides(not walk_area.visible)
	# Esc opens Options on every screen, bulk ones included (Pip handles it). The screen index is reached through
	# the debug menu (F1, or Options > Debug, in debug builds).


func _physics_process(_delta: float) -> void:
	if ScreenChanger.busy:
		return
	for exit in exits:
		if exit.open and exit.contains(pip.position, pip.get_parent()):
			# Pip stops where he is and fades out with the screen.
			pip.process_mode = Node.PROCESS_MODE_DISABLED
			ScreenChanger.go(exit.to_screen, exit.to_entry)
			return


## Puts Pip at the entry point he came through (or where a loaded save left him), and holds him still until
## the fade-in ends. Then the screen counts as visited, and coming through an exit autosaves (SaveGame).
func _arrive() -> void:
	RoughRoute.attach(self)  # the debug menu's optional arrow toward the credits (Rough run)
	var resume := SaveGame.take_arrival(scene_file_path)
	if resume.is_empty():
		resume = MinigameLink.take_return(scene_file_path)  # back from a minigame: where Pip stood
	var entry_name := ScreenChanger.take_entry()
	if not resume.is_empty():
		pip.arrive_at(resume["position"], resume["heading"])
	elif entry_name != &"":
		var entry := get_node_or_null("Entries/" + entry_name) as ScreenEntry
		if entry == null:
			push_warning("%s has no entry point %s; Pip stays at his start." % [name, entry_name])
		else:
			pip.arrive_at(pip.get_parent().to_local(entry.global_position), entry.facing)
	GameState.mark_visited(scene_file_path)
	if ScreenChanger.busy:
		pip.process_mode = Node.PROCESS_MODE_DISABLED
		await ScreenChanger.arrived
		pip.process_mode = Node.PROCESS_MODE_INHERIT
	if entry_name != &"" and resume.is_empty():
		SaveGame.autosave(self)
	_first_visit_talk()
	Playthrough.on_screen(self)  # the rough run's placeholder scenes (THE-71), only when it's switched on
	Prologue.on_screen(self)  # the Prologue's story scenes, only on a run begun from a release build's Start


func _first_visit_talk() -> void:
	var flag := "heard_" + first_visit_conversation
	if first_visit_conversation == "" or GameState.get_flag(flag):
		return
	# Along the top when Pip stands in the lower half, so the box doesn't cover him (as Villager does).
	var box := DialogueBox.open(get_tree(), first_visit_conversation, pip.global_position.y > VIEW.y * 0.5)
	if box == null:
		return
	GameState.set_flag(flag)
	pip.talking = true
	await box.finished
	pip.talking = false


func _show_guides(on: bool) -> void:
	walk_area.visible = on
	for exit in exits:
		exit.visible = on


## Pip's on-screen height in pixels when his feet are at screen y.
func height_at(y: float) -> float:
	var t := inverse_lerp(far_y, near_y, y)
	return lerpf(far_height, near_height, t)


## Inside the walk area and not where a villager stands.
## The depth occluders ask this about a thousand times a frame, so the walk area is looked up in a grid of
## pixels made once from its polygon (a walk area traced from masks has hundreds of points).
func is_walkable(point: Vector2) -> bool:
	if not in_walk_area(point):
		return false
	var global := to_global(point)
	var frame := Engine.get_process_frames()
	if frame != _villagers_frame:
		_villagers_frame = frame
		_villagers = get_tree().get_nodes_in_group(&"villagers")
	for villager in _villagers:
		if villager.blocks(global):
			return false
	return true


## Inside the walk area, whoever stands there.
func in_walk_area(point: Vector2) -> bool:
	return _in_walk_area(walk_area.to_local(to_global(point)))


var _walk_grid: BitMap
var _walk_origin := Vector2i.ZERO
var _villagers: Array[Node] = []
var _villagers_frame := -1


func _in_walk_area(p: Vector2) -> bool:
	if _walk_grid == null:
		_build_walk_grid()
	var c := Vector2i(floori(p.x), floori(p.y)) - _walk_origin
	var size := _walk_grid.get_size()
	if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
		return false
	return _walk_grid.get_bitv(c)


## Fills the grid row by row: a pixel is inside where a line along its row has crossed the outline an odd number
## of times by its centre (the same even-odd rule as Geometry2D.is_point_in_polygon).
func _build_walk_grid() -> void:
	var poly := walk_area.polygon
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in poly:
		lo = lo.min(v)
		hi = hi.max(v)
	_walk_origin = Vector2i(floori(lo.x), floori(lo.y))
	var size := Vector2i(ceili(hi.x) - _walk_origin.x + 1, ceili(hi.y) - _walk_origin.y + 1)
	_walk_grid = BitMap.new()
	_walk_grid.create(size)
	var n := poly.size()
	for row in size.y:
		var y := _walk_origin.y + row + 0.5
		var xs: Array[float] = []
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			if (a.y <= y) != (b.y <= y):
				xs.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			var x0 := clampi(ceili(xs[k] - 0.5) - _walk_origin.x, 0, size.x)
			var x1 := clampi(ceili(xs[k + 1] - 0.5) - _walk_origin.x, 0, size.x)
			if x1 > x0:
				_walk_grid.set_bit_rect(Rect2i(x0, row, x1 - x0, 1), true)
