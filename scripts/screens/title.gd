class_name TitleScreen
extends Control

var main: Node


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color("0c0609f8"))
	g.set_color(1, Color("0c060900"))
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	grad.texture = gt
	Ui.full(grad)
	grad.anchor_right = 0.72
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(grad)
	var dev := Ui.image("res://assets/portraits/scratch.png", 900)
	add_child(dev)
	dev.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	dev.offset_left = -930
	dev.offset_top = -880
	dev.offset_right = 0
	dev.offset_bottom = 40
	var tw := create_tween().set_loops()
	tw.tween_property(dev, "offset_top", -896.0, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(dev, "offset_top", -880.0, 2.6).set_trans(Tween.TRANS_SINE)
	var v := Ui.vbox(10)
	add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	v.offset_left = 120
	v.offset_right = 900
	v.offset_top = 130
	v.add_child(Ui.label("NINE CIRCLES.  FIFTEEN BALLS.  ONE SOUL.", 26, Data.DIM, "barlow700"))
	var t1 := Ui.label("Old", 118, Data.CREAM, "limelight")
	var t2 := Ui.label("Scratch", 190, Data.RED, "limelight")
	for t: Label in [t1, t2]:
		t.add_theme_constant_override("line_spacing", -20)
		t.add_theme_constant_override("outline_size", 14)
		t.add_theme_color_override("font_outline_color", Color("0c0609"))
	var logo := Control.new()
	logo.custom_minimum_size = Vector2(780, 290)
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo.add_child(t1)
	logo.add_child(t2)
	t1.position = Vector2(0, -20)
	t2.position = Vector2(-6, 52)
	v.add_child(logo)
	v.add_child(Ui.wrap("You died owing the Devil. He plays pool. So do you.", 28, 620))
	var sp := Control.new()
	sp.custom_minimum_size.y = 24
	v.add_child(sp)
	var bs := Ui.vbox(12)
	bs.size_flags_horizontal = SIZE_SHRINK_BEGIN
	v.add_child(bs)
	var items := []
	if Run.has_save():
		items.append(["Continue", main.resume_run])
	items.append_array([["New run", main.choose_cue], ["How to play", main.show_help], ["Settings", main.show_pause], ["Quit", func(): get_tree().quit()]])
	for it: Array in items:
		var b := Ui.button(it[0], it[1], 32)
		b.custom_minimum_size.x = 320
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bs.add_child(b)
	if Save.s.runs > 0:
		v.add_child(Ui.label("Runs %d    Wins %d    Deepest circle %d    Best shot %s" % [Save.s.runs, Save.s.wins, mini(9, Save.s.best_floor + 1), TableScreen._n(Save.s.best_shot)], 21, Data.DIM))
