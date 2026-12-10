extends Node2D
## The moves test (scenes/moves_test.tscn): a long strip of placeholder marsh with six stations, left to right,
## for Pip's new moves and the fart puzzles. A throwaway: no screen art, no exits, nothing saved.
## Sits before World in the scene so the Background is painted before Pip reads its light.

## Each station's sign: [x, text].
const SIGNS := [
	[420.0, "1. Sneak past the guard: hold C"],
	[1520.0, "2. Hop the log (Z). Run-jump the ditch (Shift, then Z)"],
	[2620.0, "3. Hold X at the crate: push and pull it onto the plate"],
	[3560.0, "4. Fart (Q) by the swamp-gas lamp"],
	[4420.0, "5. Fart at the windmill, then cross"],
	[5480.0, "6. Fart behind the puffball to blow it onto the plate"],
	[6620.0, "All done!"],
]
const WIDTH: int = 7000
const HELP := "MOVES TEST    move: WASD / stick    run: Shift / L3    sneak: C    jump: Z / B    push-pull: hold X / Y    fart: Q / X    moves on/off: M    fart system (PR 82): G"


func _ready() -> void:
	_paint_background()
	var pip := get_node_or_null(^"../World/Pip")
	if pip:
		var moves := pip.get_node_or_null(^"Moves") as PipMoves
		if moves:
			moves.enabled = true
	var layer := CanvasLayer.new()
	layer.layer = 110
	var help := Label.new()
	help.text = HELP
	help.position = Vector2(24, 1030)
	help.add_theme_font_size_override("font_size", 24)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 8)
	layer.add_child(help)
	add_child(layer)


## A soft placeholder marsh, painted small and scaled up: sky, a far treeline, the path band and its edges.
func _paint_background() -> void:
	var w := roundi(WIDTH / 10.0)  # painted at a tenth of the size
	var img := Image.create_empty(w, 108, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	var walk := (get_node(^"../WalkArea") as Polygon2D).polygon
	for y in 108:
		for x in w:
			var n := noise.get_noise_2d(x, y) * 0.06
			var c: Color
			if y < 40:
				c = Color(0.62, 0.72, 0.78).lerp(Color(0.86, 0.8, 0.66), y / 40.0)
			elif y < 58:
				var tree := 48.0 + 6.0 * sin(x * 0.21) + 4.0 * sin(x * 0.07 + 1.0)
				c = Color(0.3, 0.4, 0.3) if y > tree else Color(0.8, 0.78, 0.66)
			else:
				c = Color(0.38, 0.44, 0.28).lerp(Color(0.3, 0.36, 0.22), (y - 58) / 50.0)
			var p := Vector2(x * 10 + 5, y * 10 + 5)
			if y >= 58 and Geometry2D.is_point_in_polygon(p, walk):
				c = Color(0.58, 0.5, 0.36)
			img.set_pixel(x, y, Color(c.r + n, c.g + n, c.b + n))
	var bg := get_node(^"../Background") as Sprite2D
	bg.texture = ImageTexture.create_from_image(img)
	bg.scale = Vector2(10, 10)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for s: Array in SIGNS:
		var at := Vector2(s[0], 600)
		var text: String = s[1]
		var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
		draw_line(at + Vector2(0, 0), at + Vector2(0, 60), Color(0.3, 0.2, 0.1), 8.0)
		var board := Rect2(at - Vector2(size.x * 0.5 + 16, size.y + 20), Vector2(size.x + 32, size.y + 24))
		draw_rect(board, Color(0.62, 0.46, 0.28))
		draw_rect(board, Color(0.3, 0.2, 0.1), false, 4.0)
		draw_string(font, at - Vector2(size.x * 0.5, 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.15, 0.1, 0.05))
