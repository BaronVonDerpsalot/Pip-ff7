class_name MenuPicker
extends Control
## Shows which row of a menu is picked: a lit signpost arm over the row with the pointing glove at its left end (LitArm).
## It glides from row to row, flashes on a pick and shakes its head at something that can't be done. Put it last, over
## the menu's windows, and leave HAND_ROOM free at the left of every row.
## A row with a picture in it names it in its meta "picture", so that the arm leaves it in colour.

## The space a row leaves on its left for the hand.
const HAND_ROOM := 72.0

var _row: Control
var _at := Rect2()
var _jump := 0  # frames until the new page's layout has settled; it's hidden and jumps rather than glides
var _flash := 0.0
var _shake := 0.0
var _arm := LitArm.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_arm)
	visible = false


## Points at `row`. `jump` puts it there at once (a page that has just been built).
func point_at(row: Control, jump := false) -> void:
	_row = row
	if jump or not visible:
		_jump = 2
	if row == null:
		visible = false


func flash() -> void:
	_flash = 1.0


func refuse() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(_row) or not _row.is_visible_in_tree():
		visible = false
		return
	var want := _row.get_global_rect().grow_individual(0, 2, 8, 2)
	if _jump > 0:
		_jump -= 1
		visible = _jump == 0
		_at = want
	else:
		visible = true
		var k := 1.0 - exp(-delta * 26.0)
		_at = Rect2(_at.position.lerp(want.position, k), _at.size.lerp(want.size, k))
	_flash = move_toward(_flash, 0.0, delta * 5.0)
	_shake = move_toward(_shake, 0.0, delta * 3.5)
	var nudge := sin(_shake * 22.0) * 9.0 * _shake
	_arm.flash = _flash
	var picture := _row.get_meta("picture") as Control if _row.has_meta("picture") else null
	_arm.lay(Rect2(_at.position + Vector2(18.0 + nudge, 0.0), _at.size - Vector2(18.0, 0.0)),
			picture.get_global_rect() if picture != null else Rect2())
