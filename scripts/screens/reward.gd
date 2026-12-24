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
	Ui.sheet(self)
	add_child(RunBar.new(main))
	var h := Ui.script("Debt paid" if won else "You got away", 150)
	add_child(h)
	h.position = Vector2(60, 110)
	var i := 0
	for it: Array in [["The table", pay.base], ["Strokes left", pay.strokes], ["Overpaid", pay.over]]:
		var b := Ui.vbox(-14)
		b.add_child(Ui.poster("$%d" % it[1], 130, Data.INK if it[1] else Data.DIM, HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(Ui.poster(it[0], 32, Data.DIM, HORIZONTAL_ALIGNMENT_CENTER))
		b.custom_minimum_size.x = 220
		add_child(b)
		b.position = Vector2(1180 + i * 230, 112)
		Ui.pop(b, 0.3 + i * 0.18)
		if it[1]:
			get_tree().create_timer(0.35 + i * 0.18).timeout.connect(Sfx.play.bind("coin", -4, 1.0 + i * 0.1))
		i += 1
	Ui.block(self, Rect2(60, 320, 1800, 7), Data.INK)
	if not won:
		var f := Ui.figure("barkeep", 700)
		add_child(f)
		f.position = Vector2(80, 380)
		var v := Ui.vbox(40)
		add_child(v)
		v.position = Vector2(640, 480)
		v.add_child(Ui.wrap("The 8 got away, so there's nothing on the table for you.", 52, 1100))
		var b := Ui.button("To the bar", main.after_reward, 56, true)
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
		v.add_child(b)
		return
	var tk := Ui.poster("Take one", 60)
	add_child(tk)
	tk.position = Vector2(60, 344)
	var big := {"w": 440, "h": 590, "block": 270, "ts": 56, "ds": 30}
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
				big.tag = Data.RARITY[d.r].name
				c = Card.make(Ui.icon(d.icon, 200, Data.PAPER), d.name, d.desc, Data.charm_color(id), _take_charm.bind(id), big)
			"ball":
				var id := Run.roll_kind(got)
				got.append(id)
				var d: Dictionary = Data.KINDS[id]
				c = Card.make(Ui.ball(Run.rack[Run.rng.randi_range(0, Run.rack.size() - 1)].num, id, 200), d.name, d.desc, Data.GREEN, _take_ball.bind(id), big)
			_:
				var id := Run.roll_hex(got)
				got.append(id)
				var d: Dictionary = Data.HEXES[id]
				big.tag = "Hex: one use"
				c = Card.make(Ui.icon(d.icon, 200, Data.PAPER), d.name, d.desc, Data.INK, _take_hex.bind(id), big)
		add_child(c)
		c.position = Vector2(60 + k * 470, 434)
		Ui.pop(c, 0.7 + k * 0.08)
	var skip := Ui.button("Leave it (+$3)", func():
		Run.cash += 3
		main.after_reward(), 44)
	add_child(skip)
	skip.position = Vector2(1500, 940)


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
