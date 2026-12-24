class_name Toast
extends PanelContainer


static func show_on(p: Control, text: String) -> void:
	Sfx.play("deny", -4)
	for c in p.get_children():
		if c is Toast:
			c.queue_free()
	var t := Toast.new()
	t.add_theme_stylebox_override("panel", Ui.box(Color("3a1014f5"), Data.RED, 2, 8, 16))
	t.add_child(Ui.label(text, 28, Data.CREAM, "barlow700"))
	t.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(t)
	t.reset_size()
	t.position = Vector2((p.size.x - t.size.x) / 2, p.size.y - 150)
	Ui.pop(t)
	var tw := t.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(t, "modulate:a", 0.0, 0.3)
	tw.tween_callback(t.queue_free)
