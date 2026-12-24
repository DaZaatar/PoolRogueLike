class_name CharmRow
extends Control
## Your charms, in order. Drag one to move it. Where selling is allowed, a click opens a small menu:
## nothing is ever sold on a single click.

const DRAG_START := 10.0

var box: Vector2
var gap: float
var named: bool
var can_sell: bool
var host: Control          # where the sell menu opens: over everything else on the screen
var nodes := []            # [charm id, Matchbox] in order
var _held := -1            # charm under the pressed mouse button
var _slot := -1            # where it would land, once it is being dragged
var _from := Vector2.ZERO
var _stale := false


func _init(size_: Vector2, gap_: float, with_names: bool, selling: bool) -> void:
	box = size_
	gap = gap_
	named = with_names
	can_sell = selling
	custom_minimum_size = Vector2(Run.MAX_CHARMS * (box.x + gap) - gap, box.y)
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	refresh()


func _x(i: int) -> float:
	return i * (box.x + gap)


func refresh() -> void:
	if _held >= 0:
		_stale = true      # don't pull a charm out of someone's hand
		return
	_stale = false
	for c in get_children():
		remove_child(c)
		c.queue_free()
	nodes.clear()
	for i in Run.MAX_CHARMS:
		var n: Control
		if i < Run.charms.size():
			var e := Run.charms[i]
			n = Matchbox.new(e.id, box, named)
			n.mouse_default_cursor_shape = CURSOR_POINTING_HAND if can_sell else CURSOR_DRAG
			Ui.tip(n, func(): return [] if _held >= 0 else Ui.charm_tip(e.id, e,
				"Drag to move. Click to sell for $%d." % Run.sell_price(e.id) if can_sell else "Drag to move."))
			n.gui_input.connect(_input_on.bind(i))
			nodes.append([e.id, n])
		else:
			n = TableScreen.EmptySlot.new(box)
		add_child(n)
		n.position = Vector2(_x(i), 0)


func _input_on(ev: InputEvent, i: int) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_held = i
			_slot = -1
			_from = get_local_mouse_position()
		elif ev.button_index == MOUSE_BUTTON_LEFT and _held == i:
			_drop()
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			if _held >= 0:
				_slot = _held if _slot >= 0 else -1      # right-click while dragging puts it back
				_drop(false)
			elif can_sell:
				_ask(i)
	elif ev is InputEventMouseMotion and _held == i:
		var off := get_local_mouse_position() - _from
		if _slot < 0 and off.length() > DRAG_START:
			_slot = i
			Ui.hide_tip()
			Sfx.play("card", -8)
			nodes[i][1].z_index = 20
			nodes[i][1].scale = Vector2.ONE * 1.08
		if _slot >= 0:
			nodes[i][1].position = Vector2(clampf(_x(i) + off.x, -box.x * 0.4, size.x - box.x * 0.6), clampf(off.y, -box.y * 0.2, box.y * 0.2))
			var s := clampi(roundi(nodes[i][1].position.x / (box.x + gap)), 0, nodes.size() - 1)
			if s != _slot:
				_slot = s
				Sfx.play("hover", -8)
				_part()


func _part() -> void:
	## Shuffle the others along to show where it will go.
	for k in nodes.size():
		if k != _held:
			var to := k
			if _held < k and k <= _slot:
				to = k - 1
			elif _slot <= k and k < _held:
				to = k + 1
			create_tween().tween_property(nodes[k][1], "position:x", _x(to), 0.09)


func _drop(click := true) -> void:
	var a := _held
	var b := _slot
	_held = -1
	_slot = -1
	if b < 0:
		if _stale:
			refresh()
		if click and can_sell and a < Run.charms.size():
			_ask(a)
	elif a != b and a < Run.charms.size() and b < Run.charms.size():
		Sfx.play("card", -4)
		Run.move_charm(a, b)
		refresh()
	else:
		refresh()


func _ask(i: int) -> void:
	Ui.hide_tip()
	host.add_child(SellMenu.new(i, nodes[i][1]))


class SellMenu extends Control:
	## Small slip under the charm. Anything but the Sell button closes it.
	var entry: Dictionary
	var at: Control

	func _init(i: int, node: Control) -> void:
		entry = Run.charms[i]
		at = node

	func _ready() -> void:
		Ui.full(self)
		mouse_filter = MOUSE_FILTER_STOP
		var d: Dictionary = Data.CHARMS[entry.id]
		var p := PanelContainer.new()
		p.name = "Slip"
		p.add_theme_stylebox_override("panel", Ui.box(Data.CARD, Data.INK, 5, 18))
		var v := Ui.vbox(8)
		v.add_child(Ui.poster(d.name, 36, Data.charm_color(entry.id)))
		v.add_child(Ui.wrap(Ui.charm_tip(entry.id, entry)[1], 23, 330))
		var r := Ui.hbox(10)
		r.add_child(Ui.button("Keep", _close, 30))
		r.add_child(Ui.button("Sell for $%d" % Run.sell_price(entry.id), _sell, 30, true))
		v.add_child(r)
		p.add_child(v)
		add_child(p)
		p.reset_size()
		var o := at.get_global_rect()
		p.position = Vector2(clampf(o.get_center().x - global_position.x - p.size.x / 2, 8, 1912 - p.size.x), o.end.y - global_position.y + 12)

	func _sell() -> void:
		var i := -1
		for k in Run.charms.size():
			if is_same(Run.charms[k], entry):
				i = k
		_close()
		if i >= 0:
			Sfx.play("coin", -3)
			Run.sell_charm(i)

	func _close() -> void:
		queue_free()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			accept_event()
			_close()

	func _input(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close()
