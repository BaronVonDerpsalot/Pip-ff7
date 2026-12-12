class_name DebugTips
extends RefCounted
## One plain-words tip for each setting the debug menu lists on its own (the exported settings of the shader lab,
## weather, Pip, the fart system and the music). The menu shows the tip of the selected row at the bottom.
## A setting with no entry here gets a generic line, so a new setting still works; add its tip when you add it.

const TIPS := {
	# Pip
	"speed": "How fast Pip walks, in Pip-heights per second.",
	"run_speed": "How fast Pip runs (toggle with L3 or Shift).",
	"creep_speed": "How fast Pip creeps when you push the stick only a little (or hold C).",
	"creep_below": "How far the stick must be pushed before creeping turns into walking (0 to 1).",
	"vertical_factor": "Slows walking up and down the screen, because depth is foreshortened. 1 = no slowing.",
	"light_strength": "How much of the screen's light Pip takes on where he stands (0 none, 1 fully).",
	"light_spread": "How much that light differs between his feet and his head.",
	"fart_time": "Seconds a fart holds him still, when his model has no fart animation to time it.",
	"fart_release_at": "Seconds into the fart animation before the puff, sound and villagers' reaction happen.",
	"sit_after": "Seconds left alone before Pip sits down. 0 skips this stage.",
	"lie_after": "Seconds left alone before Pip lies back. 0 skips this stage.",
	"sink_after": "Seconds left alone before Pip sinks into the marsh. 0 = he never does.",
	"snore_after": "Seconds after he lies down before he falls asleep and snores. 0 = off.",
	"live_3d": "How Pip is drawn: 1 live 3D with outline, 0 old sprites, 2 edge lines, 3 both.",
	"fart_rumble": "How hard a fart rumbles the pad (0 = none).",
	"fart_shake": "How hard a fart shakes the screen (0 to 1).",
	"fart_hold": "Seconds the game freezes on a fart (the hit-stop).",
	"fart_system": "Gas meter, charged farts and combos on or off for this screen.",
	# Fart power and the gas meter
	"enabled": "The whole fart system on or off.",
	"combo_window": "Seconds after a fart in which pressing fart again carries the combo on.",
	"sitting_refill": "How many times faster gas refills while Pip sits or lies down.",
	"dash_heights": "How far Jet Dash shoots him forward, in Pip-heights.",
	"dash_time": "Seconds a Jet Dash lasts.",
	"max_power": "The most power a fart can have, however big the combo.",
	"capacity": "How much gas the meter holds.",
	"gas": "Gas in the meter right now.",
	"refill_per_second": "Gas that comes back each second. 0 = it never refills by itself.",
	# Stylized grass (overworld trial)
	"blades": "Most blades alive at once around Pip. This is the frame cost: raise it only if the PC copes.",
	"density": "Share of those blades drawn (1 all, 0.5 half). Thins the grass without re-laying it.",
	"radius": "How far from Pip the grass reaches, in map units.",
	"blade_height": "Height of a blade in map units (Pip is 1.6).",
	"blade_width": "Width of a blade in map units.",
	"wind_amount": "How hard the wind bends the blades (0 still, 1 as shipped, 4 a gale).",
	"wind_speed": "How fast the wind pattern drifts across the grass.",
	"grass_on": "The stylized grass on the overworld, on or off. Off by default; a look trial, not a decision.",
	"yellowness": "Colour: cooler blue-green on the left, warmer yellow-green on the right.",
	"brightness": "How light the leaves are (1 as drawn).",
	"highlights": "Share of blades with a lighter highlight colour.",
	"edge_mode": "Blade edge: 0 soft see-through, 1 dithered dots, 2 hard cut.",
	"rescatter_after": "How far Pip walks before the blades are laid out around him again.",
	# Music
	"volume_db": "The whole track's volume in decibels (0 is full, lower is quieter).",
	"rise_speed": "How fast the music climbs to a higher intensity, in levels per second.",
	"fall_speed": "How fast the music eases back to a lower intensity, in levels per second.",
	# Weather
	"hour": "Hour of the day, 0 to 24. 12 is midday, how the paintings look.",
	"clock_running": "The clock moves on its own, a whole day every Day minutes.",
	"day_minutes": "Real minutes one game day takes when the clock runs.",
	"auto_weather": "Picks new weather by itself every few game hours.",
	"change_seconds": "Seconds a change of weather takes to roll in.",
	"rain": "How hard it rains, 0 to 1.",
	"fog": "How thick the fog is, 0 to 1.",
	"overcast": "Grey, shadowless light: the sun behind cloud.",
	"clouds": "Drifting cloud shadows, 0 to 1.",
	"wind": "Wind gusts through the reeds and fronds, 0 to 1.",
	# Shader lab
	"cloud_shadows": "Soft patches of cloud shade drifting over the ground.",
	"wind_gusts": "A gust rolls across the screen and bends the reeds.",
	"water_sparkle": "Sharp twinkles where the sun catches the ponds.",
	"hollow_mist": "Low mist over the far water and hollows.",
	"mist_thickness": "How thick that mist is, 0 to 1.",
	"gust_period": "Seconds between gusts.",
	"sun_rim": "A bright edge on Pip and the mole, on the side facing the sun.",
	"ground_bounce": "The ground's colour reflected up onto their lower half.",
	"painterly": "A brush-stroke filter on the models, to sit closer to the painting.",
	"painterly_radius": "Pixels of brush: bigger is broader strokes.",
	"time_of_day": "0 as painted, 0.5 golden evening, 1 night, for this screen.",
	"cycle_time": "Runs time of day from day to night and back by itself.",
	"cycle_seconds": "Seconds that day-to-night cycle takes.",
	"rain_drops": "How many rain streaks fall (0 none, 1 normal, 4 downpour).",
	"rain_opacity": "How strongly the rain streaks show.",
	"rain_streak_length": "How long each rain streak is.",
	"murk": "Murk spreading like ink from the mole, 0 none, 1 the whole screen.",
	"murk_spreading": "Murk spreads out and draws back by itself.",
	"murk_seconds": "Seconds that murk spread takes.",
	"follow_weather": "This screen follows the game's clock and weather.",
	"time_source": "Where this screen's time of day comes from: Auto, the Clock, or This screen.",
	"exit_transition": "How Pip leaves this screen: plain fade or watercolour bleed.",
	"play_battle_swirl": "Plays the murk swirl into battle and back.",
}


## The tip for a setting, with how to change it when it's a number.
static func tip(prop: String) -> String:
	if TIPS.has(prop):
		return TIPS[prop]
	return "The %s setting. (No tip written for it yet.)" % prop.capitalize().to_lower()
