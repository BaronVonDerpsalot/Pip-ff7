class_name OverworldLooks
extends RefCounted
## The overworld's four region looks (THE-145, DECISIONS 2026-12-17): the land around each region wears its light,
## colours and mood, and they cross-fade by where Pip stands. The light follows the region as a mood, not a clock:
## Wickwater golden late afternoon, Tidesend hazy morning, Tendwell high-summer noon, Lowmere overcast.
## A biome with no region of its own is named "a+b" by OverworldLayout and gets an even blend of two looks.

const NAMES: Array[String] = ["wickwater", "tidesend", "tendwell", "lowmere"]

const LOOKS := {
	"wickwater": {
		"ground_a": Color(0.20, 0.46, 0.17), "ground_b": Color(0.34, 0.56, 0.20), "hill": Color(0.24, 0.40, 0.16),
		"road": Color(0.64, 0.47, 0.28),
		"sun_colour": Color(1.0, 0.86, 0.66), "sun_energy": 1.05, "sun_pitch": -32.0, "sun_yaw": -55.0,
		"ambient": Color(0.62, 0.50, 0.52), "ambient_energy": 0.42,
		"fog": Color(0.95, 0.78, 0.56), "fog_density": 0.006,
		"saturation": 1.0, "contrast": 1.06, "exposure": 0.9,
		"mote": Color(1.0, 0.85, 0.40, 0.8), "mote_size": 0.16, "mote_speed": 0.5, "mote_rise": 0.15,
	},
	"tidesend": {
		"ground_a": Color(0.26, 0.42, 0.30), "ground_b": Color(0.34, 0.50, 0.38), "hill": Color(0.16, 0.30, 0.22),
		"road": Color(0.44, 0.36, 0.26),
		"sun_colour": Color(0.90, 0.95, 0.92), "sun_energy": 0.8, "sun_pitch": -34.0, "sun_yaw": 40.0,
		"ambient": Color(0.55, 0.65, 0.62), "ambient_energy": 0.55,
		"fog": Color(0.74, 0.84, 0.80), "fog_density": 0.007,
		"saturation": 0.88, "contrast": 0.98, "exposure": 0.95,
		"mote": Color(0.85, 0.95, 0.9, 0.22), "mote_size": 2.2, "mote_speed": 0.25, "mote_rise": 0.05,
	},
	"tendwell": {
		"ground_a": Color(0.25, 0.44, 0.14), "ground_b": Color(0.38, 0.52, 0.17), "hill": Color(0.28, 0.46, 0.14),
		"road": Color(0.68, 0.56, 0.36),
		"sun_colour": Color(1.0, 0.98, 0.92), "sun_energy": 1.2, "sun_pitch": -62.0, "sun_yaw": -20.0,
		"ambient": Color(0.55, 0.62, 0.78), "ambient_energy": 0.42,
		"fog": Color(0.78, 0.88, 1.0), "fog_density": 0.003,
		"saturation": 1.08, "contrast": 1.08, "exposure": 0.72,
		"mote": Color(1.0, 1.0, 0.85, 0.75), "mote_size": 0.12, "mote_speed": 0.7, "mote_rise": 0.1,
	},
	"lowmere": {
		"ground_a": Color(0.30, 0.38, 0.30), "ground_b": Color(0.38, 0.44, 0.36), "hill": Color(0.24, 0.28, 0.26),
		"road": Color(0.40, 0.38, 0.38),
		"sun_colour": Color(0.78, 0.82, 0.92), "sun_energy": 0.4, "sun_pitch": -50.0, "sun_yaw": 0.0,
		"ambient": Color(0.62, 0.66, 0.74), "ambient_energy": 0.7,
		"fog": Color(0.58, 0.60, 0.68), "fog_density": 0.009,
		"saturation": 0.78, "contrast": 1.02, "exposure": 1.0,
		"mote": Color(0.55, 0.40, 0.70, 0.3), "mote_size": 1.8, "mote_speed": 0.3, "mote_rise": 0.45,
	},
}


## The four looks' weights at a point, in `NAMES` order, from the biome weights (a biome named "a+b" counts half
## for each).
static func region_weights(lay: OverworldLayout, x: float, z: float) -> Vector4:
	var bw := lay.biome_weights(x, z)
	var out := Vector4.ZERO
	for i in bw.size():
		if bw[i] <= 0.0:
			continue
		var parts := lay.biome_look[i].split("+")
		for part in parts:
			var k := NAMES.find(part)
			if k >= 0:
				out[k] += bw[i] / float(parts.size())
	var total := out.x + out.y + out.z + out.w
	return out / total if total > 0.0001 else Vector4(1, 0, 0, 0)


## The blended look for four weights.
static func blend(w: Vector4) -> Dictionary:
	var out := {}
	for key: String in LOOKS["wickwater"]:
		var first: Variant = LOOKS["wickwater"][key]
		if first is Color:
			var c := Color(0, 0, 0, 0)
			for k in 4:
				c += (LOOKS[NAMES[k]][key] as Color) * w[k]
			out[key] = c
		else:
			var f := 0.0
			for k in 4:
				f += float(LOOKS[NAMES[k]][key]) * w[k]
			out[key] = f
	return out
