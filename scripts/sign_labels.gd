class_name SignLabels
extends Node2D
## Letters the blank signs of a painted screen. FLUX can't spell, so tools/strip/strip.py blanks each sign face in the painting and
## writes `<screen>.signs.json` (a quad per sign, in painting pixels, plus `text`). This node reads that file and puts a Label on
## every sign whose `text` is filled in, turned and scaled to its quad, in the sign colour's contrast. Put it under the screen's
## Background (or beside it, same origin) so the painting and the labels share a coordinate space. Recipe: docs/recipes/strip-painting.md.

## The json written by strip.py for this screen (res:// path).
@export_file("*.json") var signs_json := ""
## Size the quads were measured in (the painting strip.py ran on), and the size it is shown at here.
@export var source_size := Vector2(1344, 768)
@export var shown_size := Vector2(1920, 1080)
@export var font: Font = preload("res://assets/fonts/patrickhand/PatrickHand-Regular.ttf")
## Fraction of the sign's short side the letters fill.
@export_range(0.2, 0.9) var fill := 0.55


func _ready() -> void:
	if signs_json.is_empty() or not FileAccess.file_exists(signs_json):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(signs_json))
	if typeof(data) != TYPE_DICTIONARY:
		return
	for sign_info in (data as Dictionary).get("signs", []):
		var raw: Variant = sign_info.get("text")
		var text := "" if raw == null else String(raw)
		if text.is_empty():
			continue
		add_child(_label_for(sign_info, text))


func _label_for(info: Dictionary, text: String) -> Label:
	var scale_to_view := shown_size / source_size
	var pts: Array[Vector2] = []
	for p in info["quad"]:
		pts.append(Vector2(p[0], p[1]) * scale_to_view)
	var edge_a := pts[1] - pts[0]
	var edge_b := pts[2] - pts[1]
	# Text runs along the longer edge, the other edge is the sign's height.
	var along := edge_a if edge_a.length() >= edge_b.length() else edge_b
	var across := edge_b if edge_a.length() >= edge_b.length() else edge_a
	var centre := (pts[0] + pts[1] + pts[2] + pts[3]) / 4.0
	var angle := along.angle()
	if absf(angle) > PI / 2.0:
		angle += PI  # never upside down
	var box := Vector2(along.length(), across.length())
	var size_px := maxi(8, int(box.y * fill))
	# Shrink until the line fits the sign's width.
	while size_px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > box.x * 0.9:
		size_px -= 2
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size_px)
	var face: Array = info.get("face_rgb", [200, 200, 200])
	var lum: float = (0.299 * float(face[0]) + 0.587 * float(face[1]) + 0.114 * float(face[2])) / 255.0
	label.add_theme_color_override("font_color", Color(0.12, 0.08, 0.05) if lum > 0.45 else Color(0.97, 0.93, 0.82))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = box
	label.pivot_offset = box / 2.0
	label.position = centre - box / 2.0
	label.rotation = angle
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
