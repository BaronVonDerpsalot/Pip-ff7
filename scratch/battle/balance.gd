extends Node
## What each fight costs Pip when the autopilot plays it: health lost, his turns, wins. On its own data only.
##   godot --headless --fixed-fps 30 --path . res://scratch/battle/balance.tscn -- --groups=road_blob_and_pups,road_lone_blob --runs=20 --level=1 [--gear=wooden_sword,colander,nose_peg]

func _ready() -> void:
	var groups: PackedStringArray = []
	var runs := 20
	var level := 1
	var gear: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--groups="):
			groups = a.trim_prefix("--groups=").split(",")
		elif a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		elif a.begins_with("--level="):
			level = int(a.trim_prefix("--level="))
		elif a.begins_with("--gear="):   # ids from scaling.json's "gear": what Pip has bought and is using
			gear = a.trim_prefix("--gear=").split(",")
	Combat.autopilot = true
	Combat.lab = false
	GameSettings.set_value("hit_stop", false)
	for g in groups:
		var won := 0
		var lost_hp := 0.0
		var turns := 0
		var low := 999
		for i in runs:
			GameState.flags.clear()
			for id in gear:
				GameState.add_item(id)
				if PipWear.place_of(id) != "":
					PipWear.put_on(id)
			GameState.set_flag(Combat.FIREFLY_FLAG, true)
			GameState.set_flag("battle_level", level)
			var told := {}
			for s: Dictionary in BattleData.statuses():
				told[s["id"]] = true
			GameState.set_flag("battle_told", told)
			Combat.group = g
			var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
			var hp := Combat.max_hp()
			var last := 0.0
			add_child(fight)
			var guard := 0
			while not fight.over and guard < 20000:
				await get_tree().process_frame
				if fight.pip_atb < last - 0.5:
					turns += 1
				last = fight.pip_atb
				guard += 1
			var left := fight.pip_hp
			won += 1 if fight._all_down() else 0
			lost_hp += float(hp - left) / hp
			low = mini(low, left)
			fight.free()
			await get_tree().process_frame
		print("BAL %-26s par %2d level %2d  won %3d%%  health lost %3d%%  worst left %3d  turns %.1f  step %d" % [g, int(BattleData.group(g).get("par", 0)), level,
				roundi(100.0 * won / runs), roundi(100.0 * lost_hp / runs), low, float(turns) / runs, step(float(won) / runs, lost_hp / runs)])
	get_tree().quit()


## The ladder in docs/plans/battle-design.md, section 8: 1 to 7 by the health a win costs, 8 to 10 by how often he loses.
static func step(wins: float, lost: float) -> int:
	if wins < 0.97:
		return 8 if wins >= 0.9 else (9 if wins >= 0.75 else 10)
	var edges: Array[float] = [0.10, 0.17, 0.25, 0.33, 0.42, 0.52]
	for i in edges.size():
		if lost < edges[i]:
			return i + 1
	return 7
