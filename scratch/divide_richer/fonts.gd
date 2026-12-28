extends Control
## Every sign font on real sign words, to choose from: xvfb-run ... fonts.tscn -- --out=<jpg>
const WORDS := "The Waterfall Pool · No bathing before Ledger Day · POSY POCKETT'S · TOLL 3 pebbles? & \"Mind the gap!\" – 0123456789 é"
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("efe2bd"))
	var y := 14.0
	for f: String in ["fredoka/Fredoka.ttf", "macondo/Macondo-Regular.ttf", "almendra/Almendra-Regular.ttf", "fondamento/Fondamento-Regular.ttf", "eaglelake/EagleLake-Regular.ttf", "uncialantiqua/UncialAntiqua-Regular.ttf", "imfellenglish/IMFellEnglish-Regular.ttf", "patrickhand/PatrickHand-Regular.ttf", "pacifico/Pacifico-Regular.ttf"]:
		for k in 2:
			var l := Label.new()
			l.text = f.get_slice("/", 0) if k == 0 else WORDS
			l.add_theme_font_size_override("font_size", 13 if k == 0 else 23)
			l.add_theme_color_override("font_color", Color("4a2c22"))
			if k == 1:
				l.add_theme_font_override("font", load("res://assets/fonts/" + f))
			l.position = Vector2(16, y + 14 * k)
			add_child(l)
		y += 76
	for i in 5:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0].trim_prefix("--out="))
	get_tree().quit()
