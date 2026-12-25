class_name CueScreen
extends Control
## Pick a cue (starting loadout) and a stake.

var main: Node
var stake := 0
var stake_label: Label


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	Ui.sheet(self)
	var h := Ui.script("Choose your cue", 100)
	add_child(h)
	h.position = Vector2(60, 10)
	Ui.block(self, Rect2(60, 146, 1800, 7), Data.INK)
	var i := 0
	for id: String in Data.CUES:
		var d: Dictionary = Data.CUES[id]
		var ok: bool = id in Save.s.unlocked
		var ground: Color = Data.DIM if not ok else (Data.GREEN if d.color != Data.GREEN else Data.RED)
		var c := Card.make(CueArt.new(d if ok else {}), d.name if ok else "Locked", ("%s\n\n[b]%s[/b]" % [d.desc, d.perk] + ("\n\nWay out: %s" % Story.ENDINGS[id].name if id in Save.s.endings else "")) if ok else d.unlock,
			ground, func(): main.start_run(id, stake), {"w": 344, "h": 740, "block": 350, "ts": 48, "ds": 25, "fs": 36,
			"foot": "%d soul%s" % [d.souls, "" if d.souls == 1 else "s"] if ok else ""})
		c.disabled = not ok
		add_child(c)
		c.position = Vector2(60 + i * 364, 184)
		Ui.pop(c, 0.1 + i * 0.05)
		i += 1
	var back := Ui.button("Back", main.title, 40)
	add_child(back)
	back.position = Vector2(60, 966)
	var x := 190
	for o: Array in [["strict", "Strict", "After a scratch, shoot from behind the line. Call the 8's pocket."],
			["endless", "Endless", "The circles go on past nine, until your souls run out."]]:
		var st := Ui.button("", Callable(), 36)
		var say := func(): st.text = "%s: %s" % [o[1].to_upper(), "ON" if Save.s[o[0]] else "OFF"]
		say.call()
		st.custom_minimum_size.x = 220
		st.pressed.connect(func():
			Save.s[o[0]] = not Save.s[o[0]]
			Save.write()
			Sfx.play("card", -4)
			say.call())
		add_child(st)
		st.position = Vector2(x, 966)
		var why := Ui.wrap(o[2], 24, 300)
		why.add_theme_constant_override("line_separation", -4)
		add_child(why)
		why.position = Vector2(x + 234, 958)
		x += 556
	if Save.s.stake > 0:
		stake = Save.s.stake
		var sr := Ui.hbox(18)
		add_child(sr)
		sr.position = Vector2(1312, 966)
		sr.add_child(Ui.button("-", _stake.bind(-1), 40))
		stake_label = Ui.poster("", 40, Data.RED, HORIZONTAL_ALIGNMENT_CENTER)
		stake_label.custom_minimum_size.x = 384
		sr.add_child(stake_label)
		sr.add_child(Ui.button("+", _stake.bind(1), 40))
		_stake(0)


func _stake(d: int) -> void:
	stake = clampi(stake + d, 0, Save.s.stake)
	stake_label.text = ("Stake %d: debts +%d%%" % [stake, stake * 20] if stake else "No stake").to_upper()


class CueArt extends Control:
	var d: Dictionary
	func _init(data: Dictionary) -> void:
		d = data
		custom_minimum_size = Vector2(300, 325)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_set_transform(size / 2, 0.42, Vector2.ONE * 0.82)
		if d.is_empty():
			_part(-200, 400, Data.PAPER, 0)
			return
		_part(-206, 412, Data.INK, 6)
		_part(-200, 14, Data.PAPER, 0)
		_part(-182, 382, d.color, 0)
		_part(-10, 9, d.wrap, 0)
		_part(62, 104, d.wrap, 0)
		for i in 7:
			draw_line(Vector2(-12, 70 + i * 13), Vector2(12, 78 + i * 13), d.color, 3)
	func _part(y: float, l: float, c: Color, grow: float) -> void:
		var w := func(q: float) -> float: return 7.0 + 11.0 * (q + 200.0) / 400.0 + grow
		draw_colored_polygon(PackedVector2Array([Vector2(-w.call(y), y), Vector2(w.call(y), y), Vector2(w.call(y + l), y + l), Vector2(-w.call(y + l), y + l)]), c)
