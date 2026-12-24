class_name NightFilm
extends Node3D
## What the night does while Pip plays his own song on the Green (NightPiano, `== night_piano`): five minutes of it, cut to the bars.
## A velvet curtain comes down behind him and opens on the moon; the notes wind up out of the strings; and by and by the piano, with
## the bit of grass it stands on, leaves the ground. It goes up among paper lanterns, through the cloud, sails on it, and for the
## loudest part has everything there is: then it all goes quiet, the stars draw a leaf, and he comes home before the last few notes.
## Nothing here is pressed and nothing is heard: it is told the time in the song and shows what belongs there, so any moment can be
## looked at by itself. Everything is in the piano's own space, which goes up with it (`aloft`). How-to: docs/recipes/night-piano.md.

## The song this is cut to: 100 beats a minute, four to a bar, and how long it is.
const BAR := 2.4
const BARS := 133.0
## Where the cloud lies, metres over the Green, and how thick it is to go through.
const CLOUD := 58.0
const THICK := 7.0
const LANTERNS := 640
const NOTES := 760
const PETALS := 520
const BURSTS := 14
const HEART := Vector3(0.1, 0.92, -0.2)
const LANTERN_WARM := Color("ffd9ac")

## Each number of the film by bar: it goes smoothly from one to the next.
const TRACKS := {
	"aloft": [[40.0, 0.0], [44.0, 2.4], [48.0, 13.0], [54.0, 24.0], [60.5, 40.0], [63.2, 57.5], [65.0, 60.4], [96.0, 60.4], [104.0, 61.2], [107.0, 60.0], [109.0, 44.0], [113.0, 12.0], [116.0, 0.0]],
	"come": [[3.9, 0.0], [4.0, 1.0]],
	"stars": [[4.0, 0.35], [12.0, 0.9], [44.0, 0.8], [62.0, 0.7], [66.0, 1.0], [86.0, 0.9], [95.5, 0.8], [96.1, 1.5], [104.0, 1.5], [110.0, 1.0], [122.0, 1.0], [130.0, 0.35], [133.0, 0.12]],
	"veil": [[24.0, 0.0], [44.0, 0.15], [64.0, 0.4], [72.0, 0.7], [84.0, 0.8], [87.0, 0.4], [95.8, 0.4], [96.2, 0.18], [108.0, 0.25], [124.0, 0.0]],
	"notes": [[20.0, 0.0], [25.0, 0.45], [40.0, 0.7], [63.0, 0.9], [64.0, 0.25], [66.0, 0.5], [68.0, 0.9], [70.0, 0.35], [80.0, 0.7], [87.0, 1.0], [95.8, 1.0], [96.2, 0.0], [100.0, 0.06], [108.0, 0.6], [116.0, 0.6], [123.0, 0.4], [128.0, 0.05], [131.0, 0.0]],
	"reach": [[24.0, 0.9], [31.0, 1.7], [40.0, 2.6], [52.0, 4.0], [63.0, 3.0], [72.0, 3.6], [87.0, 6.5], [96.0, 6.0], [100.0, 1.5], [116.0, 3.2], [128.0, 1.0]],
	"height": [[24.0, 2.0], [40.0, 3.4], [52.0, 6.0], [72.0, 3.0], [87.0, 9.0], [96.0, 9.0], [100.0, 2.5], [116.0, 4.5], [128.0, 2.0]],
	"trail": [[44.0, 0.0], [60.0, -3.0], [64.0, 0.0], [72.0, -7.0], [86.0, -7.0], [88.0, 0.0]],
	"lanterns": [[41.0, 0.0], [47.0, 0.35], [56.0, 0.8], [62.0, 0.9], [64.0, 0.12], [72.0, 0.14], [79.0, 0.3], [82.0, 0.85], [87.0, 1.02], [96.0, 1.02], [96.8, 0.0], [106.0, 0.0], [109.0, 0.8], [116.0, 0.8], [124.0, 0.45], [131.0, 0.12]],
	"rings": [[87.0, 0.0], [90.0, 1.0], [95.9, 1.0], [97.0, 0.0]],
	"petals": [[8.0, 0.0], [12.0, 0.25], [20.0, 0.12], [40.0, 0.25], [66.0, 0.2], [68.0, 1.0], [70.0, 0.3], [72.0, 0.12], [82.0, 0.5], [87.0, 1.02], [96.0, 1.02], [97.0, 0.06], [108.0, 0.4], [116.0, 0.6], [124.0, 0.2], [133.0, 0.1]],
	"wind": [[8.0, 0.4], [44.0, 1.4], [64.0, 0.3], [68.0, 2.4], [70.0, 0.5], [72.0, 3.0], [86.0, 3.6], [87.0, 1.2], [96.0, 1.0], [96.5, 0.06], [108.0, 1.2], [124.0, 0.3]],
	"whirl": [[66.0, 0.0], [68.0, 0.9], [70.0, 0.1], [86.0, 0.1], [88.0, 0.7], [95.8, 0.9], [96.4, 0.0], [116.0, 0.0], [118.0, 0.35], [123.0, 0.1]],
	"sail": [[64.0, 0.4], [70.0, 1.0], [73.0, 7.0], [86.0, 11.0], [88.0, 3.0], [95.8, 2.0], [96.5, 0.12]],
	"tip": [[44.0, 0.0], [47.0, 1.0], [63.0, 1.0], [65.0, 0.4], [72.0, 1.2], [87.0, 1.2], [96.0, 0.5], [97.0, 0.15], [108.0, 0.8], [115.0, 0.0]],
	"curtain": [[7.8, 0.0], [11.6, 1.0]],
	"glow": [[0.0, 0.5], [24.0, 0.8], [44.0, 1.1], [64.0, 0.75], [68.0, 1.2], [72.0, 0.8], [87.0, 1.5], [95.8, 1.5], [96.4, 0.6], [108.0, 1.0], [123.0, 0.9], [131.0, 0.6]],
}

