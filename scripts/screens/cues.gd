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
	add_child(Ui.backdrop(Color("7a3a1a"), 0.82))
	var v := Ui.vbox(26, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(v))
	v.add_child(Ui.label("Choose your cue", 64, Data.CREAM, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
	var row := Ui.hbox(20, BoxContainer.ALIGNMENT_CENTER)
	v.add_child(row)
	var i := 0
	for id: String in Data.CUES:
		var d: Dictionary = Data.CUES[id]
		var ok: bool = id in Save.s.unlocked
		var pic := CueArt.new(d if ok else {})
		var c := Card.make(pic, d.name if ok else "Locked", ("[i]%s[/i]\n\n[b]%s[/b]" % [d.desc, d.perk]) if ok else d.unlock,
			Color(d.color).lightened(0.45) if ok else Data.DIM, func(): main.start_run(id, stake), {"w": 290, "h": 520, "foot": "%d soul%s" % [d.souls, "" if d.souls == 1 else "s"] if ok else ""})
		c.disabled = not ok
		row.add_child(c)
		Ui.pop(c, 0.1 + i * 0.06)
		i += 1
	if Save.s.stake > 0:
		stake = Save.s.stake
		var sr := Ui.hbox(18, BoxContainer.ALIGNMENT_CENTER)
		sr.add_child(Ui.button("-", _stake.bind(-1)))
		stake_label = Ui.label("", 28, Data.BRASS, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
		stake_label.custom_minimum_size.x = 420
		sr.add_child(stake_label)
		sr.add_child(Ui.button("+", _stake.bind(1)))
		v.add_child(sr)
		_stake(0)
	var back := Ui.button("Back", main.title, 24)
	back.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(back)


func _stake(d: int) -> void:
	stake = clampi(stake + d, 0, Save.s.stake)
	stake_label.text = "Stake %d: debts +%d%%" % [stake, stake * 20] if stake else "No stake"


class CueArt extends Control:
	var d: Dictionary
	func _init(data: Dictionary) -> void:
		d = data
		custom_minimum_size = Vector2(120, 225)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_set_transform(size / 2 + Vector2(0, 4), 0.42, Vector2(0.86, 0.86))
		var c: Color = d.get("color", Color("2a2024"))
		var w: Color = d.get("wrap", Color("1c1418"))
		var y := -130.0
		for s: Array in [[6, 7, 5, Color("3a78b0")], [7, 7.5, 9, Color("f3e6cb")], [7.5, 11, 120, c.lightened(0.3)], [11, 11.5, 5, Data.BRASS], [11.5, 14, 74, w], [14, 14.5, 5, Data.BRASS], [14.5, 16, 40, c]]:
			var p := PackedVector2Array([Vector2(-s[0], y), Vector2(s[0], y), Vector2(s[1], y + s[2]), Vector2(-s[1], y + s[2])])
			if d.is_empty():
				s[3] = Color("33262a")
			draw_polygon(p, PackedColorArray([s[3].darkened(0.35), s[3].lightened(0.2), s[3].lightened(0.2), s[3].darkened(0.35)]))
			y += s[2]
