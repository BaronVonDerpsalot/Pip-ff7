extends Node3D
## The faces of The Divide's people in the talk window, taken from their own bodies in the game (THE-356). Run by hand after changing how one looks:
##   xvfb-run -a godot --path . --rendering-method gl_compatibility tools/portraits/divide_folk.tscn     writes assets/portraits/<who>.png
## name: [who (as DivideFolk.person), how far up the picture's middle is (of their height), how much of their height it shows, turned by]
const FACES := {
	"archduke": [DivideFolk.DUKE, 0.96, 0.62, 0.4],
	"duchess": [DivideFolk.DUCHESS, 0.93, 0.85, -0.35],
	"archduke_swirl": [DivideFolk.DUKE, 0.96, 0.62, 0.4],   # the murk in their eyes
	"duchess_swirl": [DivideFolk.DUCHESS, 0.93, 0.85, -0.35],
	"tansley": [DivideFolk.TANSLEY, 0.96, 0.62, -0.35],
	"pobble": [DivideFolk.POBBLE, 0.93, 0.85, 0.35],
	"tolliver": [DivideFolk.TOLLIVER, 0.84, 0.46, 0.35],
	"dilly": [DivideFolk.DILLY, 0.87, 0.5, 0.35],
	"orrin": [DivideFolk.ORRIN, 0.86, 0.62, 0.4],
	"maudie": [DivideFolk.MAUDIE, 0.86, 0.66, -0.4],
	"nettle": [DivideFolk.NETTLE, 0.74, 0.7, 0.3],
	"plashett": [DivideFolk.PLASHETT, 0.86, 0.6, 0.5],
	"captain_oakes": [DivideFolk.OAKES, 0.9, 0.5, -0.4],
	"pell": [DivideFolk.PELL, 0.82, 0.55, 0.4],
	"cuthbert": [DivideFolk.CUTHBERT, 0.9, 0.52, -0.35],
	"posy": [PosyCart.WHO, 0.7, 0.75, 0.35],
	"tad": [DivideFolk.TAD, 0.80, 0.38, 0.35],
	"mudge": [{"creature": "frog_child_bright"}, 0.72, 0.72, 0.3],
	"another_mudge": [{"creature": "frog_child_bright"}, 0.72, 0.72, -0.4],
	"anatole": [DivideWays.ANATOLE, 0.86, 0.5, 0.45],
	"odile": [DivideWays.ODILE, 0.86, 0.62, -0.35],
	"bastien": [DivideWays.BASTIEN, 0.8, 0.72, 0.45],
	"mr_anand": [DivideWays.ANAND, 0.84, 0.5, 0.45],
	"mrs_pillai": [DivideWays.PILLAI, 0.82, 0.62, -0.35],
	"kamala": [DivideWays.KAMALA, 0.84, 0.62, 0.45],
	"pennick": [StrandFolk.PENNICK, 0.74, 0.86, 0.1],
	"larkin": [StrandFolk.LARKIN, 0.9, 0.62, 0.35],
	"twill": [StrandFolk.TWILL, 0.78, 0.75, 0.3],
	"tuffet": [StrandFolk.TUFFET, 0.85, 0.7, -0.3],
	"mossop": [StrandFolk.MOSSOP, 0.76, 0.72, 0.3],
	"burridge": [StrandFolk.BURRIDGE, 0.8, 0.66, -0.3],
	"stiles": [DivideFolk.DUKES_MAN, 0.88, 0.76, 0.35],
	"minnow": [DivideFolk.DUCHESSS_MAID, 0.88, 0.8, -0.35],
	"mr_peel": [QuayFolk.PEEL, 0.74, 0.86, 0.1],
	"mr_plumb": [QuayFolk.PLUMB, 0.84, 0.62, 0.35],
	"mrs_plumb": [QuayFolk.PLUMB_LADY, 0.84, 0.62, -0.35],
	"hesper": [QuayFolk.HESPER, 0.8, 0.7, 0.3],
	"mrs_keel": [QuayFolk.KEEL, 0.82, 0.66, 0.3],
	"mr_bunting": [StrandHelping.BUNTING, 0.74, 0.74, 0.3],
	"mr_wadley": [StrandHelping.WADLEY, 0.74, 0.62, 0.3],
	"dot": [StrandHelping.DOT, 0.8, 0.66, 0.3],
	"mr_hobday": [QuayHelping.HOBDAY, 0.76, 0.66, 0.35],
	"captain_pugh": [QuayHelping.PUGH, 0.78, 0.7, -0.3],
	"small_bat": [QuayHelping.BAT, 0.70, 0.8, -0.3],
	"other_pip": [QuayHelping.BAT, 0.70, 0.8, 0.3],
	"tibbs": [ReachHelping.TIBBS, 0.84, 0.56, 0.35],
	"desmond": [ReachHelping.DESMOND, 0.78, 0.66, -0.3],
	"mr_pellow": [CypressHelping.PELLOW, 0.74, 0.7, 0.35],
	"mrs_joist": [CypressHelping.JOIST, 0.76, 0.68, -0.3],
	"inspector_grice": [SluiceHelping.GRICE, 0.76, 0.7, 0.3],
	"miss_treadle": [SluiceHelping.TREADLE, 0.8, 0.64, -0.3],
	"mr_bundle": [MarketHelping.BUNDLE, 0.78, 0.66, 0.35],
	"ern": [MarketHelping.ERN, 0.78, 0.66, 0.35],
	"stan": [MarketHelping.STAN, 0.76, 0.66, -0.35],
	"mrs_tidewell": [SunkenHelping.TIDEWELL, 0.78, 0.7, -0.3],
	"bartle": [SunkenHelping.BARTLE, 0.78, 0.7, 0.3],
	"ted": [WildHelping.TED, 0.74, 0.7, 0.35],
	"olive": [WildHelping.OLIVE, 0.8, 0.6, -0.3],
	"tortoise": [WildHelping.TORTOISE, 0.8, 0.66, 0.35],
	"painter": [WildHelping.MOLE, 0.76, 0.68, -0.3],
	"first_snail": [WildHelping.SNAIL, 0.78, 0.7, -0.3],
	"second_snail": [WildHelping.SNAIL_2, 0.78, 0.7, -0.3],
	"smallest_mudge": [{"creature": "tadpole"}, 0.6, 1.1, 0.3],
}


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfe0d8")
	add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(400, 400)
	var only := OS.get_cmdline_user_args()   # names, or none for everybody
	for id: String in FACES:
		if not only.is_empty() and not id in only:
			continue
		var f: Array = FACES[id]
		var body := DivideFolk.body_for(f[0])
		body.action = "idle"
		body.rotation.y = f[3]
		add_child(body)
		DivideFolk.dress(body, f[0])
		if id == "desmond":
			ReachHelping._paint_gold(body)
		if id.ends_with("_swirl"):
			body.show_swirl(true)
			for i in 4:
				await get_tree().process_frame
		body.set_process(false)
		body._process(0.4)
		var tall := body.height
		var skel := body._skeleton
		var head := skel.find_bone("Head") if skel != null else -1
		var mid := (skel.global_transform * skel.get_bone_global_pose(head)).origin if head >= 0 else Vector3.ZERO
		cam.size = tall * float(f[2])
		cam.position = Vector3(mid.x, tall * float(f[1]), 6)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://assets/portraits/%s.png" % id)
		body.free()
	if only.is_empty() or "bix" in only:   # a crab in a teapot: no creature, and mostly teapot
		var pot := BeachThings.make("teapot", 0.72, 0.014, 50.0)
		var crab := BeachThings.make("bix", 0.42, 0.012, 50.0)
		crab.position.z = 0.34
		var him := Node3D.new()
		him.add_child(pot)
		him.add_child(crab)
		him.rotation.y = -0.35
		add_child(him)
		cam.size = 0.74
		cam.position = Vector3(0, 0.3, 6)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://assets/portraits/bix.png")
	get_tree().quit()
