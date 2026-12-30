extends SmokeTest
## Levels as treats (scripts/levels.gd, docs/recipes/levels.md).


func _reset() -> void:
	Combat.lab = false
	GameState.flags.erase("battle_exp")
	GameState.flags.erase("battle_level")


func _exit_tree() -> void:
	_reset()
	GameState.flags.erase("xp_test")


func test_treats_arrive_with_their_levels() -> void:
	_reset()
	check(Levels.bonks() == 1 and Levels.lolly_room() == 3 and Levels.toot_colour().a == 0.0, "level 1 has no treats")
	GameState.set_flag("battle_level", 7)
	check(Levels.bonks() == 3, "two combo treats make a triple Bonk")
	check(Levels.lolly_room() == 5, "two lolly treats make room for five")
	check(Levels.toot_colour().a > 0.0, "Toot has a colour")
	for lv in range(2, 13):
		check(Levels.treat_words(lv) != "", "level %d brings nothing to see" % lv)


func test_quests_and_games_give_experience() -> void:
	_reset()
	GameState.flags.erase("xp_test")
	Levels.earn("quest_main")
	var one := Combat.exp_total()
	check(one == roundi(Combat.exp_for(1) * 0.2), "a main quest is a fifth of the way")
	Levels.earn_once("game_first_win", "xp_test")
	var two := Combat.exp_total()
	Levels.earn_once("game_first_win", "xp_test")
	check(two > one and Combat.exp_total() == two, "a game pays the first time only")
	for i in 20:
		Levels.earn("quest_main")
	check(Combat.level() >= 4 and Combat.level() <= 6, "twenty fifths are about four levels")