## The colours of each part of the night: the sky from the top down, the cloud's heads and hollows, and the light on the piano.
const COLOURS: Array[Array] = [
	[0.0, Color("070b24"), Color("1b2550"), Color("2a2f66"), Color("d8c8e8"), Color("1a1c4a"), Color("3d4780")],
	[8.0, Color("0a0a2c"), Color("2a2560"), Color("7a3a6a"), Color("d8c8e8"), Color("1a1c4a"), Color("4c4886")],
	[24.0, Color("080c2a"), Color("1c2c62"), Color("35507e"), Color("d8c8e8"), Color("1a1c4a"), Color("445092")],
	[44.0, Color("0a0e3a"), Color("2c3486"), Color("c4627c"), Color("e8b8c8"), Color("2a2458"), Color("5c5098")],
	[60.0, Color("0a1040"), Color("333a92"), Color("e07c74"), Color("ffc9bc"), Color("322860"), Color("6a5a9e")],
	[65.0, Color("0b1346"), Color("3c4aa0"), Color("d99ab4"), Color("ffe6ea"), Color("3a3f8a"), Color("6a6cb4")],
	[73.0, Color("05122e"), Color("0f4a72"), Color("4fb0b0"), Color("c8f4ee"), Color("0f3a64"), Color("3f7a98")],
	[84.0, Color("120a3a"), Color("3a3a90"), Color("b070b0"), Color("f0d0f0"), Color("2a2a70"), Color("6a5aa8")],
	[88.0, Color("0e0426"), Color("4a1258"), Color("d9583a"), Color("e8a07a"), Color("3a1246"), Color("966080")],
	[95.8, Color("0e0426"), Color("4a1258"), Color("d9583a"), Color("e8a07a"), Color("3a1246"), Color("966080")],
	[96.4, Color("02040f"), Color("060a20"), Color("121c42"), Color("5c6a9c"), Color("080c24"), Color("343c6c")],
	[105.0, Color("040820"), Color("101a48"), Color("2c3a78"), Color("8c98cc"), Color("12183c"), Color("404a80")],
	[110.0, Color("0a0e3a"), Color("2c3486"), Color("d8787a"), Color("e8b8c8"), Color("2a2458"), Color("5c5098")],
	[123.0, Color("080c2c"), Color("202a62"), Color("6a4a7c"), Color("d8c8e8"), Color("1a1c4a"), Color("4a4c88")],
	[131.0, Color("060920"), Color("151d44"), Color("242a5c"), Color("d8c8e8"), Color("1a1c4a"), Color("3d4780")],
]

