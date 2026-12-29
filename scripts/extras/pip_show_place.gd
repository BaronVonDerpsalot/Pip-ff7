class_name PipShowPlace
extends EndingPlace
## Where Pip shows things off from Extras (PipPresents): the ending's lamp-lit marsh road at night. For the film there is a
## bedsheet pegged between two posts and a projector on a crate with Firefly in it for a bulb; for the QR code there is a
## card nearly as big as he is, which he lugs in and holds up. Only what is seen lives here: the running order, the words
## and the buttons are PipPresents'.

const SHEET_AT := Vector3(0.0, 1.5, -4.0)
const SHEET := Vector2(3.52, 1.98)
const CRATE_AT := Vector3(1.25, 0.0, 0.7)
const LENS := Vector3(1.25, 0.88, 0.35)
const SEAT_AT := Vector3(-0.95, 0.0, -1.0)
const BY_CRATE := Vector3(0.62, 0.0, 0.85)
const CARD := 0.8            ## metres each way; it stands on the ground and comes up to just under his eyes
const BEHIND_CARD := 0.33
const CARRY_LIFT := 0.1
const WALK_IN := 2.3

## Where the camera stands, what it looks at, and its field of view.
const VIEWS := {
	&"start": [Vector3(-0.9, 1.35, 5.0), Vector3(0.25, 1.05, -1.5), 38.0],
	&"seated": [Vector3(-1.7, 1.25, 2.9), Vector3(-0.1, 1.15, -4.0), 38.0],
	&"round": [Vector3(-1.9, 1.05, 1.7), Vector3(-0.35, 0.95, -4.0), 42.0],
	&"code": [Vector3(0.0, 0.6, 3.6), Vector3(0.0, 0.6, 0.0), 24.5],
}

var card: Node3D
var arms: PipHoldArms

var _pose: PipRestPose
var _face: PipFace
var _cloth: ShaderMaterial
var _digit: Label3D
var _reels: Array[Node3D] = []
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _shot := [Vector3.ZERO, Vector3.FORWARD, 40.0]
var _shot_from := []
var _shot_to := []
var _shot_t := 1.0
var _shot_seconds := 1.0
var _shake := 0.0
var _spin := 0.0             # how fast the reels go, 0 to 1
var _sit := 0.0
var _hands: Array[Node3D] = []
var _going: Tween            # Pip on his way to his seat, or turning round on it


## The place as a picture the size of the screen, set out for the film or for the code. `picture.get_meta(&"place")` is it.
static func picture(for_film: bool) -> TextureRect:
	var port := SubViewport.new()
	port.size = VIEW
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var place := PipShowPlace.new()
	place.which = &"film" if for_film else &"code"
	port.add_child(place)
	var out := TextureRect.new()
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.size = Vector2(VIEW)
	out.add_child(port)
	out.texture = port.get_texture()
	out.set_meta(&"place", place)
	place._picture = out
	return out


func _ready() -> void:
	super()
	_cam.near = 0.1
	for lights in find_children("*", "CPUParticles3D", false, false):
		(lights as CPUParticles3D).position.z -= 14.0   # the marsh's little lights stay behind the sheet and the card
	for i in POSTS:
		light_lamp(1.0, i)
	light_windows(1.0)
	_face = PipFace.of(_pip)
	_face.fidgets = false
	var skeleton := _pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_pose = PipRestPose.new()
	skeleton.add_child(_pose)
	arms = PipHoldArms.new()
	skeleton.add_child(arms)
	firefly.scale = Vector3.ONE * 0.5
	if which == &"film":
		_hang_the_sheet()
		_build_projector()
		_pip.position = BY_CRATE
		_pip.rotation.y = -0.25
		firefly.jump_to(CRATE_AT + Vector3(0.0, 1.5, 0.0))
		look_from(&"start", 0.0)
	else:
		_build_card()
		_pip.position = Vector3(WALK_IN, 0.0, -0.05)
		firefly.jump_to(Vector3(WALK_IN - 0.9, 1.1, -0.5))
		look_from(&"code", 0.0)


