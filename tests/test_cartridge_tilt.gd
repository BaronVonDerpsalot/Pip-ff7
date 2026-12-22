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
