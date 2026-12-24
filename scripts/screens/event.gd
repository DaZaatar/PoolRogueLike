class_name EventScreen
extends Control

var main: Node
var id: String
var body: RichTextLabel
var opts: VBoxContainer


func _init(m: Node, e: String) -> void:
	main = m
	id = e


func _ready() -> void:
	Ui.full(self)
	Ui.sheet(self)
	add_child(RunBar.new(main))
	var d: Dictionary = Data.EVENTS[id]
	Ui.block(self, Rect2(70, 154, 700, 870), Data.RED)
	Ui.block(self, Rect2(60, 146, 700, 870), Data.INK)
	var ic := Ui.icon(d.icon, 600, Data.PAPER)
	add_child(ic)
	ic.position = Vector2(110, 280)
	Ui.pop(ic, 0.1)
	var t := Ui.script(d.name, 116)
	add_child(t)
	t.position = Vector2(820, 130)
	while Ui.font("yellowtail").get_string_size(d.name, 0, -1, t.get_theme_font_size("font_size")).x > 1020:
		t.add_theme_font_size_override("font_size", t.get_theme_font_size("font_size") - 4)
	Ui.block(self, Rect2(820, 294, 1040, 7), Data.INK)
	body = Ui.wrap(d.text, 40, 1040)
	add_child(body)
	body.position = Vector2(820, 320)
	opts = Ui.vbox(18, BoxContainer.ALIGNMENT_END)
	add_child(opts)
	opts.position = Vector2(820, 560)
	opts.size = Vector2(1040, 464)
	for o: Dictionary in d.options:
		var b := Ui.button(o.label, _pick.bind(o.fx), 56)
		b.custom_minimum_size = Vector2(1040, 142)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not Run.event_ok(o.get("need", ""))
		Ui.tighten(b, 26, 8, 56)
		var hint := Ui.label(o.hint, 30, Data.INK if not b.disabled else Data.DIM, "barlow700")
		b.add_child(hint)
		hint.position = Vector2(25, 86)
		b.mouse_entered.connect(func(): if not b.disabled: hint.add_theme_color_override("font_color", Data.PAPER))
		b.mouse_exited.connect(func(): if not b.disabled: hint.add_theme_color_override("font_color", Data.INK))
		opts.add_child(b)


func _pick(fx: String) -> void:
	if fx == "none":
		main.bar()
		return
	Sfx.play("heat")
	body.text = Run.apply_event(fx)
	for c in opts.get_children():
		c.queue_free()
	opts.add_child(Ui.button("On to the bar", main.bar, 56, true))