## Shot by shot, each from its bar to the next one's: the camera's path (`at`) and what it looks at (`on`), in the piano's space, and how
## wide. He sits at x -0.7 facing +x, his head 1.05 up; the lid opens toward +z. Or `round`: from and to of [degrees round from +z
## toward +x, metres off, height] about `on`. `moon`: degrees right of and above the middle of the picture, and its radius in
## degrees. `mood` is PipFace's. `eyes` shut (1.2, or a slit of white shows) or open (0), `head` down in degrees, `turn` toward us (negative), `smile`. `spin`: seen from straight
## above, how the picture turns. `ease`: false keeps one speed right through.
const SHOTS: Array[Dictionary] = [
	# The house lights go down.
	{"bar": 0.0, "id": "settle", "at": [Vector3(0.9, 1.15, 3.1), Vector3(0.55, 1.05, 2.3)], "on": [Vector3(-0.2, 0.75, 0.0), Vector3(-0.45, 0.8, -0.1)], "fov": [38.0, 34.0]},
	{"bar": 4.0, "id": "curtain", "at": [Vector3(-0.1, 0.75, 6.8), Vector3(-0.1, 0.8, 6.0)], "on": [Vector3(-0.1, 1.35, -0.2)], "fov": [40.0], "moon": Vector3(0, 8.5, 9.5)},
	{"bar": 8.0, "id": "opens", "at": [Vector3(-0.1, 0.8, 6.0), Vector3(-0.1, 0.55, 4.9)], "on": [Vector3(-0.1, 1.35, -0.2), Vector3(-0.1, 1.45, -0.2)], "fov": [40.0, 42.0], "moon": Vector3(0, 7.5, 9.5)},
	{"bar": 12.0, "id": "profile", "at": [Vector3(0.35, 1.0, 2.9), Vector3(0.0, 1.0, 2.7)], "on": [Vector3(-0.35, 0.98, -0.2), Vector3(-0.45, 0.98, -0.2)], "fov": [30.0], "moon": Vector3(-6.5, 4.0, 5.0), "eyes": 0.0},
	{"bar": 16.0, "id": "hands", "at": [Vector3(-0.35, 1.05, 1.0), Vector3(-0.6, 0.95, 0.95)], "on": [Vector3(-0.48, 0.62, -0.1), Vector3(-0.45, 0.62, -0.3)], "fov": [34.0]},
	{"bar": 20.0, "id": "eyes", "at": [Vector3(0.0, 1.15, 1.35), Vector3(-0.15, 1.1, 1.1)], "on": [Vector3(-0.66, 1.03, -0.19)], "fov": [31.0], "eyes": 1.2, "head": 5.0, "moon": Vector3(9, 4, 4)},
	# The notes come out to see.
	{"bar": 24.0, "id": "first_lights", "round": [[-38.0, 3.6, 1.0], [24.0, 3.4, 1.35]], "on": [Vector3(-0.3, 1.0, -0.2), Vector3(-0.2, 1.2, -0.2)], "fov": [42.0], "moon": Vector3(7, 9, 5)},
	{"bar": 28.0, "id": "shoulder", "at": [Vector3(-1.75, 1.75, -1.0), Vector3(-1.6, 1.6, -1.1)], "on": [Vector3(-0.2, 0.8, -0.15), Vector3(-0.1, 1.05, -0.15)], "fov": [42.0], "moon": Vector3(-9, 11, 4.5)},
	{"bar": 32.0, "id": "strings", "at": [Vector3(0.7, 3.6, 0.5), Vector3(0.1, 2.9, 0.7)], "on": [Vector3(-0.15, 0.7, -0.2)], "fov": [42.0]},
	{"bar": 36.0, "id": "pleased", "at": [Vector3(0.5, 0.95, 1.9), Vector3(0.3, 1.05, 1.6)], "on": [Vector3(-0.6, 1.0, -0.2)], "fov": [31.0], "eyes": 0.0, "head": 2.0, "turn": -26.0, "smile": 0.8, "moon": Vector3(-8, 5, 5)},
	{"bar": 40.0, "id": "lets_go", "at": [Vector3(1.9, 0.6, 4.6), Vector3(2.1, 0.0, 5.0)], "on": [Vector3(-0.1, 0.75, -0.2), Vector3(-0.1, 0.55, -0.2)], "fov": [38.0], "moon": Vector3(-7, 10, 6)},
	# Up.
	{"bar": 44.0, "id": "over_the_roofs", "at": [Vector3(3.4, 5.4, 6.2), Vector3(5.0, 6.4, 8.0)], "on": [Vector3(-0.2, 0.0, -0.4), Vector3(-0.2, -1.2, -0.6)], "fov": [48.0]},
	{"bar": 48.0, "id": "lanterns", "round": [[62.0, 9.5, 1.8], [-20.0, 8.0, 0.2]], "on": [Vector3(-0.2, 0.7, -0.2)], "fov": [46.0], "moon": Vector3(10, 9, 7), "ease": false},
	{"bar": 52.0, "id": "looks_about", "mood": &"happy", "at": [Vector3(0.6, 1.2, 1.9), Vector3(0.35, 1.05, 1.75)], "on": [Vector3(-0.62, 1.0, -0.2)], "fov": [34.0], "eyes": 0.0, "head": -4.0, "turn": -40.0, "smile": 1.0, "moon": Vector3(-9, 3, 5)},
	{"bar": 54.0, "id": "from_below", "at": [Vector3(2.2, -2.6, 8.2), Vector3(0.6, -3.4, 7.6)], "on": [Vector3(-0.1, 0.75, -0.2)], "fov": [36.0], "moon": Vector3(0, 3, 11)},
	{"bar": 57.0, "id": "across_the_moon", "at": [Vector3(-3.0, -7.0, 46.0), Vector3(3.0, -6.0, 46.0)], "on": [Vector3(-3.4, 1.6, 0.0), Vector3(3.0, 0.6, 0.0)], "fov": [17.0], "moon": Vector3(0, 0.6, 5.6), "ease": false},
	{"bar": 60.5, "id": "into_the_cloud", "at": [Vector3(0.9, -1.2, 5.0), Vector3(0.6, 0.4, 3.9)], "on": [Vector3(-0.2, 1.5, -0.2), Vector3(-0.2, 1.0, -0.2)], "fov": [50.0], "head": -8.0, "smile": 0.6, "eyes": 0.0},
	# Above it.
	{"bar": 64.0, "id": "above", "at": [Vector3(5.0, 1.5, 15.0), Vector3(3.6, 2.0, 12.0)], "on": [Vector3(-0.2, 1.9, -0.2)], "fov": [42.0], "moon": Vector3(-9, 5.5, 8)},
	{"bar": 66.0, "id": "drawn_in", "at": [Vector3(-3.4, 1.0, 5.4), Vector3(-1.2, 1.0, 2.6)], "on": [Vector3(-0.35, 1.0, -0.2), Vector3(-0.55, 0.98, -0.2)], "fov": [38.0], "moon": Vector3(8, 6, 7), "eyes": 1.2, "head": 8.0},
	{"bar": 68.0, "id": "blossom", "mood": &"happy", "round": [[-60.0, 4.6, 0.9], [70.0, 4.4, 1.7]], "on": [Vector3(-0.2, 1.0, -0.2)], "fov": [46.0], "moon": Vector3(6, 8, 7), "ease": false, "smile": 1.0},
	{"bar": 70.0, "id": "quiet_face", "at": [Vector3(0.1, 1.15, 1.45), Vector3(0.0, 1.12, 1.3)], "on": [Vector3(-0.64, 1.03, -0.19)], "fov": [31.0], "eyes": 1.2, "head": 4.0, "smile": 0.4, "moon": Vector3(9, 4, 4)},
	# Under way.
	{"bar": 72.0, "id": "under_way", "at": [Vector3(6.5, 0.5, 6.0), Vector3(4.8, 0.9, 7.2)], "on": [Vector3(0.2, 0.9, -0.2), Vector3(-0.3, 1.0, -0.2)], "fov": [44.0], "moon": Vector3(-11, 7, 6), "ease": false},
	{"bar": 76.0, "id": "bow", "at": [Vector3(-3.3, 2.5, -1.7), Vector3(-2.7, 2.1, -1.5)], "on": [Vector3(0.6, 1.0, -0.1), Vector3(0.8, 1.3, -0.1)], "fov": [50.0], "moon": Vector3(0, 7.5, 9)},
	{"bar": 80.0, "id": "they_come_up", "at": [Vector3(2.2, 0.2, 9.5), Vector3(0.6, 1.4, 8.6)], "on": [Vector3(-0.2, 0.9, -0.2), Vector3(-0.2, 1.8, -0.2)], "fov": [48.0], "moon": Vector3(8, 9, 7)},
	{"bar": 84.0, "id": "winding_up", "round": [[20.0, 5.2, 0.4], [-70.0, 6.6, 3.0]], "on": [Vector3(-0.2, 0.9, -0.2), Vector3(-0.2, 1.4, -0.2)], "fov": [46.0], "moon": Vector3(-8, 10, 7), "ease": false},
	# Everything.
	{"bar": 87.0, "id": "everything", "at": [Vector3(0.0, 1.0, 9.0), Vector3(0.0, 4.6, 19.0)], "on": [Vector3(-0.1, 1.4, -0.2), Vector3(-0.1, 3.6, -0.2)], "fov": [46.0, 52.0], "moon": Vector3(0, 7, 13)},
	{"bar": 89.0, "id": "laughing", "mood": &"happy", "at": [Vector3(0.7, 0.85, 2.1), Vector3(0.45, 0.95, 1.8)], "on": [Vector3(-0.55, 1.02, -0.2)], "fov": [36.0], "eyes": 0.0, "head": -8.0, "turn": -34.0, "smile": 1.0, "moon": Vector3(-9, 6, 6)},
	{"bar": 90.0, "id": "round_him", "round": [[-80.0, 7.5, 0.2], [60.0, 9.5, 2.6]], "on": [Vector3(-0.1, 1.2, -0.2)], "fov": [50.0], "moon": Vector3(0, 9, 11), "ease": false},
	{"bar": 92.0, "id": "rose_window", "at": [Vector3(-0.1, 8.0, -0.19), Vector3(-0.1, 17.0, -0.19)], "on": [Vector3(-0.1, 0.0, -0.2)], "fov": [62.0], "spin": [0.0, 75.0]},
	{"bar": 94.0, "id": "all_of_it", "at": [Vector3(-2.0, 1.4, 12.0), Vector3(1.0, 6.5, 40.0)], "on": [Vector3(-0.1, 2.6, -0.2), Vector3(-0.1, 7.0, -0.2)], "fov": [48.0], "moon": Vector3(0, 6, 14)},
	# And nothing.
	{"bar": 96.0, "id": "hush", "at": [Vector3(0.15, 1.1, 1.75), Vector3(0.05, 1.08, 1.5)], "on": [Vector3(-0.62, 1.05, -0.2)], "fov": [32.0], "eyes": 1.2, "head": 8.0, "smile": 0.0},
	{"bar": 98.0, "id": "leaf", "at": [Vector3(0.4, 0.45, 9.0), Vector3(0.2, 0.35, 8.2)], "on": [Vector3(-0.1, 3.3, -0.2), Vector3(-0.1, 3.7, -0.2)], "fov": [50.0], "eyes": 0.0, "head": -16.0},
	{"bar": 103.0, "id": "sees_it", "mood": &"surprised", "at": [Vector3(0.35, 0.8, 1.7), Vector3(0.3, 0.82, 1.55)], "on": [Vector3(-0.6, 1.08, -0.2)], "fov": [33.0], "eyes": 0.0, "head": -20.0, "turn": -30.0, "smile": 0.6},
	{"bar": 105.0, "id": "sinking", "at": [Vector3(-4.6, 1.6, 9.0), Vector3(-3.6, 2.6, 8.0)], "on": [Vector3(-0.2, 0.9, -0.2)], "fov": [42.0], "moon": Vector3(9, 6, 6)},
	# Home.
	{"bar": 108.0, "id": "down_through", "at": [Vector3(2.4, 7.5, 5.0), Vector3(3.0, 8.0, 6.0)], "on": [Vector3(-0.2, 0.0, -0.4), Vector3(-0.2, -1.6, -0.8)], "fov": [54.0]},
	{"bar": 111.0, "id": "coming_home", "round": [[-52.0, 8.5, 2.4], [14.0, 7.4, 1.2]], "on": [Vector3(-0.2, 0.8, -0.2)], "fov": [46.0], "moon": Vector3(9, 11, 6), "ease": false},
	{"bar": 114.0, "id": "sets_down", "at": [Vector3(2.0, 0.75, 4.8), Vector3(1.6, 0.6, 4.2)], "on": [Vector3(-0.1, 0.6, -0.2), Vector3(-0.2, 0.75, -0.2)], "fov": [38.0], "moon": Vector3(-8, 11, 5), "smile": 0.6},
	{"bar": 117.0, "id": "waltz", "round": [[70.0, 5.0, 1.5], [-46.0, 4.4, 1.1]], "on": [Vector3(-0.2, 1.0, -0.2)], "fov": [46.0], "moon": Vector3(7, 10, 5), "ease": false},
	{"bar": 121.0, "id": "last_run", "at": [Vector3(-0.75, 1.15, 1.05), Vector3(-0.4, 1.0, 0.95)], "on": [Vector3(-0.45, 0.62, -0.25), Vector3(-0.5, 0.64, -0.1)], "fov": [36.0]},
	# The lights go out one by one.
	{"bar": 124.0, "id": "going_out", "at": [Vector3(4.4, 1.5, 7.6), Vector3(3.9, 1.3, 6.7)], "on": [Vector3(-0.5, 1.6, -0.4)], "fov": [40.0], "moon": Vector3(-7, 8, 3.6), "eyes": 0.0},
	{"bar": 127.0, "id": "candle", "at": [Vector3(0.4, 1.25, 1.75), Vector3(0.25, 1.15, 1.5)], "on": [Vector3(-0.45, 0.98, -0.2)], "fov": [32.0], "eyes": 1.2, "head": 8.0, "smile": 0.35},
	{"bar": 130.0, "id": "last", "at": [Vector3(0.35, 1.1, 2.9), Vector3(0.0, 1.0, 2.75)], "on": [Vector3(-0.5, 0.85, -0.1)], "fov": [36.0], "eyes": 0.0, "head": 8.0},
]

