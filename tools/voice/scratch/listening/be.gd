extends SceneTree
# Renders the lines with Babble Engine. args: lines.json outdir
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var lines: Array = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var voices := {"tad": {"style": "sim", "voice": "hank"}, "firefly": {"style": "sim", "voice": "lottie"}}
	for l in lines:
		var o: Dictionary = voices[l[1]].duplicate()
		o.seed = hash(l[0]) % 100000
		var r: Dictionary = load("res://addons/babble_engine/babble_engine.gd").render(l[2], o)
		var f := FileAccess.open(a[1] + "/" + l[0] + ".f32", FileAccess.WRITE)
		f.store_buffer((r.pcm as PackedFloat32Array).to_byte_array())
		print(l[0], " ", r.duration)
	quit()
