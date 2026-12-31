extends SmokeTest
## Graphics quality presets (Quality, THE-206): the first-run pick from the card's name, Max leaving a scene as it
## built it, and each lower tier only turning things down.


func test_auto_pick_from_adapter_name() -> void:
	check(Quality.pick_for_adapter("") == Quality.Tier.MAX, "headless (no name) isn't Max")
	check(Quality.pick_for_adapter("NVIDIA GeForce GTX 1050") == Quality.Tier.MAX, "GTX 1050 isn't Max")
	check(Quality.pick_for_adapter("AMD Radeon(TM) Graphics") == Quality.Tier.LOW, "integrated Radeon isn't Low")
	check(Quality.pick_for_adapter("AMD Radeon(TM) Vega 8 Graphics") == Quality.Tier.LOW, "Vega 8 isn't Low")
	check(Quality.pick_for_adapter("Intel(R) UHD Graphics 620") == Quality.Tier.LOW, "UHD 620 isn't Low")
	check(Quality.pick_for_adapter("AMD Radeon RX 6600") == Quality.Tier.MAX, "discrete RX 6600 isn't Max")
	check(Quality.pick_for_adapter("NVIDIA GeForce MX150") == Quality.Tier.MEDIUM, "MX150 isn't Medium")


func test_max_leaves_the_scene_alone_and_low_turns_down() -> void:
	var was := Quality.current()
	var env := Environment.new()
	env.glow_enabled = true
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	var cam := Camera3D.new()
	cam.far = 400.0
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_4X
	Quality.set_tier(Quality.Tier.LOW)
	Quality.register(vp, env, sun, cam)
	check(vp.msaa_3d == Viewport.MSAA_DISABLED, "Low left MSAA on")
	check(sun.shadow_enabled, "Low turned sun shadows off (they stay, smaller, so the colour matches Max)")
	check(not env.glow_enabled, "Low left glow on")
	check(is_equal_approx(sun.directional_shadow_max_distance, 40.0), "Low shadow distance %s" % sun.directional_shadow_max_distance)
	check(cam.far < 400.0, "Low left the far plane")
	check(is_equal_approx(vp.scaling_3d_scale, 0.67), "Low 3D scale %s" % vp.scaling_3d_scale)
	Quality.set_tier(Quality.Tier.MAX)
	check(vp.msaa_3d == Viewport.MSAA_4X, "Max didn't give back 4x MSAA")
	check(sun.shadow_enabled and env.glow_enabled, "Max didn't give back shadows and glow")
	# Max now trims the sun shadows to 70% of their reach (THE-227: about 1 ms for no visible change); the far plane is left alone
	check(is_equal_approx(sun.directional_shadow_max_distance, 56.0) and is_equal_approx(cam.far, 400.0), "Max shadow distance %s or far plane %s" % [sun.directional_shadow_max_distance, cam.far])
	check(is_equal_approx(vp.scaling_3d_scale, 1.0), "Max didn't give back full resolution")
	Quality.set_tier(was)
	for n in [sun, cam]:
		n.free()
	vp.free()


## A town of Tidesend: the tier turns down resolution, edges and shadows, Max is as the town was built, and the viewport is handed on as it was found.
func test_a_town_follows_the_tier_and_leaves_no_trace() -> void:
	var was := Quality.current()
	var env := Environment.new()
	env.fog_enabled = true
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	var vp := SubViewport.new()
	vp.scaling_3d_scale = 0.9
	Quality.set_tier(Quality.Tier.MEDIUM)
	for i in 2:   # Pip leaves the district and comes back
		Quality.fit(vp, env, sun)
		check(vp.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(vp.scaling_3d_scale, 0.8), "Medium edges %d, scale %s" % [vp.msaa_3d, vp.scaling_3d_scale])
		check(is_equal_approx(sun.directional_shadow_max_distance, 48.0), "Medium shadows reach %s" % sun.directional_shadow_max_distance)
	Quality.set_tier(Quality.Tier.MAX)
	check(vp.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(vp.scaling_3d_scale, 1.0), "Max edges %d, scale %s" % [vp.msaa_3d, vp.scaling_3d_scale])
	check(is_equal_approx(sun.directional_shadow_max_distance, 80.0), "Max shadows reach %s" % sun.directional_shadow_max_distance)
	check(env.fog_enabled, "the saved look of Wickwater got at the town's air")
	Quality.unfit(sun)
	check(vp.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(vp.scaling_3d_scale, 0.9), "the viewport wasn't handed on as it was found")
	Quality.set_tier(was)
	sun.free()
	vp.free()


