class_name AngleWidget
extends Control
## Side view of the shot: drag the cue to raise it. Raised + side spin curves, raised + centre jumps.

const MAX := 80.0
const BALL := Vector2(44, 116)

var lift := 0.0
var spin := Vector2.ZERO
var _drag := false


func _init() -> void:
	custom_minimum_size = Vector2(288, 176)
	size = custom_minimum_size


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if _drag:
				_put(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			set_lift(0.0)
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_put(e.position)


func _put(p: Vector2) -> void:
	set_lift(rad_to_deg(atan2(BALL.y - p.y, maxf(p.x - BALL.x, 0.0))))


func set_lift(v: float) -> void:
	lift = clampf(v, 0.0, MAX)
	if lift < 3.0 and _drag:
		lift = 0.0
	queue_redraw()


func words() -> String:
	if lift <= 12.0:
		return "LEVEL"
	return "CURVE" if absf(spin.x) > 0.3 else "JUMP"


func _draw() -> void:
	var K := Data.INK
	var f := Ui.font("league")
	draw_rect(Rect2(0, 136, size.x, 40), Data.GREEN)
	draw_line(Vector2(0, 136), Vector2(size.x, 136), K, 5)
	for i in 9:
		var d := Vector2.from_angle(-deg_to_rad(i * 10.0))
		draw_line(BALL + d * 88, BALL + d * (104 if i % 2 == 0 else 97), K, 4)
	var d := Vector2.from_angle(-deg_to_rad(lift))
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([BALL + d * 23 + n * 4, BALL + d * 82 + n * 7, BALL + d * 82 - n * 7, BALL + d * 23 - n * 4]), K)
	draw_line(BALL + d * 24, BALL + d * 33, Data.PAPER, 6)
	draw_line(BALL + d * 58, BALL + d * 64, Data.RED, 12)
	draw_circle(BALL, 21, K, true, -1, true)
	draw_circle(BALL, 17, Data.PAPER, true, -1, true)
	draw_string(f, Vector2(0, 122), "%d°" % roundi(lift), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14, 54, Data.RED)
	draw_string(f, Vector2(14, 166), "CUE ANGLE" if lift <= 12.0 else "CUE RAISED", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Data.PAPER)
	draw_string(f, Vector2(0, 166), words(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14, 28, Data.PAPER)
