extends Node
## The list showing one part, fresh and then finished. godot --path . res://scratch/review/part_shots.tscn -- <folder>


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	ReviewList.store = out
	await get_tree().process_frame
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	await _wait(20)
	list._open(ReviewList.Page.LIST)
	await _shot(out + "/part.png")
	for it in ReviewList.in_part("swamp"):
		ReviewList.record(it, "good")
	list._open(ReviewList.Page.LIST)
	await _shot(out + "/done.png")
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(path: String) -> void:
	await _wait(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
