extends Node
## Opens the review list with a few verdicts saved, pictures the Copy row and the page after it, and reads the
## clipboard back. Run with a real display server (xvfb).

func _ready() -> void:
	ReviewList.store = ProjectSettings.globalize_path("user://copy_shot/")
	var its := ReviewList.items()
	ReviewList.record(its[0], "work", "Looks wrong", "too dark")
	ReviewList.record(its[1], "good")
	await get_tree().process_frame
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	await get_tree().create_timer(1.0).timeout
	list._open(ReviewList.Page.LIST)
	for i in list._rows.size():
		if list._rows[i]["text"] == "Copy my reviews":
			list._sel = i
	list._draw(list._title())
	await _shot("list")
	list._copy()
	await _shot("copied")
	print("CLIPBOARD ", DisplayServer.clipboard_get() == ReviewList.copy_text())
	print(DisplayServer.clipboard_get())
	get_tree().quit()


func _shot(name_: String) -> void:
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot/%s.png" % name_)
