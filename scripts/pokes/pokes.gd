class_name Pokes
extends RefCounted
## The silly things to poke in Wickwater (THE-334): which there are and which square each stands in. District3D asks as it builds a
## square, last of all, and finds them free ground. What each one does is in its own script; what they share is in Poke.

const PREFIX := "poke:"
const KINDS := {
	"steamer": preload("res://scripts/pokes/steamer_poke.gd"),
	"signpost": preload("res://scripts/pokes/signpost_poke.gd"),
	"post_box": preload("res://scripts/pokes/post_box_poke.gd"),
	"doors": preload("res://scripts/pokes/doors_poke.gd"),
	"choir": preload("res://scripts/pokes/choir_poke.gd"),
	"turnip": preload("res://scripts/pokes/turnip_poke.gd"),
	"striker": preload("res://scripts/pokes/striker_poke.gd"),
	"hay": preload("res://scripts/pokes/hay_poke.gd"),
	"gong": preload("res://scripts/pokes/gong_poke.gd"),
	"balloon": preload("res://scripts/pokes/balloon_poke.gd"),
	"unseen": preload("res://scripts/pokes/unseen_poke.gd"),
	"frog": preload("res://scripts/pokes/stone_frog_poke.gd"),
	"drum": preload("res://scripts/pokes/drum_poke.gd"),
	"desk": preload("res://scripts/pokes/desk_poke.gd"),
}
## Things that were already standing there (NewModels.EXTRAS) and now answer: model -> kind.
const ON_MODEL := {"stone_frog": "frog", "festival_drum": "drum", "registration_desk": "desk"}
## New ones, as NewModels.EXTRAS: [kind, which way from the middle (degrees), how far out (share of the square), {}, room it needs].
const PLACES := {
	"B": [["post_box", 130.0, 0.6, {}, 0.7]],
	"C": [["steamer", 180.0, 0.45, {}, 0.8]],
	"D": [["signpost", 60.0, 0.35, {}, 0.6]],
	"OC.c1": [["doors", 270.0, 0.35, {}, 1.2]],
	"RR.c": [["signpost", 200.0, 0.35, {}, 0.6]],
	"RR.c1": [["choir", 90.0, 0.4, {}, 1.4]],
	"RR.b2": [["turnip", 20.0, 0.5, {}, 1.2]],
	"BG.c1": [["striker", 200.0, 0.55, {}, 0.9]],
	"BG.e1": [["choir", 120.0, 0.45, {}, 1.4]],
	"BG.f1": [["hay", 250.0, 0.5, {}, 1.5]],
	"CH.f1": [["gong", 45.0, 0.55, {}, 0.9]],
	"SB.c": [["balloon", 40.0, 0.5, {}, 0.8]],
	"SB.c2": [["unseen", 90.0, 0.5, {}, 1.2]],
}


## Stands one of `kind` at `at` in `square`, over `model` when that is already there.
static func attach(host: Node3D, kind: String, square: String, at: Vector3, yaw: float, model: Node3D = null) -> Poke:
	var p := (KINDS[kind] as GDScript).new() as Poke
	p.name = "Poke_" + kind
	p.kind = kind
	p.id = PREFIX + kind + ":" + square
	p.model = model
	p._host = host
	p.position = at
	p.rotation.y = yaw
	host.add_child(p)
	return p