func test_each_tier_is_no_more_than_the_next() -> void:
	for i in range(Quality.TIERS.size() - 1):
		var a: Dictionary = Quality.TIERS[i]
		var b: Dictionary = Quality.TIERS[i + 1]
		check(float(a["stream"]) == 1.0, "tier %d shortens the building load distance (buildings would pop in)" % i)
		if a["props"] != null and b["props"] != null:
			check(float(a["props"]) <= float(b["props"]), "prop distance grows with tier at %d" % i)
		if a["scale"] != null and b["scale"] != null:
			check(float(a["scale"]) <= float(b["scale"]), "3D scale grows with tier at %d" % i)
		if a["msaa"] != null and b["msaa"] != null:
			check(int(a["msaa"]) <= int(b["msaa"]), "MSAA grows with tier at %d" % i)


## The saves folder goes from one laptop to the next with quality.cfg in it: the choice made on the old card must not stick.
func test_another_card_is_picked_for_afresh() -> void:
	var gtx := "NVIDIA GeForce GTX 1050 Ti with Max-Q Design"
	var amd := "AMD Radeon(TM) Graphics"
	check(Quality.tier_for(Quality.Tier.MAX, gtx, amd, Quality.Tier.LOW) == Quality.Tier.LOW, "Max came along to a weaker card")
	check(Quality.tier_for(Quality.Tier.LOW, amd, gtx, Quality.Tier.MAX) == Quality.Tier.MAX, "Low came along to a stronger card")
	check(Quality.tier_for(Quality.Tier.HIGH, amd, amd, Quality.Tier.LOW) == Quality.Tier.HIGH, "a choice on this card was lost")
	check(Quality.tier_for(Quality.Tier.MEDIUM, gtx, gtx + "/PCIe/SSE2", Quality.Tier.MAX) == Quality.Tier.MEDIUM, "Simple graphics looked like another card")
	check(Quality.tier_for(Quality.Tier.MAX, "", amd, Quality.Tier.LOW) == Quality.Tier.LOW, "an old file's Max stuck on a weak card")
	check(Quality.tier_for(Quality.Tier.MEDIUM, "", gtx, Quality.Tier.MAX) == Quality.Tier.MEDIUM, "an old file's choice was lost")
	check(Quality.tier_for(Quality.Tier.HIGH, amd, "", Quality.Tier.MAX) == Quality.Tier.HIGH, "a run with no graphics changed the choice")


func test_options_change_the_quality() -> void:
	var was := Quality.current()
	Quality.set_tier(Quality.Tier.MEDIUM)
	var menu := OptionsMenu.open(get_tree())
	menu._show_page("picture")
	menu._choice = menu._rows.find_custom(func(r: Dictionary) -> bool: return r.name == "Picture quality")
	check(menu._choice >= 0, "no Picture quality row")
	menu._change(1)
	check(Quality.current() == Quality.Tier.HIGH, "right didn't go from Medium to High")
	menu._change(1)
	menu._change(1)
	check(Quality.current() == Quality.Tier.MAX, "right didn't stop at Max")
	menu.close()
	Quality.set_tier(was)
	await frames(2)


func test_the_game_smooths_edges_with_fxaa() -> void:
	check(get_tree().root.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA, "FXAA isn't on by default")
	for t: Dictionary in Quality.TIERS:
		check(t["msaa"] == null or int(t["msaa"]) == 0, "a quality tier turns MSAA on")
