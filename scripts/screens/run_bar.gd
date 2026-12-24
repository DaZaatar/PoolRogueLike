class_name RunBar
extends PanelContainer
## Strip along the top of between-table screens: souls, cash, charms, hexes, rack.

var main: Node
var row: HBoxContainer


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	offset_left = 24
	offset_right = -24
	offset_top = 14
	add_theme_stylebox_override("panel", Ui.box(Color("140a0ee6"), Color("5a3d28"), 2, 8, 8))
	row = Ui.hbox(8)
	row.custom_minimum_size.y = 74
	add_child(row)
	refresh()
	Run.changed.connect(refresh)


func refresh() -> void:
	for c in row.get_children():
		c.queue_free()
	for i in Run.souls:
		row.add_child(Ui.icon("candle-flame", 36, Color("ffcf7a")))
	row.add_child(Ui.label("  $%d  " % Run.cash, 48, Data.BRASS, "bebas"))
	for e in Run.charms:
		var t := Ui.image("res://assets/icons/charm_%s.png" % e.id, 68)
		t.mouse_filter = MOUSE_FILTER_STOP
		t.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		Ui.tip(t, func(): return Ui.charm_tip(e.id, e, "Right-click to sell for $%d" % Run.sell_price(e.id)))
		t.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				var i := Run.charms.find(e)
				if i >= 0:
					Sfx.play("coin", -3)
					Run.sell_charm(i))
		row.add_child(t)
	for i in Run.MAX_CHARMS - Run.charms.size():
		var s := Panel.new()
		s.custom_minimum_size = Vector2(60, 60)
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.add_theme_stylebox_override("panel", Ui.box(Color("0c0609"), Color("3a2a26"), 2, 33, 0))
		s.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(s)
	var gap := Control.new()
	gap.custom_minimum_size.x = 8
	row.add_child(gap)
	for id in Run.hexes:
		var t := Ui.image("res://assets/icons/hex_%s.png" % id, 56)
		t.mouse_filter = MOUSE_FILTER_STOP
		Ui.tip(t, func(): return [Data.HEXES[id].name, Data.HEXES[id].desc, Data.VIOLET, "Hex: used at the table"])
		row.add_child(t)
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	sp.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(sp)
	for r in Run.rack:
		var b := Ui.ball(r.num, r.kind, 36)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.mouse_filter = MOUSE_FILTER_STOP
		Ui.tip(b, func(): return ["%d ball, %s" % [r.num, Data.KINDS[r.kind].name], Data.KINDS[r.kind].desc, Data.CREAM, "Worth %d points" % (10 + r.num)])
		row.add_child(b)
	row.add_child(Ui.button("Menu", main.show_pause, 20))
