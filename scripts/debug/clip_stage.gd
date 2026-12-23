class_name ClipStage
extends RefCounted
## The debug menu's "Animations" page: puts any two-legged creature beside Pip to play any of the shared clips
## (KitCreature.CLIP_FILES), or has the villagers near him play it.

const NEAR := 14.0
const WHO := {"Mushroom, green": "grunt_green", "Mushroom, purple": "grunt_purple", "Mushroom soldier": "warrior_shroom_cel",
	"Mushroom king": "mushroom_king", "Otter": "otter", "Frog": "frog", "Squirrel": "squirrel_gent", "Mouse child": "mouse_child", "Foreman": "foreman_cel"}

static var clip := "scheme"
static var who := "Mushroom soldier"
static var _shown: Array[KitCreature] = []
static var _names: Array[String] = []


## Every shared clip's name, file by file.
static func names() -> Array[String]:
	if _names.is_empty():
		for path in KitCreature.CLIP_FILES:
			var src := KitCreature._open_clips(path, false)
			if src.is_empty():
				continue
			for n in (src[1] as AnimationPlayer).get_animation_list():
				if not _names.has(String(n)):
					_names.append(String(n))
			(src[2] as Node).free()
	return _names


## Stands `who` in front of Pip, playing the clip over and over.
static func show(pip: Node3D) -> void:
	clear()
	if not ResourceLoader.exists("res://assets/creatures/%s/%s_live.glb" % [WHO[who], WHO[who]]):
		return   # some are left out of the Windows build
	var kc := KitCreature.new()
	kc.creature = WHO[who]
	kc.height = 1.2
	kc.walking = true
	kc.action = clip
	pip.get_parent().add_child(kc)
	kc.global_position = pip.global_position + Vector3(1.6, 0.0, 0.6)
	_shown.append(kc)


static func change(to: String) -> void:
	clip = to
	for kc in _shown:
		if is_instance_valid(kc):
			kc.action = to


static func clear() -> void:
	for kc in _shown:
		if is_instance_valid(kc):
			kc.queue_free()
	_shown.clear()


## The villagers near Pip do it once.
static func everyone(place: Node, pip: Node3D) -> void:
	for n: Dictionary in place.get("_active_npcs"):
		var body := NpcReact.body_of(n)
		if body == null or body.global_position.distance_to(pip.global_position) > NEAR:
			continue
		if body is KitCreature:
			(body as KitCreature).play_clip(clip)
			continue
		var anim := NpcReact._anim(body)
		if anim == null:
			continue
		var secs := SharedClips.act(anim, clip)
		if secs > 0.0:
			place.get_tree().create_timer(minf(secs, 8.0)).timeout.connect(func() -> void:
				if is_instance_valid(anim):
					SharedClips.stop_act(anim))
