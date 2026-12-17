class_name MotionOverlay
extends Sprite2D

## A looping transparent layer over a still painting, holding only what moves (a fountain's water, a flag).
## Made from a Flow clip by tools/flow/motion_overlay.py (docs/recipes/motion-overlay.md); the painting stays at
## its own sharpness everywhere else.
##
## Put it in the screen right after `Background` and before `World`, so Pip walks in front of it. It sizes and
## places itself from the sibling `Background` (the painting it was made for), so it follows any painting scale.
## It plays on its own; `playing`, `speed`, `strength` and `phase` can be changed while the game runs.
## Hide-Pip shapes (Occ_) draw the painting, not this layer, so water behind a shape that is hiding Pip shows
## only where nothing hides him. Water is never in front of Pip's walk area, so that doesn't come up for a fountain.

## The json next to the sprite sheet, as the script writes it (e.g. res://assets/screens/<screen>/overlay/fountain.json).
@export_file("*.json") var meta_path := ""
@export var playing := true
## 1 is the clip's own speed.
@export_range(0.0, 4.0, 0.05) var speed := 1.0
## Blends each frame into the next (smooth at 8 to 12 fps); off steps frame by frame.
@export var blend_between_frames := true
@export_range(0.0, 1.0, 0.01) var strength := 1.0:
	set(value):
		strength = value
		if _mat != null:
			_mat.set_shader_parameter("strength", value)
## Seconds into the loop it starts, so two overlays of one clip don't move in step.
@export var phase := 0.0

var _mat: ShaderMaterial
var _clock := 0.0
var _loop_seconds := 1.0


func _ready() -> void:
	var meta := _read_meta(meta_path)
	if meta.is_empty():
		push_warning("MotionOverlay: can't read %s" % meta_path)
		visible = false
		return
	if texture == null:
		texture = load(meta_path.get_base_dir().path_join(str(meta["sheet"]))) as Texture2D
	var cell: Array = meta["frame_size"]
	var fw := float(cell[0])
	var fh := float(cell[1])
	var still: Array = meta["still_size"]
	var origin: Array = meta["offset"]
	var pixel_scale := float(meta["pixel_scale"])

	# Where the painting this was made for sits in the screen: its size on screen over its size in pixels.
	var k := Vector2.ONE
	var bg := get_parent().get_node_or_null("Background") as Sprite2D if get_parent() != null else null
	if bg != null and bg.texture != null:
		k = bg.texture.get_size() * bg.scale / Vector2(float(still[0]), float(still[1]))
	centered = false
	region_enabled = true
	region_rect = Rect2(0.0, 0.0, fw, fh)
	position = Vector2(float(origin[0]), float(origin[1])) * k
	scale = k / pixel_scale

	var tex_size := texture.get_size()
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/motion_overlay.gdshader")
	_mat.set_shader_parameter("cell_uv", Vector2(fw, fh) / tex_size)
	_mat.set_shader_parameter("cols", int(meta["cols"]))
	_mat.set_shader_parameter("frames", int(meta["frames"]))
	_mat.set_shader_parameter("fps", float(meta["fps"]))
	_mat.set_shader_parameter("strength", strength)
	material = _mat
	_loop_seconds = float(meta["frames"]) / float(meta["fps"])
	_clock = phase
	_apply()


func _process(delta: float) -> void:
	if _mat == null:
		return
	if playing:
		_clock = fposmod(_clock + delta * speed, _loop_seconds)
	_apply()


func _apply() -> void:
	_mat.set_shader_parameter("clock", _clock)
	_mat.set_shader_parameter("blend_frames", blend_between_frames)


## The json is a resource when Godot imported it, a plain file in the editor before that.
static func _read_meta(path: String) -> Dictionary:
	if path.is_empty():
		return {}
	var res := load(path)
	if res is JSON and res.data is Dictionary:
		return res.data
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			return parsed
	return {}
