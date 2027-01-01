class_name TownMap3D
extends TextureRect
## The full map's land in Tidesend: the district itself, seen from high up by a second camera on the world that is already
## there, so it shows the hills, houses and water as they are. It is drawn again only when the map moves or zooms, never
## while it lies still. TownMapView puts the names, pins and Pip on top, through `screen`.

const PITCH := deg_to_rad(46.0)   ## how far down the camera looks
const FOV := 24.0                 ## narrow, so it reads as a model on a table and not as a view from a balloon
const SHARP := 1.3                ## picture pixels to a map pixel, in place of anti-aliasing
const HAZE_LAYER := 1 << 19       ## where the town camera's haze is put, for this camera to leave out

var _port := SubViewport.new()
var _cam := Camera3D.new()
var _ground: TownGround
var _whole: Node            ## all of Tidesend, if the district is only part of it (tidesend.gd)
var _drawn := []
var _sun: DirectionalLight3D
var _behind: CanvasLayer   ## the still of the game, while it isn't being drawn
var _stilled: Viewport
var _day := {}           ## the daytime light, if it is evening or night in town: a map has to be read


func _init(of: Node3D, ground: TownGround, map_size: Vector2) -> void:
	_ground = ground
	_whole = of.get_parent()
	size = map_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_port.size = Vector2i(map_size * SHARP)
	# with no display there is no picture to take, and Godot's stand-in renderer aborts at exit over two viewports on one world
	if DisplayServer.get_name() != "headless":
		_port.world_3d = of.get_viewport().find_world_3d()
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_port)
	_cam.fov = FOV
	_cam.near = 5.0
	_cam.far = 4000.0
	var town_env := _port.world_3d.environment
	if town_env != null:   # the town's haze would swallow it from this far off
		var env := town_env.duplicate() as Environment
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.2
		env.adjustment_contrast = 1.06
		var dusk := of.find_children("TownDusk", "", true, false)
		if of.get_parent() != null and dusk.is_empty():
			dusk = of.get_parent().find_children("TownDusk", "", true, false)
		if not dusk.is_empty() and (dusk[0] as TownDusk).look != "day":
			_day = TownDusk.LOOKS["day"]
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR   # else the night sky lights it
			env.ambient_light_color = _day["ambient"]
			env.ambient_light_energy = (_day["strength"] as Vector3).y
		_cam.environment = env
	# The haze (Look3DAtmosphere) is a sheet on the town's own camera that any other camera would see too.
	var theirs := of.get("cam") as Camera3D
	var haze := theirs.get_node_or_null("GradientFog") as VisualInstance3D
	if haze != null:
		haze.layers = HAZE_LAYER
	_cam.cull_mask &= ~HAZE_LAYER
	_sun = of.get_child(0) as DirectionalLight3D
	_port.add_child(_cam)
	texture = _port.get_texture()


## The game is paused under the map, so it is left as a still and not drawn again until the map goes.
func _enter_tree() -> void:
	if _whole != null and _whole.has_method("show_all"):
		_whole.call("show_all")
	var game := get_viewport()
	if game.disable_3d:
		return
	var shot := game.get_texture().get_image()
	if shot == null:   # no display (a headless check)
		return
	_behind = CanvasLayer.new()
	_behind.layer = 89   # just under the map's own
	var still := TextureRect.new()
	still.texture = ImageTexture.create_from_image(shot)
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.set_anchors_preset(Control.PRESET_FULL_RECT)
	_behind.add_child(still)
	game.add_child.call_deferred(_behind)
	game.disable_3d = true
	_stilled = game


func _exit_tree() -> void:
	if _stilled == null:
		return
	_stilled.disable_3d = false
	_behind.queue_free()
	_stilled = null


## Where the camera must be for the map to lie at `px_per_m`, turned by `turn`, round `centre`.
func look(centre: Vector2, px_per_m: float, turn: float) -> void:
	var key := [centre, px_per_m, turn]
	if key == _drawn:
		return
	_drawn = key
	var back := size.y * 0.5 / (tan(deg_to_rad(FOV) * 0.5) * px_per_m)
	var at := Vector3(centre.x, _ground.stand(centre), centre.y)
	var south := Vector2(0, 1).rotated(-turn)
	var off := Vector3(south.x * cos(PITCH), sin(PITCH), south.y * cos(PITCH)) * back
	_cam.position = at + off
	_cam.look_at_from_position(at + off, at, Vector3.UP)
	_cam.near = maxf(5.0, back * 0.05)
	_cam.far = maxf(4000.0, back * 2.5)   # the wilds are over a kilometre and a half across
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	_reach(back * 2.0)


## Shadows are what make it stand up, and the sun's stop well short of this camera: they are let out for the one picture,
## and the sun put back to day if it isn't.
func _reach(to: float) -> void:
	if _sun == null or _sun.has_meta("before_map"):
		return
	var sun := _sun
	sun.set_meta("before_map", [sun.directional_shadow_max_distance, sun.light_color, sun.light_energy])
	sun.directional_shadow_max_distance = to
	if not _day.is_empty():
		sun.light_color = _day["sun"]
		sun.light_energy = (_day["strength"] as Vector3).x
	RenderingServer.frame_post_draw.connect(func() -> void:
		if is_instance_valid(sun):
			var was: Array = sun.get_meta("before_map")
			sun.directional_shadow_max_distance = was[0]
			sun.light_color = was[1]
			sun.light_energy = was[2]
			sun.remove_meta("before_map"), CONNECT_ONE_SHOT)


## Where a spot on the ground shows on the map.
func screen(p: Vector2) -> Vector2:
	return _cam.unproject_position(Vector3(p.x, _ground.stand(p), p.y)) / SHARP
