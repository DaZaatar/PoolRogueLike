class_name RunBar
extends Control
## Strip along the top of between-table screens: souls, cash, charms, hexes, rack.

var main: Node
var row: HBoxContainer


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	size = Vector2(1920, 96)
	mouse_filter = MOUSE_FILTER_IGNORE
	Ui.block(self, Rect2(0, 0, 1920, 90), Data.CARD)
	Ui.block(self, Rect2(0, 90, 1920, 6), Data.INK)
	row = Ui.hbox(7)
	row.position = Vector2(24, 0)
	row.size = Vector2(1872, 90)
	add_child(row)
	refresh()
	Run.changed.connect(refresh)


func _mid(c: Control) -> void:
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(c)


func refresh() -> void:
	for c in row.get_children():
		c.queue_free()
	for i in Run.souls:
		_mid(TableScreen.Candle.new())
	_mid(Ui.poster(" $%d  " % Run.cash, 58, Data.RED))
	for e in Run.charms:
		var t := Matchbox.new(e.id, Vector2(66, 72), false)
		t.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		Ui.tip(t, func(): return Ui.charm_tip(e.id, e, "Right-click to sell for $%d" % Run.sell_price(e.id)))
		t.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				var i := Run.charms.find(e)
				if i >= 0:
					Sfx.play("coin", -3)
					Run.sell_charm(i))
		_mid(t)
	for i in Run.MAX_CHARMS - Run.charms.size():
		_mid(TableScreen.EmptySlot.new(Vector2(66, 72)))
	var gap := Control.new()
	gap.custom_minimum_size.x = 10
	row.add_child(gap)
	for i in Run.MAX_HEXES:
		if i < Run.hexes.size():
			_mid(TableScreen.hex_tag(Run.hexes[i], Vector2(150, 50), 24))
		else:
			_mid(TableScreen.EmptySlot.new(Vector2(150, 50)))
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	sp.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(sp)
	var balls := Ui.hbox(-5)
	for r in Run.rack:
		var b := Ui.ball(r.num, r.kind, 46)
		b.mouse_filter = MOUSE_FILTER_STOP
		Ui.tip(b, func(): return ["%d ball, %s" % [r.num, Data.KINDS[r.kind].name], Data.KINDS[r.kind].desc, Data.INK, "Worth %d points" % (10 + r.num)])
		balls.add_child(b)
	_mid(balls)
	_mid(Ui.button("Menu", main.show_pause, 28))
