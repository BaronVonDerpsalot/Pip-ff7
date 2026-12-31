class_name Combat
extends RefCounted
## The battle's switchboard (THE-148). Exploration hands a fight to the battle scene (scenes/combat/turn_based.tscn,
## TurnFight) with `Combat.begin(group_id, return_to)`: the screen swirls into murk, the battle plays FF7-style with
## time gauges (Pip, and from Wickwater on Firefly), and the game goes back to the screen when it's over, or to the
## last save if Pip fell. Turn-based is the direction (DECISIONS, 2026-12-09); the plan is `docs/plans/battle-design.md`.
##
## The numbers that don't belong to one foe, fart or move live here, so they can be tuned in one place. The foes,
## groups, farts, items and Firefly's moves are data files (BattleData, `docs/recipes/battle-data.md`).
##
## Progress (level, EXP, pebbles, the bag) is the run's: it lives in GameState, so a save keeps it and a game over
## takes it back to the last save's. The battle lab (BattleLab) keeps its own, so testing there never touches a run.

const TURN_SCENE := "res://scenes/combat/turn_based.tscn"
const LAB_SCENE := "res://scenes/combat/battle_lab.tscn"

## The game flag that puts Firefly in the party (set when she joins, at Wickwater).
const FIREFLY_FLAG := "firefly_joined"

# --- Pip ---

## Pip's health, FP (fart points: what fart abilities cost) and the seconds his time gauge takes to fill.
const PIP_HP := 72
const PIP_FP := 30
const PIP_ATB := 3.0

## His Bonk: damage range, chance to hit, help line.
const ATTACK := {"name": "Bonk", "dmg": Vector2i(14, 19), "hit": 0.94, "help": "Headbutt. Reliable."}
## A swing with what he has in his hand (Gear), which has its own word for it ("swing" in lines/menu.cfg). The one he goes for gets a whole
## blow and every other foe `rest` of one. It misses more than a Bonk and never comes twice.
const SWING := {"hit": 0.85, "rest": 0.45, "help": "Swing the %s. Catches everybody, but it's a bit wild."}
const DEFEND_HELP := "Curl up. Halves damage until Pip's next turn."
const RUN_HELP := "Make a dash for it. Faster foes make it harder."
const FEED_HELP := "Fart for Firefly: FP becomes Light. Keeps her glowing."
const LIMIT := {"name": "Trouser thunder", "dmg": Vector2i(60, 72),
	"help": "Pip's Limit Break. Everything he's been holding in."}

## Seconds a status lasts, in battle time (time stops while Pip picks from a list, as FF7's Wait mode).
const STINKY_TIME := 15.0
const STINKY_TICK := 2.5
const STINKY_DMG := Vector2i(4, 6)
const BUBBLE_TIME := 16.0
const MURKY_TIME := 12.0
## Bonk's chance to hit while Pip has murk in his eyes.
const MURKY_HIT := 0.5
## How much of the Limit bar a hit fills: damage over Pip's health, times this.
const LIMIT_GAIN := 1.5
## Sleepy: its gauge stops until a hit or the time runs out (Stinky's ticks don't wake it). Hypnotised: Pip's turns
## play themselves, and he may bonk himself; a hit snaps him out.
const SLEEPY_TIME := 12.0
## A Bonk on a sleeper lands this much harder.
const RUDE_AWAKENING := 1.5
const HYPNO_TIME := 12.0
## A hypnotised Pip's turn: chance he bonks a foe, else himself or he just stares.
const HYPNO_BONK := 0.45
const HYPNO_SELF := 0.3
## Stinky on Pip ticks like a foe's, a little softer.
const PIP_STINKY_DMG := Vector2i(2, 4)
## FP a Long lick takes.
const LICK_FP := 5
## Chance a fart other than Stink cloud snaps a hypnotised foe out of it.
const UNSPELL_CHANCE := 0.35

# --- Firefly (picked 2026-12-17: her own gauge, running on Light) ---

## Her Light (instead of health and gas) and the seconds her time gauge takes to fill.
const LIGHT_MAX := 40
const FIREFLY_ATB := 4.2
## Feed: FP Pip spends, Light she gets.
const FEED_FP := 8
const FEED_LIGHT := 20
## The chance a foe picks her, not Pip, for a move that hurts; her Light drops by the damage times LIGHT_DRAIN.
const FIREFLY_TARGETED := 0.25
const LIGHT_DRAIN := 0.6
## Flash: how far back it knocks a foe's gauge, and the chance it breaks a hypnotised foe's spell.
const FLASH_KNOCKBACK := 0.7
const FLASH_FREES := 0.5

# --- Timing a fart (section 7 of the plan) ---

