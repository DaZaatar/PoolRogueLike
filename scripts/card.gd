class_name Card
extends Button
## A selectable card: picture, title, description, optional price tag.

var picture: Control
var price_label: Label


static func make(pic: Control, title: String, desc: String, color: Color, cb: Callable, opts := {}) -> Card:
	var c := Card.new()
	var w: float = opts.get("w", 270.0)
	var h: float = opts.get("h", 380.0)
	c.custom_minimum_size = Vector2(w, h)
	c.focus_mode = Control.FOCUS_NONE
	c.picture = pic
	c.add_theme_stylebox_override("normal", Ui.box(Color("1c1015f5"), Color(color, 0.55), 2, 10))
	c.add_theme_stylebox_override("hover", Ui.box(Color("32161bfa"), color, 3, 10))
	c.add_theme_stylebox_override("pressed", Ui.box(Color("4a1a1a"), color, 3, 10))
	c.add_theme_stylebox_override("disabled", Ui.box(Color("120b0ef0"), Color("3a2a26"), 2, 10))
	var v := Ui.vbox(8)
	Ui.full(v)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 18
	v.offset_bottom = -14
	c.add_child(v)
	if opts.has("tag"):
		v.add_child(Ui.label(opts.tag, 18, Color(color, 0.9), "barlow700", HORIZONTAL_ALIGNMENT_CENTER))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var tl := Ui.label(title, opts.get("ts", 28), color, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tl)
	var d := Ui.wrap(desc, opts.get("ds", 21), w - 40, Data.CREAM, true)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	if opts.has("foot"):
		c.price_label = Ui.label(opts.foot, 28, Data.BRASS, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(c.price_label)
	c.pressed.connect(func():
		Sfx.play("card", -4)
		cb.call())
	c.mouse_entered.connect(c._hover.bind(true))
	c.mouse_exited.connect(c._hover.bind(false))
	return c


func _hover(on: bool) -> void:
	if disabled:
		return
	if on:
		Sfx.play("hover", -10)
	pivot_offset = size / 2
	z_index = 1 if on else 0
	create_tween().tween_property(self, "scale", Vector2.ONE * (1.045 if on else 1.0), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
