class_name SpinWidget
extends Control
## Cue ball face: drag the dot to choose where the tip lands.

var spin := Vector2.ZERO     # x: right english, y: follow (+) / draw (-)
var _drag := false


func _init() -> void:
	custom_minimum_size = Vector2(192, 176)
	size = custom_minimum_size


func _center() -> Vector2:
	return Vector2(size.x / 2, 76)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if _drag:
				_put(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			set_spin(Vector2.ZERO)
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_put(e.position)


func _put(p: Vector2) -> void:
	var v := (p - _center()) / 48.0
	v = Vector2(v.x, -v.y)
	set_spin(v if v.length() >= 0.08 else Vector2.ZERO)     # easy to drop on dead centre


func set_spin(v: Vector2) -> void:
	spin = v.limit_length(1.0)
	queue_redraw()


func words() -> String:
	var a := ""
	if absf(spin.y) > 0.2:
		a = "TOP" if spin.y > 0 else "BACK"
	if absf(spin.x) > 0.2:
		a += (" " if a else "") + ("LEFT" if spin.x < 0 else "RIGHT")
	return a + " SPIN" if a else "CENTRE"


func _draw() -> void:
	var c := _center()
	var K := Data.INK
	draw_circle(c + Vector2(5, 6), 64, K, true, -1, true)
	draw_circle(c, 66, K, true, -1, true)
	draw_circle(c, 61, Data.PAPER, true, -1, true)
	draw_circle(c, 48, K, false, 2.5, true)
	draw_dashed_line(c - Vector2(48, 0), c + Vector2(48, 0), K, 2.5, 6)
	draw_dashed_line(c - Vector2(0, 48), c + Vector2(0, 48), K, 2.5, 6)
	var p := c + Vector2(spin.x, -spin.y) * 48
	draw_circle(p, 15, K, true, -1, true)
	draw_circle(p, 11, Data.RED, true, -1, true)
	draw_string(Ui.font("league"), Vector2(0, 169), words(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, K)
