class_name RunBar
extends Control
## Strip along the top of between-table screens: souls, cash, charms, hexes, rack.

var main: Node
var row: HBoxContainer
var charms := CharmRow.new(Vector2(66, 72), 7, false, true)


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
	charms.host = get_parent()
	refresh()
	Run.changed.connect(refresh)


func _mid(c: Control) -> void:
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(c)


func refresh() -> void:
	for c in row.get_children():
		row.remove_child(c)
		if c != charms:
			c.queue_free()
	for i in Run.souls:
		_mid(TableScreen.Candle.new())
	_mid(Ui.poster(" %s  " % Run.money(), 58, Data.RED))
	_mid(charms)
	charms.refresh()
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