## The leaf in the stars: its points across and up, and which are joined, in the order they are drawn.
const LEAF: Array[Vector2] = [Vector2(-0.35, -1.45), Vector2(-0.08, -0.95), Vector2(-0.52, -0.62), Vector2(-0.8, -0.05), Vector2(-0.62, 0.52),
	Vector2(-0.24, 0.98), Vector2(0.2, 1.42), Vector2(0.44, 0.88), Vector2(0.62, 0.3), Vector2(0.52, -0.3), Vector2(0.3, -0.72),
	Vector2(0.02, -0.35), Vector2(0.06, 0.2), Vector2(0.12, 0.75), Vector2(-0.4, 0.02), Vector2(0.36, 0.1), Vector2(-0.26, 0.52)]
const JOINED: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 7),
	Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 10), Vector2i(10, 1), Vector2i(1, 11), Vector2i(11, 12), Vector2i(12, 13), Vector2i(13, 6),
	Vector2i(11, 14), Vector2i(11, 15), Vector2i(12, 16)]
## The top of his head from its bone, metres.
const CROWN := Vector3(0.0, 0.745, 0.05)
const LEAF_FROM := 97.0     ## bars
const LEAF_TILL := 103.0

## Tests: the film whatever the song, or not even with its own song.
static var always := false
static var never := false

var night: NightPiano
var t := 0.0                  ## seconds into the song
var aloft := 0.0
var shot := 0
var _was := -1.0
var _beat := 0.0
var _sky: ShaderMaterial
var _dome: MeshInstance3D
var _clouds: ShaderMaterial
var _sea: MeshInstance3D
var _mist: ColorRect
var _mist_layer: CanvasLayer
var _lantern: ShaderMaterial
var _swarms: Array[ShaderMaterial] = []   # notes, halos, sparks
var _petals: ShaderMaterial
var _curtains: Array[ShaderMaterial] = []
var _stage: Node3D            # the curtain and its footlights
var _foot: MultiMesh
var _island: Node3D
var _earth: ShaderMaterial
var _leaf_stars: MultiMesh
var _leaf_lines: MultiMesh
var _leaf_root: Node3D
var _fallen: MeshInstance3D
var _warm: OmniLight3D
var _cool: OmniLight3D
var _bursts := PackedVector4Array()
var _burst_colours := PackedVector4Array()
var _next_burst := 0
var _burst_wait := 0.0
var _blown := Vector3.ZERO
var _gone_by := Vector2.ZERO
var _whirled := 0.0
var _spun := 0.0
var _rng := RandomNumberGenerator.new()
var _before := {}             # the village's own light, to give back


static func make(for_night: NightPiano) -> NightFilm:
	var film := NightFilm.new()
	film.name = "NightFilm"
	film.night = for_night
	for_night.add_child(film)
	return film


# --- Building it ------------------------------------------------------------------------------------------------

func _ready() -> void:
	_rng.seed = 1224
	_dome = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 300.0
	ball.height = 600.0
	ball.radial_segments = 48
	ball.rings = 24
	_dome.mesh = ball
	_sky = _material("film_sky", -60)
	_dome.material_override = _sky
	_add(_dome)
	_sea = MeshInstance3D.new()
	_sea.mesh = _sheet()
	_clouds = _material("film_clouds", -50)
	_sea.material_override = _clouds
	_add(_sea)
	_sea.visible = false
	_mist_layer = CanvasLayer.new()
	_mist_layer.layer = 12
	add_child(_mist_layer)
	_mist = ColorRect.new()
	_mist.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.color = Color(1, 1, 1, 0)
	_mist_layer.add_child(_mist)
	_make_swarms()
	_make_curtain()
	_make_island()
	_make_leaf()
	# Brighter than white, for Pip, who goes by the colour alone.
	_warm = _light(_on_him(LANTERN_WARM, 2.3), 7.0)
	_warm.position = Vector3(0.3, 1.9, 1.5)
	_cool = _light(_on_him(Color("9fb4ff"), 1.6), 9.0)
	_cool.position = Vector3(-2.2, 2.6, -1.8)
	var fairy: Variant = night.world.get("_fairy") if night.world != null else null
	if fairy is Node and "lamp_lights" in fairy:   # he is lit by the lamps near him, and these are his up here
		fairy.lamp_lights.append(_warm)
		fairy.lamp_lights.append(_cool)
	_dim_eyes(0.12)
	_keep_light()


