extends SmokeTest
## Tidesend's four effects (TownEffects): each switch reaches its own materials and no others, and what is made while one is off starts off.


func test_switches_reach_what_is_there_and_what_comes_later() -> void:
	var was := TownEffects.on.duplicate()
	for effect: String in TownEffects.NAMES:
		TownEffects.switch(effect, true)
	var water := _paint("ripples")
	var leaves := _paint("through")
	TownEffects.add("ripples", water, "ripples", 1.0)
	TownEffects.add("through", leaves, "through", 0.8)
	check(water.get_shader_parameter("ripples") == 1.0 and leaves.get_shader_parameter("through") == 0.8, "an effect that is on isn't at its full strength")
	TownEffects.switch("ripples", false)
	check(water.get_shader_parameter("ripples") == 0.0, "the switch didn't reach the water")
	check(leaves.get_shader_parameter("through") == 0.8, "the water's switch reached the leaves")
	var later := _paint("ripples")
	TownEffects.add("ripples", later, "ripples", 1.0)
	check(later.get_shader_parameter("ripples") == 0.0, "water made while the switch is off is lit")
	TownEffects.light(Color(0.2, 0.2, 0.3))
	check(leaves.get_shader_parameter("sun_now") == Color(0.2, 0.2, 0.3), "the evening didn't reach the leaves")
	TownEffects.light(Color.WHITE)
	for effect: String in was:
		TownEffects.switch(effect, was[effect])


func test_every_effect_has_a_name_and_a_switch() -> void:
	check(TownEffects.NAMES.keys() == TownEffects.on.keys(), "the menu's names and the switches don't match")


func _paint(uniform: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nuniform float %s = 0.0;\nuniform vec3 sun_now = vec3(1.0);" % uniform
	return m