## How a timed tap on a fart move went: "perfect", "good" or "miss". Only Toot in a road fight has the tap (TurnFight._toot); the rest are "good".
const GRADES := ["perfect", "good", "miss"]
## What each grade does to the damage, to the cloud's size, and to the Limit bar (as a fraction of the bar).
const GRADE_DAMAGE := {"perfect": 1.4, "good": 1.0, "miss": 0.5}
const GRADE_CLOUD := {"perfect": 1.4, "good": 1.0, "miss": 0.7}
const GRADE_LIMIT := {"perfect": 0.08, "good": 0.0, "miss": 0.0}

# --- Treat buffs ---

## Haste: how much faster Pip's time gauge fills. Regen: health back every REGEN_TICK seconds. Slow: how much
## slower a foe's gauge fills (brain freeze).
const HASTE := 1.6
const REGEN_HP := 5
const REGEN_TICK := 3.0
const SLOWED := 0.4
## Hot sauce drop: the next fart's damage is multiplied by this.
const POWER_UP := 2.0
## Pong salts bring Pip back with this fraction of his health (the item's own "revive" says; this is the fallback).
const REVIVE_FRACTION := 0.25

# --- Explaining the fight ---

## The victory tune: a fanfare, then a bit that goes round from VICTORY_LOOP seconds in (tools/music/make_victory.py).
const VICTORY := "res://assets/music/victory/victory.ogg"
const VICTORY_LOOP := 8.0


## How many of Pip's turns a status lasts, 0 for one with no set length.
static func turns_of(status: String) -> int:
	var seconds: float = {"murky": MURKY_TIME, "stinky": STINKY_TIME, "foe_stinky": STINKY_TIME, "bubble": BUBBLE_TIME,
			"sleepy": SLEEPY_TIME, "foe_sleepy": SLEEPY_TIME, "hypno": HYPNO_TIME}.get(status, 0.0)
	return roundi(seconds / PIP_ATB)


## Whether the player has yet to have this status's card. Asking marks it told, for good: losing a fight, loading a
## save or jumping to a review item doesn't bring it back, only New game does (the lab keeps its own list).
static func first_time(status: String) -> bool:
	if not lab:
		GameSettings.ensure()
	var told: Dictionary = lab_told if lab else GameSettings.fight_cards
	if told.has(status) or (not lab and (GameState.get_flag("battle_told", {}) as Dictionary).has(status)):
		return false
	told[status] = true
	if not lab:
		GameSettings.save()
	return true


## Somebody new is playing (New game), or a test wants the cards back.
static func forget_cards() -> void:
	GameSettings.ensure()
	GameSettings.fight_cards.clear()
	GameState.flags.erase("battle_told")
	GameSettings.save()


# --- Running ---

## The chance Pip gets away: this, plus RUN_PER_SECOND for each second his gauge is quicker than the foes' average,
## plus RUN_RETRY for each try that failed, kept between RUN_MIN and RUN_MAX.
const RUN_BASE := 0.5
const RUN_PER_SECOND := 0.1
const RUN_RETRY := 0.15
const RUN_MIN := 0.2
const RUN_MAX := 0.95

# --- Levels: what each one adds, and the EXP it takes to reach the next ---

## What a level adds, and the treat it brings, are Levels' (data/battle/scaling.json).
## The levels stop here (the plan: par reaches about 14 at the general, the rest is for grinders).
const LEVEL_CAP := 30

# --- Encounter state (set by `begin`, read by TurnFight) ---

## The fight is played on top of the town (RoadFight): it says how it ended and stays put, and Pip's health and FP
## carry over from the road's last fight (the flags `battle_hp` and `battle_fp`, full when unset).
static var on_top := false
## The spot in the world the fight stands on, {"ground": Callable, "at": Vector2} (BattleStage); empty for a painting.
static var place := {}
## Who gets the first turn: "pip", "foes" or "" for the usual start.
static var first := ""
## Which group the next fight is against (a key of BattleData's groups).
static var group := "road_lone_blob"
## Where to send Pip back to after a fight: the screen's path and where he stood.
static var return_to := ""
static var return_at := Vector2.ZERO
## How the last fight ended, for the screen to show when he's back: "won", "freed", "ran", "lost" or "".
static var last_result := ""
## What the last victory gave (the lab shows it): result, foes, exp, pebbles, items, levels.
static var last_rewards := {}

## The battle lab's fights keep their own progress and never send Pip to the last save.
static var lab := false
## Tests and screenshot probes: the fight picks its own commands and presses A at the prompts.
static var autopilot := false
static var lab_firefly := true
## The lab knows every fart and Firefly move, as the lab's progress isn't the story's.
static var lab_level := 1
static var lab_exp := 0
static var lab_pebbles := 0
static var lab_bag := {}
static var lab_keepsakes := {}
static var lab_told := {}


