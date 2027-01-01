extends Node
## A rough look at Mrs Burridge's room as she gets it ready for Pip (THE-449), with no town and no talk:
##   xvfb-run -a godot --path . --fixed-fps 60 --resolution 1280x720 res://scratch/strand/burridge_glimpse.tscn -- <dir>


func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	GameState.set_flag("firefly_joined", true)
	for n in [0, 3]:
		var home := BeachHome.new(null)
		home.ready_for_him = n
		add_child(home)
		home.sit(true)
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/room_%d.png" % [dir, n])
		home.queue_free()
		await get_tree().process_frame
	get_tree().quit()