func _material(file: String, order := 0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/night/%s.gdshader" % file)
	mat.render_priority = order
	return mat


## A colour for a shader as it looks on the screen (film_colour.gdshaderinc). Godot hands a Color over in linear light on Forward+.
static func _raw(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _add(mi: GeometryInstance3D, on: Node3D = self) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16000.0
	on.add_child(mi)


## A light's colour for Pip. Sums done in linear light (Forward+) would bleach him and grey his eyes, so there it is deeper.
static func _on_him(c: Color, much: float) -> Color:
	return c * much if RenderingServer.get_current_rendering_method() == "gl_compatibility" else c.srgb_to_linear() * much * 0.95


func _light(colour: Color, far: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.omni_range = far
	l.light_energy = 0.0
	l.shadow_enabled = false
	add_child(l)
	return l


## A round sheet, fine near the middle and coarse far out.
static func _sheet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 96
	var out := 90
	for j in out + 1:
		var r := 190.0 * pow(float(j) / out, 1.9)
		for i in around:
			var a := TAU * i / around
			st.add_vertex(Vector3(sin(a) * r, 0, cos(a) * r))
	for j in out:
		for i in around:
			var a := j * around + i
			var b := j * around + (i + 1) % around
			for k: int in [a, b, a + around, b, b + around, a + around]:
				st.add_index(k)
	return st.commit()


func _swarm(mesh: Mesh, count: int, mat: Material, on: Node3D = self) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_add(mi, on)
	return mm


func _make_swarms() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var paper := _paper()
	_lantern = _material("film_lantern")
	var hung := _swarm(paper, LANTERNS, _lantern)
	for k in 3:
		var mat := _material("film_lights")
		mat.set_shader_parameter("part", k)
		_swarms.append(mat)
	_swarm(quad, NOTES, _swarms[0])
	var halos := _swarm(quad, LANTERNS, _swarms[1])
	for i in LANTERNS:   # each round its own lantern
		halos.set_instance_custom_data(i, hung.get_instance_custom_data(i))
	_swarm(quad, BURSTS * 80, _swarms[2])
	_bursts.resize(BURSTS)
	_burst_colours.resize(BURSTS)
	_bursts.fill(Vector4(0, 0, 0, -100))
	var petal := PlaneMesh.new()
	petal.size = Vector2(0.075, 0.1)
	petal.subdivide_width = 2
	_petals = _material("film_petals")
	_swarm(petal, PETALS, _petals)


## A paper lantern: narrow at the mouth, full at the shoulder, closed on top. UV.y is 0 at the mouth, 1 at the crown.
static func _paper() -> ArrayMesh:
	var side: Array[Vector2] = [Vector2(0.13, -0.27), Vector2(0.17, -0.12), Vector2(0.205, 0.05), Vector2(0.2, 0.17), Vector2(0.15, 0.25), Vector2(0.07, 0.29), Vector2(0.0, 0.3)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in side.size():
		for i in 13:
			var a := TAU * i / 12.0
			st.set_uv(Vector2(i / 12.0, (side[j].y + 0.27) / 0.57))
			st.add_vertex(Vector3(sin(a) * side[j].x, side[j].y, cos(a) * side[j].x))
	for j in side.size() - 1:
		for i in 12:
			var a := j * 13 + i
			for k: int in [a, a + 13, a + 1, a + 1, a + 13, a + 14]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _make_curtain() -> void:
	_stage = Node3D.new()
	_stage.position = Vector3(-0.1, -0.15, -2.6)
	add_child(_stage)
	var cloth := PlaneMesh.new()
	cloth.size = Vector2.ONE
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 220
	cloth.subdivide_depth = 14
	for side: float in [-1.0, 1.0]:
		var mat := _material("film_curtain")
		mat.set_shader_parameter("side", side)
		mat.set_shader_parameter("size", Vector2(9.0, 8.0))
		var mi := MeshInstance3D.new()
		mi.mesh = cloth
		mi.material_override = mat
		_add(mi, _stage)
		_curtains.append(mat)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glow := _material("film_lights")
	glow.set_shader_parameter("part", 3)
	_foot = _swarm(quad, 13, glow, _stage)
	_stage.visible = false


## The bit of the Green that goes up with him: the paving, grass round the edge of it, and earth under it.
func _make_island() -> void:
	_island = Node3D.new()
	add_child(_island)
	_island.position = Vector3(-0.15, -0.02, -0.2)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.55
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 40
	var rows: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.55, 0.0), Vector2(0.93, -0.01), Vector2(1.0, -0.07), Vector2(0.97, -0.2), Vector2(0.84, -0.42),
		Vector2(0.66, -0.75), Vector2(0.42, -1.2), Vector2(0.2, -1.65), Vector2(0.0, -2.0)]
	for j in rows.size():
		for i in around:
			var a := TAU * i / around
			var dir := Vector3(sin(a), 0, cos(a))
			var rough := noise.get_noise_3dv(dir * 3.0 + Vector3(0, rows[j].y * 2.6, 0))
			var r := rows[j].x * 2.15 * (1.0 + 0.16 * noise.get_noise_2dv(Vector2(dir.x, dir.z) * 3.0) + (0.5 * rough if j > 3 else 0.0))
			var y := rows[j].y * (1.0 + (0.7 * rough if j > 3 else 0.0))
			var grass := Color("4a6a50").lerp(Color("6d8a5c"), 0.5 + rough)
			var earth := Color("6a4a3a").lerp(Color("2e2230"), clampf(-rows[j].y / 1.8 - rough * 0.5, 0.0, 1.0))
			var c := grass if j < 4 else earth
			c.a = 1.0 if j < 4 else 0.0   # what may have paving on it
			st.set_color(c)
			st.set_smooth_group(0 if j < 4 else 1)
			st.add_vertex(dir * r + Vector3(0, y, 0))
	for j in rows.size() - 1:
		for i in around:
			var a := j * around + i
			var b := j * around + (i + 1) % around
			for k: int in [a, a + around, b, b, a + around, b + around]:
				st.add_index(k)
	st.generate_normals()
	_earth = _material("film_island")
	var mat := _earth
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	_add(mi, _island)
	var blade := PrismMesh.new()
	blade.size = Vector3(0.035, 0.16, 0.008)
	var grass_ := _swarm(blade, 520, _earth, _island)
	for i in 520:
		var a := _rng.randf() * TAU
		var r := 2.05 * _rng.randf_range(0.76, 1.0)
		var tilt := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.45, 0.45)) * Basis.from_scale(Vector3.ONE * _rng.randf_range(0.6, 1.25))
		grass_.set_instance_transform(i, Transform3D(tilt, Vector3(sin(a) * r, 0.05, cos(a) * r)))
		grass_.set_instance_color(i, Color("41644c").lerp(Color("8aa868"), _rng.randf()))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glow := _material("film_lights")
	glow.set_shader_parameter("part", 3)
	_swarms.append(glow)
	var bells := _swarm(quad, 46, glow, _island)   # bluebells round the edge
	for i in 46:
		var a := TAU * i / 46.0 + _rng.randf_range(-0.05, 0.05)
		var r := 2.05 * _rng.randf_range(0.8, 0.98)
		bells.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.035, 0.07)), Vector3(sin(a) * r, _rng.randf_range(0.1, 0.24), cos(a) * r)))
		bells.set_instance_color(i, Color("6f8cff").lerp(Color("c49aff"), _rng.randf()))
	_island.visible = false


