class_name CodeCard
extends Control
## The QR code, big and sharp on a white card, for a phone to read off the screen. A blank card says where the picture
## goes when there is none yet (PrivateFilm).

const SIDE := 520.0
const EDGE := 40.0


func _init() -> void:
	size = Vector2.ONE * (SIDE + EDGE * 2.0)
	var card := ColorRect.new()
	card.size = size
	card.color = Color.WHITE
	add_child(card)
	var picture := PrivateFilm.code()
	if picture != null:
		var art := TextureRect.new()
		art.texture = picture
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position = Vector2.ONE * EDGE
		art.size = Vector2.ONE * SIDE
		add_child(art)
		return
	var note := Label.new()
	note.text = "The QR code goes here\n%s, beside the game" % PrivateFilm.CODE
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.size = size
	note.add_theme_font_size_override("font_size", 34)
	note.add_theme_color_override("font_color", Color(0.15, 0.12, 0.1))
	add_child(note)
