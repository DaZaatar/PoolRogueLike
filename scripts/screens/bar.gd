class_name BarScreen
extends Control
## The shop.

var main: Node
var shelf: Control
var stock := []      # {type, id, price, sold}
var rerolls := 0
var soul_sold := false
var reroll_btn: Button
var soul_btn: Button
var quip: RichTextLabel


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	Ui.sheet(self)
	var keep := Ui.figure("barkeep", 720)
	add_child(keep)
	keep.position = Vector2(14, 366)
	add_child(RunBar.new(main))
	var h := Ui.script("The Bar", 130)
	add_child(h)
	h.position = Vector2(40, 84)
	var bub := PanelContainer.new()
	bub.add_theme_stylebox_override("panel", Ui.box(Data.CARD, Data.INK, 5, 16))
	quip = Ui.wrap(Story.bar_line(), 28, 370)
	quip.visible_ratio = 0
	create_tween().tween_property(quip, "visible_ratio", 1.0, 1.2).set_delay(0.5)
	bub.add_child(quip)
	add_child(bub)
	bub.position = Vector2(34, 252)
	shelf = Control.new()
	shelf.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shelf)
	shelf.position = Vector2(492, 116)
	reroll_btn = Ui.button("", _reroll, 40)
	soul_btn = Ui.button("", _soul, 40)
	var foot := Ui.hbox(16)
	add_child(foot)
	foot.position = Vector2(492, 994)
	foot.size = Vector2(1388, 66)
	foot.add_child(reroll_btn)
	foot.add_child(soul_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(sp)
	foot.add_child(Ui.button("Go deeper", main.doors, 48, true))
	_stock()
	_show(true)
	Run.changed.connect(_refresh)


func _stock() -> void:
	stock = []
	var ex := []
	for i in 3:
		var id := Run.roll_charm(0, ex)
		ex.append(id)
		stock.append({"type": "charm", "id": id, "price": Data.CHARM_PRICE[Data.CHARMS[id].r], "sold": false})
	ex = []
	for i in 2:
		var id := Run.roll_kind(ex)
		ex.append(id)
		stock.append({"type": "ball", "id": id, "price": Data.KINDS[id].price, "sold": false})
	ex = []
	for i in 2:
		var id := Run.roll_hex(ex)
		ex.append(id)
		stock.append({"type": "hex", "id": id, "price": Data.HEXES[id].price, "sold": false})


func _show(animate := false) -> void:
	for c in shelf.get_children():
		c.queue_free()
	for i in stock.size():
		var s: Dictionary = stock[i]
		var card: Card
		var up: bool = s.type == "charm"
		var opt := {"w": 450.0 if up else 334.0, "h": 420.0, "block": 158.0, "ts": 48 if up else 42, "ds": 27 if up else 24, "fs": 50, "foot": "$%d" % Run.price(s.price)}
		if up:
			var d: Dictionary = Data.CHARMS[s.id]
			card = Card.make(Ui.icon(d.icon, 126, Data.PAPER), d.name, d.desc, Data.charm_color(s.id), _buy.bind(i), opt)
		elif s.type == "ball":
			var d: Dictionary = Data.KINDS[s.id]
			card = Card.make(Ui.ball(3, s.id, 130), d.name + " ball", d.desc, Data.GREEN, _buy.bind(i), opt)
		else:
			var d: Dictionary = Data.HEXES[s.id]
			opt.tag = "Hex: one use"
			card = Card.make(Ui.icon(d.icon, 98, Data.PAPER), d.name, d.desc, Data.INK, _buy.bind(i), opt)
		shelf.add_child(card)
		card.position = Vector2(i * 469, 0) if up else Vector2((i - 3) * 351.3, 436)
		s.card = card
		if animate:
			Ui.pop(card, 0.05 + i * 0.04)
	_refresh()


func _refresh() -> void:
	for s in stock:
		var c: Card = s.card
		if s.sold:
			c.modulate = Color(1, 1, 1, 0.0)
			c.disabled = true
		else:
			var p := Run.price(s.price)
			c.price_label.text = "$%d" % p
			c.price_label.add_theme_color_override("font_color", Data.INK if Run.can_pay(p) else Data.RED)
	reroll_btn.text = "NEW STOCK  $%d" % (Run.price(2) + rerolls)
	reroll_btn.disabled = not Run.can_pay(Run.price(2) + rerolls)
	soul_btn.text = "BUY BACK A SOUL  $%d" % Run.price(12) if not soul_sold else "ONE SOUL PER VISIT"
	soul_btn.disabled = soul_sold or not Run.can_pay(Run.price(12)) or Run.souls >= Run.MAX_SOULS


func _reroll() -> void:
	if Run.pay(Run.price(2) + rerolls):
		rerolls += 1
		Sfx.play("card")
		_stock()
		_show(true)


func _soul() -> void:
	if Run.pay(Run.price(12)):
		soul_sold = true
		Run.gain_soul()
		Sfx.play("unlock")


func _buy(i: int) -> void:
	var s: Dictionary = stock[i]
	if s.sold:
		return
	var p := Run.price(s.price)
	if not Run.can_pay(p):
		Toast.show_on(self, "You're short by $%d." % (p - Run.cash - Run.TAB * Run.count("tab")))
		return
	match s.type:
		"charm":
			if not Run.can_add_charm():
				Toast.show_on(self, "Your pockets are full. Click a charm above to sell it.")
				return
			s.sold = true
			Run.pay(p)
			Run.add_charm(s.id)
			Sfx.play("buy")
		"hex":
			if Run.hexes.size() >= Run.MAX_HEXES:
				Toast.show_on(self, "You can only carry %d hexes." % Run.MAX_HEXES)
				return
			s.sold = true
			Run.pay(p)
			Run.add_hex(s.id)
			Sfx.play("buy")
		"ball":
			main.pick_ball("Which ball becomes %s?" % Data.KINDS[s.id].name, s.id, func(k: int):
				s.sold = true
				Run.rack[k].kind = s.id
				Run.pay(p)
				Sfx.play("buy"))