func _make_leaf() -> void:
	_leaf_root = Node3D.new()
	add_child(_leaf_root)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glow := _material("film_lights")
	glow.set_shader_parameter("part", 3)
	_swarms.append(glow)
	_leaf_stars = _swarm(quad, LEAF.size(), glow, _leaf_root)
	var thread := StandardMaterial3D.new()
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	thread.albedo_color = Color(0.75, 0.75, 1.0) * 0.8
	thread.disable_fog = true
	thread.cull_mode = BaseMaterial3D.CULL_DISABLED
	_leaf_lines = _swarm(quad, JOINED.size(), thread, _leaf_root)
	_leaf_root.visible = false
	_fallen = MeshInstance3D.new()   # and a real one, at the end
	_fallen.mesh = PipLeaf._shape()
	_fallen.scale = Vector3.ONE * NightPiano.PIP_SCALE * 0.8
	_add(_fallen)
	_fallen.visible = false


# --- The village's own light ----------------------------------------------------------------------------------------

func _keep_light() -> void:
	var env := night.world.get("_env") as Environment if night.world != null else null
	var sun := night.world.get("_sun") as DirectionalLight3D if night.world != null else null
	if env == null or sun == null:
		return
	_before = {"env": env, "sun": sun, "ambient": env.ambient_light_color, "much": env.ambient_light_energy, "light": sun.light_color,
			"energy": sun.light_energy, "fog": env.fog_light_color}


func _give_back_light() -> void:
	if _before.is_empty() or not is_instance_valid(_before.sun):
		return
	var env: Environment = _before.env
	env.ambient_light_color = _before.ambient
	env.ambient_light_energy = _before.much
	env.fog_light_color = _before.fog
	_before.sun.light_color = _before.light
	_before.sun.light_energy = _before.energy


## Light on his eyes only takes the black out of them.
func _dim_eyes(share: float) -> void:
	for mi: MeshInstance3D in night.pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null and mat.get_shader_parameter("flat_tone") == true:
				mat.set_shader_parameter("point_share", share)


func _exit_tree() -> void:
	_give_back_light()
	if is_instance_valid(night) and is_instance_valid(night.pip):
		_dim_eyes(1.0)
	var fairy: Variant = night.world.get("_fairy") if is_instance_valid(night) and is_instance_valid(night.world) else null
	if fairy is Node and "lamp_lights" in fairy:
		fairy.lamp_lights.erase(_warm)
		fairy.lamp_lights.erase(_cool)


# --- What is showing at a time ------------------------------------------------------------------------------------

## A track's value at a bar.
static func at_bar(track: String, bar: float) -> float:
	var keys: Array = TRACKS[track]
	if bar <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if bar < keys[i][0]:
			return lerpf(keys[i - 1][1], keys[i][1], smoothstep(keys[i - 1][0], keys[i][0], bar))
	return keys[-1][1]


static func colours_at(bar: float) -> Array[Color]:
	var i := 1
	while i < COLOURS.size() - 1 and bar >= COLOURS[i][0]:
		i += 1
	var k := smoothstep(COLOURS[i - 1][0], COLOURS[i][0], bar)
	var out: Array[Color] = []
	for c in range(1, COLOURS[i].size()):
		out.append((COLOURS[i - 1][c] as Color).lerp(COLOURS[i][c], k))
	return out


static func shot_at(bar: float) -> int:
	var i := 0
	while i + 1 < SHOTS.size() and bar >= SHOTS[i + 1].bar:
		i += 1
	return i


## How his face and head are in the shot that is on.
func pose() -> Dictionary:
	return SHOTS[shot]


## Shows the film at `secs` into the song. `beat` is 1 on each beat, falling. Call it every frame.
func show_at(secs: float, beat: float) -> void:
	var delta := clampf(secs - t, 0.0, 0.1) if _was >= 0.0 else 0.0
	_was = t
	t = secs
	_beat = beat
	var bar := t / BAR
	shot = shot_at(bar)
	aloft = at_bar("aloft", bar)
	for b: float in [4.0, 40.0, 107.0]:   # a street that has loaded since has people in it
		if bar >= b and _was < b * BAR:
			night.hide_everyone()
	var glow := at_bar("glow", bar)
	var wind := at_bar("wind", bar)
	_blown += Vector3(-wind * 1.1, -0.35 - 0.12 * wind, 0.25 * wind) * delta
	if bar > 44.0 and bar < 63.0 or bar > 107.0 and bar < 115.0:   # they are left behind as he goes up, and he falls past them
		_blown.y -= (at_bar("aloft", bar) - at_bar("aloft", bar - 0.05)) / (0.05 * BAR) * delta * 0.35
	_whirled += at_bar("whirl", bar) * delta * 1.6
	_spun += delta * 0.4
	_gone_by += Vector2(at_bar("sail", bar), 0.15) * delta
	var cs := colours_at(bar)
	_show_sky(bar, cs)
	_show_cloud(bar, cs)
	var under := -aloft - 0.05   # the Green, from up here
	var share := at_bar("lanterns", bar)
	for mat: ShaderMaterial in [_lantern, _swarms[1]]:
		mat.set_shader_parameter("share", share)
		mat.set_shader_parameter("climbed", aloft * 0.8)
		mat.set_shader_parameter("rings", at_bar("rings", bar))
		mat.set_shader_parameter("spin", _spun)
		mat.set_shader_parameter("breathe", sin(t * PI / BAR) + beat)
		mat.set_shader_parameter("ground", under)
	_swarms[0].set_shader_parameter("amount", at_bar("notes", bar))
	_swarms[0].set_shader_parameter("heart", HEART)
	_swarms[0].set_shader_parameter("reach", at_bar("reach", bar))
	_swarms[0].set_shader_parameter("height", at_bar("height", bar))
	_swarms[0].set_shader_parameter("trail", Vector3(at_bar("trail", bar), 0, 0))
	for mat: ShaderMaterial in _swarms + [_lantern, _petals, _sky, _clouds] + _curtains:
		mat.set_shader_parameter("now", t)
		if mat in _swarms:
			mat.set_shader_parameter("beat", beat * glow)
	_petals.set_shader_parameter("share", at_bar("petals", bar))
	_petals.set_shader_parameter("blown", _blown)
	_petals.set_shader_parameter("whirl", _whirled)
	_petals.set_shader_parameter("ground", under)
	_burst_wait = maxf(0.0, _burst_wait - delta)
	_swarms[2].set_shader_parameter("burst", _bursts)
	_swarms[2].set_shader_parameter("burst_colour", _burst_colours)
	_show_curtain(bar)
	if night._pip_face != null:
		night._pip_face.mood = SHOTS[shot].get("mood", &"neutral") if night._state == "playing" else &"neutral"
	_earth.set_shader_parameter("sky", _raw(cs[1].lerp(Color.WHITE, 0.25)))
	_earth.set_shader_parameter("under", _raw(cs[2]))
	_earth.set_shader_parameter("candle", glow)
	_island.visible = aloft > 0.02
	_island.scale = Vector3.ONE * smoothstep(0.0, 0.8, aloft) if aloft < 0.8 and aloft > 0.02 else Vector3.ONE
	_show_leaf(bar)
	_warm.light_energy = 0.32 * glow * (1.0 + 0.25 * beat) if bar >= 4.0 else 0.0
	_cool.light_energy = 0.45 if bar >= 4.0 else 0.0
	_cool.light_color = _on_him(cs[1].lerp(Color.WHITE, 0.45), 1.6)
	_tint_village(bar, cs, glow)
	# It rides like a boat.
	var tip := at_bar("tip", bar)
	night.rotation.x = deg_to_rad(1.6 * tip * sin(t * 0.83))
	night.rotation.z = deg_to_rad(2.4 * tip * sin(t * 0.61 + 1.0))


