class_name MatchRow
extends Control
## Strokes left, as a box of matches. Struck ones stay in the box, burnt.

var left := 0
var total := 10
var text := ""


func _init() -> void:
	custom_minimum_size = Vector2(226, 176)
	size = custom_minimum_size


func show_strokes(n: int, of: int, t: String) -> void:
	left = n
	total = maxi(of, n)
	text = t
	queue_redraw()


func _draw() -> void:
	var K := Data.INK
	draw_rect(Rect2(0, 76, 226, 100), Data.RED)
	draw_rect(Rect2(0, 158, 226, 12), K)
	var step := minf(21.6, 212.0 / maxi(total, 1))
	var w := minf(10.0, step * 0.5)
	for i in total:
		var x := 9.0 + i * step
		if i < left:
			draw_rect(Rect2(x - 1, 16, w + 2, 62), K)
			draw_rect(Rect2(x + 1.5, 20, w - 3, 56), Data.CARD if left > 2 else Data.RED)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 22), Vector2(x - 1, 4), Vector2(x + w / 2, -3), Vector2(x + w + 1, 4), Vector2(x + w + 3, 22)]), K)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(x, 77), Vector2(x + w * 0.15, 36), Vector2(x + w * 0.7, 18), Vector2(x + w * 0.75, 42), Vector2(x + w, 77)]), K)
	draw_string(Ui.font("league"), Vector2(0, 139), text, HORIZONTAL_ALIGNMENT_CENTER, 226, 50, Data.PAPER)
