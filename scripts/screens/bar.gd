class_name BarScreen
extends Control
## The shop.

var main: Node
var rows: VBoxContainer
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
	add_child(Ui.backdrop(Color("7a4a1a"), 0.84))
	var keep := Ui.image("res://assets/portraits/barkeep.png", 620)
	add_child(keep)
	keep.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	keep.offset_left = -20
	keep.offset_right = 560
	keep.offset_top = -590
	keep.offset_bottom = 30
	add_child(RunBar.new(main))
	var v := Ui.vbox(16)
	add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_left = 550
	v.offset_right = -50
	v.offset_top = 122
	v.offset_bottom = -26
	var side := Ui.vbox(10)
	add_child(side)
	side.position = Vector2(50, 130)
	side.add_child(Ui.label("The Bar", 68, Data.BRASS, "limelight"))
	var bub := PanelContainer.new()
	bub.add_theme_stylebox_override("panel", Ui.box(Color("f3e6cb"), Color.TRANSPARENT, 0, 12, 18))
	quip = Ui.wrap(Data.BARKEEP[randi() % Data.BARKEEP.size()], 26, 420, Data.INK)
	quip.visible_ratio = 0
	create_tween().tween_property(quip, "visible_ratio", 1.0, 1.2).set_delay(0.5)
	bub.add_child(quip)
	side.add_child(bub)
	rows = Ui.vbox(16)
	rows.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(rows)
	var foot := Ui.hbox(16)
	v.add_child(foot)
	reroll_btn = Ui.button("", _reroll, 26)
	foot.add_child(reroll_btn)
	soul_btn = Ui.button("", _soul, 26)
	foot.add_child(soul_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(sp)
	foot.add_child(Ui.button("Go deeper", main.doors, 34))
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
	for c in rows.get_children():
		c.queue_free()
	var a := Ui.hbox(18)
	var b := Ui.hbox(18)
	rows.add_child(a)
	rows.add_child(b)
	for i in stock.size():
		var s: Dictionary = stock[i]
		var card: Card
		var opt := {"w": 300, "h": 398, "foot": "$%d" % Run.price(s.price)} if s.type == "charm" else {"w": 300, "h": 372, "foot": "$%d" % Run.price(s.price)}
		if s.type == "charm":
			var d: Dictionary = Data.CHARMS[s.id]
			card = Card.make(Ui.image("res://assets/icons/charm_%s.png" % s.id, 140), d.name, d.desc, Data.charm_color(s.id), _buy.bind(i), opt)
		elif s.type == "ball":
			var d: Dictionary = Data.KINDS[s.id]
			opt.tag = "BALL FINISH"
			card = Card.make(Ui.ball(3, s.id, 108), d.name, d.desc, Data.RARITY[d.rarity].color, _buy.bind(i), opt)
		else:
			var d: Dictionary = Data.HEXES[s.id]
			opt.tag = "HEX"
			card = Card.make(Ui.image("res://assets/icons/hex_%s.png" % s.id, 108), d.name, d.desc, Data.VIOLET, _buy.bind(i), opt)
		(a if s.type == "charm" else b).add_child(card)
		s.card = card
		if animate:
			Ui.pop(card, 0.1 + i * 0.05)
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
			c.price_label.add_theme_color_override("font_color", Data.BRASS if Run.cash >= p else Data.RED)
	reroll_btn.text = "New stock  $%d" % (Run.price(2) + rerolls)
	reroll_btn.disabled = Run.cash < Run.price(2) + rerolls
	soul_btn.text = "Buy back a soul  $%d" % Run.price(12) if not soul_sold else "One soul per visit"
	soul_btn.disabled = soul_sold or Run.cash < Run.price(12) or Run.souls >= Run.MAX_SOULS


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
	if Run.cash < p:
		Toast.show_on(self, "You're short by $%d." % (p - Run.cash))
		return
	match s.type:
		"charm":
			if not Run.can_add_charm():
				Toast.show_on(self, "Your pockets are full. Right-click a charm above to sell it.")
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