func _show_sky(bar: float, cs: Array[Color]) -> void:
	var come := at_bar("come", bar)
	_dome.visible = come > 0.0
	for n in night._own_sky:
		n.visible = come <= 0.0
	_sky.set_shader_parameter("come", come)
	_sky.set_shader_parameter("top", _raw(cs[0]))
	_sky.set_shader_parameter("mid", _raw(cs[1]))
	_sky.set_shader_parameter("low", _raw(cs[2]))
	_sky.set_shader_parameter("stars", at_bar("stars", bar))
	_sky.set_shader_parameter("veil", at_bar("veil", bar))
	_sky.set_shader_parameter("veil_colour", _raw(Color("5fe0c0").lerp(Color("ff8ac0"), smoothstep(82.0, 88.0, bar))))
	var s := SHOTS[shot]
	var moon := Vector3(-0.42, 0.36, -1.0).normalized()   # where the village has it
	var wide := 2.4
	if s.has("moon"):
		var mid := _camera(shot, 0.5)
		var look: Vector3 = (mid[1] - mid[0]).normalized()
		var side := look.cross(Vector3.UP).normalized()
		moon = look.rotated(Vector3.UP, -deg_to_rad(s.moon.x)).rotated(side, deg_to_rad(s.moon.y))
		wide = s.moon.z
	elif bar >= 96.0 and bar < 108.0 or s.has("spin"):
		moon = Vector3(0, -1, 0)
	_sky.set_shader_parameter("moon_at", night.global_basis.orthonormalized() * moon)
	_sky.set_shader_parameter("moon_wide", deg_to_rad(wide))
	_sky.set_shader_parameter("halo", 1.0 + 0.25 * _beat)
	_clouds.set_shader_parameter("moon_at", moon)
	_earth.set_shader_parameter("moon_at", moon)


func _show_cloud(bar: float, cs: Array[Color]) -> void:
	_sea.visible = bar > 60.4 and bar < 111.0 and aloft > CLOUD - 30.0
	var gap := aloft - CLOUD
	_sea.position = Vector3(0, -gap - 0.4, 0)
	_clouds.set_shader_parameter("come", 1.0)
	_clouds.set_shader_parameter("gone_by", _gone_by)
	_clouds.set_shader_parameter("crest", _raw(cs[3]))
	_clouds.set_shader_parameter("trough", _raw(cs[4]))
	_clouds.set_shader_parameter("far_colour", _raw(cs[2]))
	_clouds.set_shader_parameter("lamp_bright", 0.4 * at_bar("glow", bar))
	var inside := 1.0 - clampf(absf(gap + THICK * 0.5 - 0.5) / THICK, 0.0, 1.0)
	if bar > 65.0 and bar < 106.0:
		inside = 0.0
	_mist.color = Color(cs[3].lerp(cs[2], 0.35), smoothstep(0.0, 0.75, inside))
	_mist_layer.visible = inside > 0.0


func _show_curtain(bar: float) -> void:
	_stage.visible = bar >= 4.0 and bar < 12.0
	if not _stage.visible:
		return
	var lit := 0.0
	for i in 13:   # the footlights come up from the middle, two to a beat
		var on := smoothstep(0.0, 0.25, bar - 4.1 - absf(i - 6) * 0.22)
		lit += on / 13.0
		_foot.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.13 * on + 0.001)), Vector3((i - 6) * 0.62, 0.3, 0.75)))
		_foot.set_instance_color(i, Color(1.0, 0.72, 0.36) * on)
	for mat in _curtains:
		mat.set_shader_parameter("open", at_bar("curtain", bar))
		mat.set_shader_parameter("lit", lit)


func _show_leaf(bar: float) -> void:
	_leaf_root.visible = bar > LEAF_FROM and bar < 108.0
	if _leaf_root.visible:
		var gone := 1.0 - smoothstep(105.0, 107.5, bar)
		_leaf_root.position = Vector3(-6.0, 53.0, -130.0)
		_leaf_root.rotation = Vector3(deg_to_rad(18.0), 0, deg_to_rad(-12.0))
		var drawn := (bar - LEAF_FROM) / (LEAF_TILL - LEAF_FROM) * JOINED.size()
		for i in LEAF.size():
			var first := JOINED.size()
			for j in JOINED.size():
				if i == JOINED[j].x or i == JOINED[j].y:
					first = mini(first, j if i == JOINED[j].x else j + 1)
			var on := clampf((drawn - first + 0.4) * 2.0, 0.0, 1.0)
			var flare := 1.0 + 1.6 * exp(-maxf(drawn - first, 0.0) * 1.2)
			_leaf_stars.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (2.6 * on * flare * gone + 0.001)), _leaf_point(i)))
			_leaf_stars.set_instance_color(i, Color(1.0, 0.86, 0.6))
		for j in JOINED.size():
			var a := _leaf_point(JOINED[j].x)
			var b := _leaf_point(JOINED[j].y)
			var k := clampf(drawn - j, 0.001, 1.0)
			var way := b - a
			var basis_ := Basis(Vector3.BACK, atan2(way.y, way.x)) * Basis.from_scale(Vector3(way.length() * k, 0.34 * gone + 0.001, 1))
			_leaf_lines.set_instance_transform(j, Transform3D(basis_, a + way * k * 0.5))
	# The real one comes down rocking, as they do over him when he rests, and lands on his head.
	_fallen.visible = bar > 126.5
	if _fallen.visible:
		var skeleton := night.body.get_skeleton() if night.body != null else null
		if skeleton == null:
			return
		var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head"))
		var up := (head.basis * skeleton.get_bone_global_rest(skeleton.find_bone("head")).basis.inverse()).orthonormalized()
		var p := clampf((bar - 126.5) / 4.0, 0.0, 1.0)
		var rock := sin(p * 15.0) * (1.0 - p)
		var top := head.origin + up * CROWN
		_fallen.global_position = top + Vector3(0.24 * rock + 0.25 * (1.0 - p), 1.3 * (1.0 - p) + 0.05 * absf(rock), 0.0)
		_fallen.global_basis = Basis(Vector3.BACK, 0.7 * rock) * Basis(Vector3.RIGHT, 0.5) * up * Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, lerpf(0.6, 0.12, p)) \
				* Basis.from_scale(Vector3.ONE * NightPiano.PIP_SCALE * 2.0)


