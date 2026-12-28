extends Node
## Pictures of the review list's pages. godot --path . res://scratch/review/menu_shots.tscn -- <folder>


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	ReviewList.store = out
	await get_tree().process_frame
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	await _wait(20)
	list._open(ReviewList.Page.LIST)
	await _shot(out + "/stops.png")
	list._open_stop("divide_race")
	await _shot(out + "/stop.png")
	list._pick((ReviewList.stops().filter(func(g: Dictionary) -> bool: return g["id"] == "divide_race")[0]["items"] as Array)[0])
	await _shot(out + "/item.png")
	list._close()
	list.item = ReviewList.items().filter(func(i: Dictionary) -> bool: return i["id"] == "divide_kart_race")[0]
	list._show_prompt()
	list._hold = 0.0
	await _wait(10)
	await _shot(out + "/card.png")
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(path: String) -> void:
	await _wait(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