## Swirls into a battle against `group_id` (a key of BattleData's groups); `back_to` is the screen's path, which the
## battle returns to (set `return_at` first to put Pip somewhere else). From the lab, set `Combat.lab` first.
static func begin(group_id: String, back_to := "") -> void:
	group = group_id
	return_to = back_to
	rumble(0.3, 0.6, 0.2)
	ScreenChanger.go(TURN_SCENE, &"", ScreenChanger.Style.MURK_SWIRL)


## Whether Firefly fights beside Pip in this battle.
static func firefly_in() -> bool:
	return lab_firefly if lab else bool(GameState.get_flag(FIREFLY_FLAG))


# --- Pip's and Firefly's moves, as the run knows them ---

## Pip's farts he knows: those learned from the start, or whose flag `fart_<id>` is set (the lab knows them all).
static func farts() -> Array:
	var out: Array = []
	for f: Dictionary in BattleData.farts():
		if lab or f["learned"] == "start" or GameState.get_flag("fart_" + String(f["id"])):
			out.append(f)
	return out


## Firefly's moves she knows, the same way (flag `glow_<id>`).
static func firefly_moves() -> Array:
	var out: Array = []
	for m: Dictionary in BattleData.firefly_moves():
		if lab or m["learned"] == "start" or GameState.get_flag("glow_" + String(m["id"])):
			out.append(m)
	return out


## The items Pip can use in a fight: every item in items.json (greyed out at none).
static func items() -> Array:
	return BattleData.items()


# --- Progress: the run's, or the lab's ---

static func level() -> int:
	return lab_level if lab else clampi(int(GameState.get_flag("battle_level", 1)), 1, LEVEL_CAP)


static func exp_total() -> int:
	return lab_exp if lab else int(GameState.get_flag("battle_exp", 0))


static func pebbles() -> int:
	return lab_pebbles if lab else GameState.pebbles


static func max_hp() -> int:
	return PIP_HP + (level() - 1) * Levels.per("hp_per_level")


static func max_fp() -> int:
	return PIP_FP + (level() - 1) * Levels.per("fp_per_level")


static func light_max() -> int:
	return LIGHT_MAX + (level() - 1) * Levels.per("light_per_level")


## What Pip's Bonk gets on top of the dice: his level, and whatever he has in his hand (Gear).
static func bonk_bonus() -> int:
	return level_bonk() + Gear.bonk()


static func level_bonk() -> int:
	return (level() - 1) * Levels.per("bonk_per_level")


## EXP needed to go from level `lv` to the next.
static func exp_for(lv: int) -> int:
	return int(round(40.0 * pow(lv, 1.5)))


## EXP since the current level started.
static func exp_into_level() -> int:
	var spent := 0
	for lv in range(1, level()):
		spent += exp_for(lv)
	return exp_total() - spent


## Adds EXP and pebbles to the progress, levelling up as far as the EXP goes. Returns how many levels it gained.
static func add_rewards(exp_gain: int, pebble_gain: int) -> int:
	var old := level()
	var total := exp_total() + exp_gain
	var lv := old
	var spent := 0
	for l in range(1, lv):
		spent += exp_for(l)
	while lv < LEVEL_CAP and total - spent >= exp_for(lv):
		spent += exp_for(lv)
		lv += 1
	if lab:
		lab_exp = total
		lab_level = lv
		lab_pebbles += pebble_gain
	else:
		GameState.set_flag("battle_exp", total)
		GameState.set_flag("battle_level", lv)
		GameState.pebbles += pebble_gain
	return lv - old


## How many of an item Pip carries.
static func item_count(id: String) -> int:
	return int(lab_bag.get(id, 0)) if lab else GameState.item_count(id)


static func add_item(id: String, count := 1) -> void:
	if lab:
		lab_bag[id] = int(lab_bag.get(id, 0)) + count
	else:
		GameState.add_item(id, count)


static func use_item(id: String) -> void:
	if lab:
		lab_bag[id] = maxi(int(lab_bag.get(id, 0)) - 1, 0)
	else:
		GameState.remove_item(id)


## A keepsake (a drop that isn't an item: Murk bead and so on); they're collectables with no stats.
static func add_keepsake(name: String) -> void:
	if lab:
		lab_keepsakes[name] = int(lab_keepsakes.get(name, 0)) + 1
		return
	var kept: Dictionary = (GameState.get_flag("battle_keepsakes", {}) as Dictionary).duplicate()
	kept[name] = int(kept.get(name, 0)) + 1
	GameState.set_flag("battle_keepsakes", kept)


static func keepsakes() -> Dictionary:
	return lab_keepsakes if lab else GameState.get_flag("battle_keepsakes", {})