static func _leaf_point(i: int) -> Vector3:
	return Vector3(LEAF[i].x, LEAF[i].y, 0.0) * 21.0


func _tint_village(bar: float, cs: Array[Color], glow: float) -> void:
	if _before.is_empty() or not is_instance_valid(_before.sun):
		return
	var k := smoothstep(3.0, 4.0, bar) * (1.0 - smoothstep(128.0, 133.0, bar))
	var env: Environment = _before.env
	env.ambient_light_color = (_before.ambient as Color).lerp(cs[5], k)
	env.ambient_light_energy = lerpf(_before.much, 0.55 + 0.25 * glow, k)
	env.fog_light_color = (_before.fog as Color).lerp(cs[2].lerp(cs[1], 0.5), k)
	_before.sun.light_color = (_before.light as Color).lerp(Color("ffe9d0").lerp(cs[1], 0.35), k)
	_before.sun.light_energy = lerpf(_before.energy, 0.45, k)


## A strong note: over the cloud, at the height of it, each one is a firework.
func note(along: float, hard: float) -> void:
	var bar := t / BAR
	if bar < 87.0 or bar > 95.6 or _burst_wait > 0.0 or hard < 0.4:
		return
	_burst_wait = 0.28
	fire(along)


func fire(along: float) -> void:
	var a := _rng.randf_range(-1.0, 1.0)
	var cam := _camera(shot, 0.5)
	var look: Vector3 = cam[1] - cam[0]
	look = Vector3(look.x, 0, look.z).normalized() if absf(look.x) + absf(look.z) > 0.1 else Vector3.FORWARD
	var side := look.cross(Vector3.UP)
	var far := _rng.randf_range(30.0, 52.0)
	var at := look * far + side * a * far * 0.75 + Vector3.UP * (far * _rng.randf_range(0.2, 0.5) + 2.0 * along)
	var c: Color = [Color("ffb03a"), Color("ff5f8a"), Color("ffe08a"), Color("8ad0ff"), Color("d08aff"), Color("ff7a4a")][_next_burst % 6]
	_bursts[_next_burst] = Vector4(at.x, at.y, at.z, t)
	_burst_colours[_next_burst] = Vector4(c.r, c.g, c.b, _rng.randf_range(9.0, 16.0))
	_next_burst = (_next_burst + 1) % BURSTS


# --- The camera -------------------------------------------------------------------------------------------------------

## Where the camera is, what it looks at, how wide it is and which way is up, `k` of the way through a shot.
static func _camera(i: int, k: float) -> Array:
	var s := SHOTS[i]
	var on: Vector3 = (s.on[0] as Vector3).lerp(s.on[-1], k)
	var at: Vector3
	if s.has("round"):
		var from: Array = s["round"][0]
		var to: Array = s["round"][1]
		var a := deg_to_rad(lerpf(from[0], to[0], k))
		at = Vector3(on.x, 0, on.z) + Vector3(sin(a), 0, cos(a)) * lerpf(from[1], to[1], k) + Vector3.UP * lerpf(from[2], to[2], k)
	else:
		at = (s.at[0] as Vector3).lerp(s.at[-1], k)
	var up := Vector3.UP
	if s.has("spin"):
		var a := deg_to_rad(lerpf(s.spin[0], s.spin[1], k))
		up = Vector3(sin(a), 0, -cos(a))
	return [at, on, lerpf(s.fov[0], s.fov[-1], k), up]


## The picture now: [at, on, fov, up] in the piano's space.
func camera() -> Array:
	var bar := t / BAR
	var s := SHOTS[shot]
	var till: float = SHOTS[shot + 1].bar if shot + 1 < SHOTS.size() else BARS - 0.5
	var k := clampf((bar - s.bar) / maxf(till - s.bar, 0.1), 0.0, 1.0)
	if shot == SHOTS.size() - 1:
		k = 1.0 - (1.0 - k) * (1.0 - k)
	elif s.get("ease", true):   # it never quite stops, but leans into the move and out of it
		k = lerpf(k, smoothstep(0.0, 1.0, k), 0.55)
	var out := _camera(shot, k)
	out[0] += Vector3(sin(t * 0.7), sin(t * 0.9 + 1.0), 0.0) * 0.012 * minf((out[0] - out[1]).length(), 8.0) * 0.4
	if bar > 87.0 and bar < 96.0:   # a breath in on every beat
		out[2] -= 1.4 * _beat
	return out


## The camera is in place: the sky is hung round it.
func follow(cam: Camera3D) -> void:
	_dome.global_transform = Transform3D(Basis.IDENTITY, cam.global_position)


# --- Looking at it ----------------------------------------------------------------------------------------------------

## A clock moved by hand, for stills.
class HandClock extends BeatClock:
	var at := 0.0

	func audio_time() -> float:
		return at


static func stills_wanted() -> bool:
	return _flag("--film-at=") != ""


static func _flag(named: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(named):
			return a.trim_prefix(named)
	return ""


## `--film-at=4.5,10,60 --film-to=<dir>`: a picture at each of those bars (`all`: early and late in every shot), then the game closes.
func stills() -> void:
	var bars: Array[float] = []
	var ask := _flag("--film-at=")
	if ask == "all":
		for i in SHOTS.size():
			var till: float = SHOTS[i + 1].bar if i + 1 < SHOTS.size() else BARS
			bars.append(lerpf(SHOTS[i].bar, till, 0.25))
			bars.append(lerpf(SHOTS[i].bar, till, 0.85))
	else:
		for b in ask.split_floats(","):
			bars.append(b)
	night.clock.stop()
	var hand := HandClock.new()
	night.add_child(hand)
	hand.set_process(false)
	hand.running = true
	night.clock = hand
	for b in bars:
		var from := maxf(b * BAR - 3.0, 0.0)
		night._next_strike = 0
		while night._next_strike < night.chart.strikes.size() and night.chart.strikes[night._next_strike].t < from:
			night._next_strike += 1
		_bursts.fill(Vector4(0, 0, 0, -100))
		hand.at = from
		while hand.at < b * BAR:
			hand.at = minf(hand.at + 0.1, b * BAR)
			await get_tree().process_frame
			if not is_inside_tree():
				return
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%06.2f_%s.jpg" % [_flag("--film-to="), b, SHOTS[shot].id], 0.9)
	get_tree().quit()
