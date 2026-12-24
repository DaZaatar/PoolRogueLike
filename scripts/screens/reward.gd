class_name RewardScreen
extends Control
## Payout, then pick one of three.

var main: Node
var pay: Dictionary
var rules: TableRules
var won: bool
var door: Dictionary


func _init(m: Node, p: Dictionary, r: TableRules, w: bool, d: Dictionary) -> void:
	main = m
	pay = p
	rules = r
	won = w
	door = d


func _ready() -> void:
	Ui.full(self)
	add_child(Ui.backdrop(Color("8a5a1a"), 0.84))
	add_child(RunBar.new(main))
	var v := Ui.vbox(20, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(v))
	v.add_child(Ui.label("Debt paid" if won else "You got away", 64, Data.BRASS if won else Data.RED, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
	var h := Ui.hbox(46, BoxContainer.ALIGNMENT_CENTER)
	v.add_child(h)
	var i := 0
	for it: Array in [["The table", pay.base], ["Strokes left", pay.strokes], ["Overpaid", pay.over]]:
		var b := Ui.vbox(0)
		b.add_child(Ui.label("$%d" % it[1], 62, Data.BRASS if it[1] else Data.DIM, "bebas", HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(Ui.label(it[0], 22, Data.DIM, "barlow500", HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(b)
		Ui.pop(b, 0.3 + i * 0.18)
		if it[1]:
			get_tree().create_timer(0.35 + i * 0.18).timeout.connect(Sfx.play.bind("coin", -4, 1.0 + i * 0.1))
		i += 1
	if not won:
		v.add_child(Ui.wrap("The 8 got away, so there's nothing on the table for you.", 26, 800, Data.CREAM, true))
		var b := Ui.button("To the bar", main.after_reward)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(b)
		return
	v.add_child(Ui.label("Take one", 34, Data.CREAM, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
	var row := Ui.hbox(24, BoxContainer.ALIGNMENT_CENTER)
	v.add_child(row)
	var got := []
	for k in 3:
		var c: Card
		match door.reward:
			"charm":
				var rar := 0
				if door.boss != "":
					rar = 3 if k == 0 or Run.rng.randf() < 0.25 else 2
				var id := Run.roll_charm(rar, got)
				got.append(id)
				var d: Dictionary = Data.CHARMS[id]
				c = Card.make(Ui.image("res://assets/icons/charm_%s.png" % id, 150), d.name, d.desc, Data.charm_color(id), _take_charm.bind(id), {"tag": Data.RARITY[d.r].name.to_upper()})
			"ball":
				var id := Run.roll_kind(got)
				got.append(id)
				var d: Dictionary = Data.KINDS[id]
				c = Card.make(Ui.ball(Run.rack[Run.rng.randi_range(0, Run.rack.size() - 1)].num, id, 140), d.name, d.desc, Data.RARITY[d.rarity].color, _take_ball.bind(id), {"tag": "BALL FINISH"})
			_:
				var id := Run.roll_hex(got)
				got.append(id)
				var d: Dictionary = Data.HEXES[id]
				c = Card.make(Ui.image("res://assets/icons/hex_%s.png" % id, 140), d.name, d.desc, Data.VIOLET, _take_hex.bind(id), {"tag": "HEX"})
		row.add_child(c)
		Ui.pop(c, 0.8 + k * 0.1)
	var skip := Ui.button("Leave it (+$3)", func():
		Run.cash += 3
		main.after_reward(), 24)
	skip.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(skip)


func _take_charm(id: String) -> void:
	if not Run.add_charm(id):
		_full("Your pockets are full. Right-click a charm above to sell it.")
		return
	Sfx.play("buy")
	main.after_reward()


func _take_hex(id: String) -> void:
	if not Run.add_hex(id):
		_full("You can only carry %d hexes." % Run.MAX_HEXES)
		return
	Sfx.play("buy")
	main.after_reward()


func _take_ball(id: String) -> void:
	main.pick_ball("Which ball becomes %s?" % Data.KINDS[id].name, id, func(i: int):
		Run.rack[i].kind = id
		Run.changed.emit()
		Sfx.play("buy")
		main.after_reward())


func _full(t: String) -> void:
	Toast.show_on(self, t)