func _process(delta: float) -> void:
	if not _picture.is_visible_in_tree():
		return
	_t += delta
	_shot_t = minf(_shot_t + delta / _shot_seconds, 1.0)
	var k := smoothstep(0.0, 1.0, _shot_t)
	_shot = [(_shot_from[0] as Vector3).lerp(_shot_to[0], k), (_shot_from[1] as Vector3).lerp(_shot_to[1], k), lerpf(_shot_from[2], _shot_to[2], k)]
	_shake = move_toward(_shake, 0.0, delta * 0.12)
	var jolt := Vector3(0.0, sin(_t * 70.0) * _shake, 0.0)
	_cam.fov = _shot[2]
	_cam.look_at_from_position(_shot[0] + jolt, _shot[1] + jolt, Vector3.UP)
	for reel in _reels:
		reel.rotation.x -= delta * 4.5 * _spin
	_pose.sit = _sit
	if which == &"film":
		firefly.fly_to(_bulb() if _spin > 0.0 else CRATE_AT + Vector3(-0.1, 1.45 + sin(_t * 1.9) * 0.06, 0.2), delta, 5.0)
		firefly.glow = FireflyFollower.GLOW_REST * lerpf(0.75, 0.55, _spin)   # any brighter and her haze hides the reels
	else:
		firefly.fly_to(_pip.position + Vector3(-0.72 + sin(_t * 0.9) * 0.08, 1.0 + sin(_t * 1.7) * 0.07, -0.25), delta, 3.0)


## Moves the camera to one of VIEWS in `seconds` (0: a cut).
func look_from(view_name: StringName, seconds: float) -> void:
	_go(VIEWS[view_name], seconds)


## Moves the camera in until a picture `shape` wide for its height fills the screen, as far as it can.
func look_into_film(shape: float, seconds: float) -> void:
	var fov := 38.0
	var part := _part(shape)
	var tall := maxf(SHEET.y * part.y, SHEET.x * part.x * float(VIEW.y) / VIEW.x)
	_go([SHEET_AT + Vector3(0.0, 0.0, tall * 0.5 / tan(deg_to_rad(fov * 0.5))), SHEET_AT, fov], seconds)
	create_tween().tween_method(func(v: float) -> void: _cloth.set_shader_parameter("stir", v), 1.0, 0.0, seconds)


func _go(to: Array, seconds: float) -> void:
	_shot_from = _shot if seconds > 0.0 else to
	_shot_to = to
	_shot_t = 0.0 if seconds > 0.0 else 1.0
	_shot_seconds = maxf(seconds, 0.01)


func mood(how: StringName) -> void:
	_face.mood = how


# --- The film -----------------------------------------------------------------------------------------------------

