extends SmokeTest
## The cartridge's tilt counts only in a game that asks for it (THE-288).


func test_knows_the_cartridge() -> void:
	check(CartridgeTilt.is_cartridge("Pip Cartridge", {}), "Bluetooth name")
	check(CartridgeTilt.is_cartridge("Controller", {"vendor_id": CartridgeTilt.SEEED}), "Seeed over USB")
	check(not CartridgeTilt.is_cartridge("Xbox Series Controller", {"vendor_id": "1118"}), "an ordinary pad")
	check(not CartridgeTilt.mapping("abc", "Pip, Cartridge", false).contains("leftx"), "sticks left out")
	check(CartridgeTilt.mapping("abc", "Pip Cartridge", true).contains("lefty:a1"), "sticks put back")


func test_only_while_a_game_asks() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var arena := (load("res://scenes/minigames/zorbing.tscn") as PackedScene).instantiate()
	tree.root.add_child(arena)
	check(CartridgeTilt.allowed(), "zorbing should listen to the tilt")
	arena.free()
	check(not CartridgeTilt.allowed(), "tilt should be muted again after zorbing")


func test_losing_the_board_mid_game_pauses() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var watch := CartridgeTilt.new()
	CartridgeTilt.pretend = 0
	tree.root.add_child(watch)
	check(watch.sign_box.visible and not watch.card.visible, "never there: a sign, no pause")
	CartridgeTilt.pretend = 1
	watch._process(0.1)
	check(not watch.sign_box.visible, "no sign while it is there")
	CartridgeTilt.pretend = 0
	watch._process(0.1)
	check(watch.card.visible and tree.paused, "gone mid-game: card and pause")
	CartridgeTilt.pretend = 1
	watch._process(0.1)
	check(not watch.card.visible and not tree.paused, "back again: on we go")
	CartridgeTilt.pretend = 0
	watch._process(0.1)
	watch._process(1.0)
	var press := InputEventJoypadButton.new()
	press.pressed = true
	watch._input(press)
	check(not watch.card.visible and not tree.paused, "a pad button carries on without it")
	watch._process(0.1)
	check(watch.sign_box.visible and not tree.paused, "the sign stays, no second pause")
	watch.free()
	CartridgeTilt.pretend = -1