## Starts the lab's run over: level 1, an empty purse, the starting bag.
static func reset_lab() -> void:
	lab_level = 1
	lab_exp = 0
	lab_pebbles = 0
	lab_bag.clear()
	lab_keepsakes.clear()
	lab_told.clear()
	last_rewards = {}
	for it: Dictionary in BattleData.items():
		lab_bag[it["id"]] = int(it["count"])


static func item_name(id: String) -> String:
	var it := BattleData.item(id)
	return String(it.get("name", id))


# --- Rules that are plain numbers (so the tests can check them) ---

## The chance Pip gets away from foes whose gauges take `foe_atb_avg` seconds on average, after `tries` failed ones.
static func run_chance(foe_atb_avg: float, tries := 0) -> float:
	return clampf(RUN_BASE + (foe_atb_avg - PIP_ATB) * RUN_PER_SECOND + tries * RUN_RETRY, RUN_MIN, RUN_MAX)


## Light Firefly loses when a foe's move of `dmg` lands on her, never more than she has.
static func light_drain(dmg: int, light: int) -> int:
	return mini(maxi(roundi(dmg * LIGHT_DRAIN), 1), light)


## The damage a Firefly move does to a foe: its `dmg_murk` range against a murk foe, its `dmg` range otherwise.
static func firefly_damage(move: Dictionary, foe_tags: Array) -> Vector2i:
	if "murk" in foe_tags and move.has("dmg_murk"):
		return BattleData.range_of(move["dmg_murk"])
	return BattleData.range_of(move.get("dmg", [0, 0]))


## A fart's damage after its timing grade (never below 1 when it did any).
static func graded(dmg: int, grade: String) -> int:
	if dmg <= 0:
		return 0
	return maxi(roundi(dmg * float(GRADE_DAMAGE.get(grade, 1.0))), 1)


## The Light a Feed gives: its amount, never past her maximum. 0 when she's full.
static func feed_gain(light: int, light_top := LIGHT_MAX) -> int:
	return mini(FEED_LIGHT, light_top - light)


# --- The fight's result: game over or back to the screen ---

## Where a lost fight goes: the newest save (the title screen's Continue), or the title screen with none.
static func game_over() -> void:
	var slot := SaveGame.latest()
	if slot >= 0 and SaveGame.load_slot(slot):
		return
	ScreenChanger.go("res://scenes/title_screen.tscn", &"")


# --- Backdrops ---

## Battle backdrops, one folder per area (assets/combat/backdrops/<area>/*.jpg), painted from above at about
## 45 degrees with an open clearing in the middle (the RunPod battle backdrops). A battle picks one of its
## area's at random; an area with none falls back to the marsh painting (see AREA_BY_PREFIX).
const BACKDROPS := "res://assets/combat/backdrops"

## Which battle backdrop folder each screen-id prefix uses. m1 is the opening marsh, h1 the first village, h2 and
## h3 their hubs, r12 and r23 the roads between. h4 and r34 have no painting of their own yet, so they borrow the
## nearest one; anything else (fb, unknown) falls back to the marsh.
const AREA_BY_PREFIX := {
	"m1": "marsh", "h1": "village", "h2": "hub2", "h3": "hub3", "h4": "hub3",
	"r12": "road12", "r23": "road23", "r34": "road23",
}


## The backdrop folder for a screen: the slice's marsh, stream and boardwalk (and the spike) are "marsh"; any
## other screen takes its id prefix's area, or "marsh" if that has none.
static func area_of(screen_path: String) -> String:
	var id := screen_path.get_file().get_basename()
	if id in ["marsh", "marsh_wide", "stream", "boardwalk", "combat_spike", ""]:
		return "marsh"
	return AREA_BY_PREFIX.get(id.get_slice("_", 0), "marsh")


## A backdrop for a battle started from screen_path (or the group's own `backdrop` area): one of the area's at
## random, else the marsh's, else null.
static func backdrop_for(screen_path: String, area_override := "") -> Texture2D:
	for area: String in [area_override if area_override != "" else area_of(screen_path), "marsh"]:
		var dir := BACKDROPS.path_join(area)
		var found: Array[String] = []
		for file in ResourceLoader.list_directory(dir):
			if file.get_extension() in ["jpg", "png", "webp"]:
				found.append(dir.path_join(file))
		if not found.is_empty():
			return load(found.pick_random()) as Texture2D
	return null


## Ground distance between two feet positions on a screen, in Pip-heights at `at`'s depth (as Villager measures).
static func ground_distance(screen: Screen, from: Vector2, to: Vector2, vertical_factor: float) -> float:
	var d := to - from
	d.y /= vertical_factor
	var h := screen.height_at(from.y) if screen != null else 245.0
	return d.length() / h


## A one-off rumble on every pad: [weak, strong, seconds], scaled by the Rumble setting (Feel).
static func rumble(weak: float, strong: float, seconds: float) -> void:
	Feel.vibrate(weak, strong, seconds)
