class_name SpinWidget
extends Control
## Cue ball face: drag the dot to choose where the tip lands.

var spin := Vector2.ZERO     # x: right english, y: follow (+) / draw (-)
var _drag := false


func _ready() -> void:
	custom_minimum_size = Vector2(132, 132)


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
	var v := (p - size / 2) / (size.x * 0.36)
	set_spin(Vector2(v.x, -v.y))


func set_spin(v: Vector2) -> void:
	spin = v.limit_length(1.0)
	if spin.length() < 0.08:
		spin = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var c := size / 2
	var r := size.x * 0.48
	draw_circle(c, r, Color("5a3d28"), true, -1, true)
	draw_circle(c, r - 3, Color("e9dcc0"), true, -1, true)
	draw_circle(c + Vector2(-r, -r) * 0.18, r * 0.72, Color("fbf3e0"), true, -1, true)
	draw_circle(c, r * 0.75, Color("00000022"), false, 1.5, true)
	draw_line(c - Vector2(r * 0.75, 0), c + Vector2(r * 0.75, 0), Color("00000022"), 1.5)
	draw_line(c - Vector2(0, r * 0.75), c + Vector2(0, r * 0.75), Color("00000022"), 1.5)
	var p := c + Vector2(spin.x, -spin.y) * size.x * 0.36
	draw_circle(p, 11, Color("7a160e"), true, -1, true)
	draw_circle(p, 8, Color("e0452f"), true, -1, true)
