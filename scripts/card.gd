class_name Card
extends Button
## Something you can pick: a printed label with a block of ink on top and the small print underneath.

var picture: Control
var price_label: Label


static func make(pic: Control, title: String, desc: String, color: Color, cb: Callable, opts := {}) -> Card:
	var c := Card.new()
	var w: float = opts.get("w", 290.0)
	var h: float = opts.get("h", 440.0)
	var bh: float = opts.get("block", h * 0.42)
	c.custom_minimum_size = Vector2(w, h)
	c.focus_mode = Control.FOCUS_NONE
	c.picture = pic
	c.add_theme_stylebox_override("normal", Ui.box(Data.CARD, Data.INK, 5, 0))
	c.add_theme_stylebox_override("hover", Ui.box(Data.CARD, Data.RED, 9, 0))
	c.add_theme_stylebox_override("pressed", Ui.box(Data.PAPER, Data.RED, 9, 0))
	c.add_theme_stylebox_override("disabled", Ui.box(Data.PAPER, Data.DIM, 4, 0))
	Ui.block(c, Rect2(9, 9, w - 18, bh - 9), color)
	Ui.block(c, Rect2(5, bh, w - 10, 5), Data.INK if color != Data.DIM else Data.DIM)
	var top := Ui.vbox(2, BoxContainer.ALIGNMENT_CENTER)
	top.position = Vector2(9, 9)
	top.size = Vector2(w - 18, bh - 9)
	c.add_child(top)
	if opts.has("tag"):
		top.add_child(Ui.poster(opts.tag, 24, Data.PAPER, HORIZONTAL_ALIGNMENT_CENTER))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top.add_child(pic)
	var v := Ui.vbox(5)
	v.position = Vector2(20, bh + 12)
	v.size = Vector2(w - 40, h - bh - 24)
	c.add_child(v)
	var ts: int = opts.get("ts", 38)
	while ts > 20 and Ui.font("league").get_string_size(title.to_upper(), 0, -1, ts).x > w - 40:
		ts -= 1
	v.add_child(Ui.poster(title, ts, Data.INK if color != Data.DIM else Data.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	var d := Ui.wrap(desc, opts.get("ds", 23), w - 40, Data.INK if color != Data.DIM else Data.DIM, true)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	if opts.has("foot"):
		c.price_label = Ui.poster(opts.foot, opts.get("fs", 40), Data.RED, HORIZONTAL_ALIGNMENT_CENTER)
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
	create_tween().tween_property(self, "rotation", 0.018 if on else 0.0, 0.08)