func _hang_the_sheet() -> void:
	var wood := _mat(0, TIMBER)
	var top := SHEET_AT.y + SHEET.y * 0.5
	for side: float in [-1.0, 1.0]:
		_cyl(0.1, top + 0.32, wood, Vector3(side * (SHEET.x * 0.5 + 0.22), 0.0, SHEET_AT.z), null, true, 8)
	var line := CylinderMesh.new()
	line.top_radius = 0.014
	line.bottom_radius = 0.014
	line.height = SHEET.x + 0.44
	var rope := _shape(line, _mat(0, Color("d9c49a")), Vector3(0.0, top + 0.02, SHEET_AT.z), 0.0, null, false)
	rope.rotation.z = PI * 0.5
	for i in 5:
		_box(Vector3(0.05, 0.14, 0.05), _mat(0, Color("d98a4a")), Vector3((i / 4.0 - 0.5) * (SHEET.x - 0.1), top - 0.07, SHEET_AT.z + 0.01))
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = SHEET
	plane.subdivide_width = 60
	plane.subdivide_depth = 24
	_cloth = ShaderMaterial.new()
	_cloth.shader = preload("res://scripts/extras/bedsheet.gdshader")
	_cloth.set_shader_parameter("wide", SHEET.x / SHEET.y)
	_shape(plane, _cloth, SHEET_AT, 0.0, null, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_digit = Label3D.new()
	_digit.font = UIStyle.board_font()
	_digit.font_size = 300
	_digit.pixel_size = 0.0032
	_digit.modulate = Color(0.17, 0.12, 0.13)
	_digit.outline_size = 0
	_digit.shaded = false
	_digit.position = SHEET_AT + Vector3(0.0, 0.0, 0.07)
	add_child(_digit)


func _build_projector() -> void:
	var rig := Node3D.new()
	rig.position = CRATE_AT
	add_child(rig)
	rig.look_at_from_position(CRATE_AT, Vector3(SHEET_AT.x, 0.0, SHEET_AT.z), Vector3.UP)
	var wood := _mat(0, Color("8a5a38"))
	var tin := _mat(0, Color("8f3f38"))
	var brass := _mat(0, Color("d8a648"))
	_box(Vector3(0.56, 0.5, 0.56), wood, Vector3.ZERO, 0.0, rig)
	for y: float in [0.06, 0.36]:
		_box(Vector3(0.6, 0.09, 0.6), _mat(0, TIMBER), Vector3(0.0, y, 0.0), 0.0, rig)
	_box(Vector3(0.26, 0.36, 0.5), tin, Vector3(0.0, 0.5, 0.04), 0.0, rig)
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.085
	barrel.bottom_radius = 0.06
	barrel.height = 0.22
	_shape(barrel, brass, Vector3(0.0, 0.75, -0.27), 0.0, rig).rotation.x = -PI * 0.5
	for z: float in [-0.2, 0.28]:   # the two reels, up on their arms
		var reel := Node3D.new()
		reel.position = Vector3(0.0, 1.13, z)
		rig.add_child(reel)
		for ring: Array in [[0.46, 0.05, Color("e8d9b0")], [0.13, 0.09, Color("8f3f38")]]:
			var disc := CylinderMesh.new()
			disc.top_radius = float(ring[0]) * 0.5
			disc.bottom_radius = disc.top_radius
			disc.height = ring[1]
			_shape(disc, _mat(0, ring[2]), Vector3.ZERO, 0.0, reel).rotation.z = PI * 0.5
		for i in 5:
			var hole := CylinderMesh.new()
			hole.top_radius = 0.045
			hole.bottom_radius = 0.045
			hole.height = 0.056
			var a := TAU * i / 5.0
			_shape(hole, _mat(0, Color("3a3040")), Vector3(0.0, cos(a) * 0.15, sin(a) * 0.15), 0.0, reel, false).rotation.z = PI * 0.5
		_reels.append(reel)
	_beam = MeshInstance3D.new()
	_beam.mesh = _beam_mesh()
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.vertex_color_use_as_albedo = true
	_beam_mat.disable_fog = true
	_beam_mat.albedo_color = Color(1.0, 0.93, 0.75, 0.0)
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


## Four thin walls of light from the lens to the sheet's corners, fading as they go.
func _beam_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends: Array[Vector3] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		ends.append(SHEET_AT + Vector3(c.x * SHEET.x * 0.5, c.y * SHEET.y * 0.5, 0.06))
	for i in 4:
		st.set_color(Color(1, 1, 1, 0.55))
		st.add_vertex(LENS)
		st.set_color(Color(1, 1, 1, 0.08))
		st.add_vertex(ends[i])
		st.add_vertex(ends[(i + 1) % 4])
	return st.commit()


## Firefly's place behind the lens.
func _bulb() -> Vector3:
	return CRATE_AT + Vector3(0.42, 0.78, 0.3)


## The share of the sheet, across and down, that a picture of this shape covers.
func _part(shape: float) -> Vector2:
	var own := SHEET.x / SHEET.y
	return Vector2(minf(shape / own, 1.0), minf(own / shape, 1.0))


## The projector starts, or stops.
func run_projector(on: bool, seconds := 0.6) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(self, "_spin", 1.0 if on else 0.0, seconds)
	t.tween_property(_beam_mat, "albedo_color:a", 0.2 if on else 0.0, seconds)
	t.tween_method(func(v: float) -> void: _cloth.set_shader_parameter("lit", v), 0.0 if on else 1.0, 1.0 if on else 0.0, seconds)


## The countdown's number, and how far round its clock has gone. "" clears it.
func count(number: String, sweep := -1.0) -> void:
	_digit.text = number
	_cloth.set_shader_parameter("sweep", sweep)


## Puts the film on the sheet, or takes it off again (null).
func show_film(film: Texture2D, shape := 1.0) -> void:
	_cloth.set_shader_parameter("film_on", 1.0 if film != null else 0.0)
	if film != null:
		_cloth.set_shader_parameter("film", film)
		_cloth.set_shader_parameter("film_part", _part(shape))


## Pip trots from the projector to his place on the grass, and sits down with his back to us.
func sit_down(seconds: float) -> void:
	var way := SEAT_AT - _pip.position
	pip_does("pip_run")
	var t := _new_going()
	t.tween_property(_pip, "rotation:y", atan2(way.x, way.z), 0.12)
	t.parallel().tween_property(_pip, "position", SEAT_AT, seconds * 0.6)
	t.tween_callback(pip_does.bind("pip_idle"))
	t.tween_property(_pip, "rotation:y", -PI + 0.25, seconds * 0.15)
	t.tween_property(self, "_sit", 1.0, seconds * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Straight to sitting there: she skipped the opening.
func be_seated() -> void:
	_new_going().kill()
	pip_does("pip_idle")
	_pip.position = SEAT_AT
	_pip.rotation.y = -PI + 0.25
	_sit = 1.0


## He shuffles round on his bottom to look at us, or back to the film.
func turn_round(to_us: bool) -> void:
	_new_going().tween_property(_pip, "rotation:y", -0.35 if to_us else -PI + 0.25, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _new_going() -> Tween:
	if _going != null:
		_going.kill()
	_going = create_tween()
	return _going


# --- The QR code --------------------------------------------------------------------------------------------------

func _build_card() -> void:
	card = Node3D.new()
	card.position = Vector3(WALK_IN, CARRY_LIFT, BEHIND_CARD)
	add_child(card)
	var board := BoxMesh.new()
	board.size = Vector3(CARD, CARD, 0.02)
	_shape(board, _mat(0, Color("c9b48c")), Vector3(0.0, CARD * 0.5, -0.013), 0.0, card, true, 0.012)
	var code := PrivateFilm.code()
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.disable_fog = true
	_face_of_card(CARD, white, 0.0)
	if code != null:
		var ink := white.duplicate() as StandardMaterial3D
		ink.albedo_texture = code
		ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		var shape := Vector2(code.get_size())
		_face_of_card(CARD * 0.86, ink, 0.004, shape / maxf(shape.x, shape.y))
	else:
		var note := Label3D.new()
		note.text = "The QR code goes here\n%s,\nbeside the game" % PrivateFilm.CODE
		note.font = UIStyle.board_font()
		note.font_size = 64
		note.pixel_size = 0.001
		note.modulate = Color(0.15, 0.12, 0.1)
		note.outline_size = 0
		note.position = Vector3(0.0, CARD * 0.5, 0.01)
		card.add_child(note)
	for side: float in [1.0, -1.0]:
		var hand := Node3D.new()
		hand.position = Vector3(side * 0.27, CARD + 0.005, -0.045)
		card.add_child(hand)
		_hands.append(hand)
	for blur: TiltShift3D in get_tree().get_nodes_in_group(TiltShift3D.GROUP):
		blur.strength = 0.0   # a phone has to read this
	arms.left_target = _hands[0]
	arms.right_target = _hands[1]


func _face_of_card(side: float, mat: Material, out: float, shape := Vector2.ONE) -> void:
	var quad := QuadMesh.new()
	quad.size = shape * side
	_shape(quad, mat, Vector3(0.0, CARD * 0.5, out), 0.0, card, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pip comes in from the right with the card in front of him: ears over the top, feet under the bottom.
func lug_in(seconds: float) -> void:
	_pip.rotation.y = -0.9
	pip_does("pip_walk")
	_pip_anim.speed_scale *= 1.35
	create_tween().tween_method(_carry, 0.0, 1.0, seconds)


func _carry(k: float) -> void:
	var x := lerpf(WALK_IN, 0.0, k)
	var step := k * 15.0
	_pip.position.x = x
	card.position = Vector3(x + sin(step) * 0.012, CARRY_LIFT + absf(sin(step)) * 0.03, BEHIND_CARD)
	card.rotation.z = sin(step) * 0.05


## Down it goes, with a jolt, and he comes up over the top of it.
func plonk() -> void:
	_pip.position.x = 0.0
	pip_does("pip_idle")
	var t := create_tween()
	t.tween_property(_pip, "rotation:y", 0.0, 0.15)
	t.parallel().tween_property(card, "position", Vector3(0.0, 0.0, BEHIND_CARD), 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(card, "rotation:z", 0.0, 0.13)
	t.tween_callback(func() -> void: _shake = 0.02)


## A look round one side of the card at her, or back over the top (0). The card stays where it is, for the phone.
func peep(side: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_pip, "position:x", side * 0.14, 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_property(_pip, "rotation:z", -side * 0.16, 0.3).set_trans(Tween.TRANS_SINE)
	for i in _hands.size():   # his paws shuffle along the edge with him
		t.tween_property(_hands[i], "position:x", (0.27 if i == 0 else -0.27) + side * 0.1, 0.3).set_trans(Tween.TRANS_SINE)


## Where on the 1920 x 1080 picture somebody's head is, for their bubble.
func head_of(who: String) -> Vector2:
	if who == "Firefly":
		return on_screen(firefly.global_position)
	return on_screen(_pip.global_position + Vector3(0.0, 0.95 - 0.16 * _sit, 0.0))


## How far to the side of it his bubble has to stand to clear his ears, in the same pixels.
func head_room() -> float:
	return 190.0 if which == &"film" else 340.0
