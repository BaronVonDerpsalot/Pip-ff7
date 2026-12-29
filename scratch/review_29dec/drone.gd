extends SceneTree
## Saves one loud few seconds of Tad's engine to listen to: -s res://scratch/review_29dec/drone.gd -- out.wav
func _init() -> void:
	var one := preload("res://scripts/towns/tad_day.gd")._drone()
	var many := PackedFloat32Array()
	for i in 4:
		many.append_array(one)
	var wav: AudioStreamWAV = preload("res://scripts/towns/tad_day.gd")._wave(many)
	wav.save_to_wav(OS.get_cmdline_user_args()[0])
	var top := 0.0
	for v in one:
		top = maxf(top, absf(v))
	print("peak ", top, " join step ", absf(one[0] - one[-1]))
	quit()
