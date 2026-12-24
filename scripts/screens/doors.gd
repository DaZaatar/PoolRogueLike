class_name DoorScreen
extends Control
## Choose the next table.

var main: Node
var ds: Array


func _init(m: Node, d: Array) -> void:
	main = m
	ds = d


func _ready() -> void:
	Ui.full(self)
	add_child(Ui.backdrop([Color("7a3a1a"), Color("8a1f38"), Color("a02a08")][Run.act()], 0.82))
	add_child(RunBar.new(main))
	var v := Ui.vbox(22, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(v))
	v.add_child(Ui.label(Data.ACTS[Run.act()].to_upper(), 24, Data.DIM, "barlow700", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(Ui.label("The %s Circle: %s" % [["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth"][Run.floor_i], Data.CIRCLES[Run.floor_i]], 60, Data.CREAM, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_track())
	var row := Ui.hbox(28, BoxContainer.ALIGNMENT_CENTER)
	v.add_child(row)
	if ds[0].boss != "":
		var b: Dictionary = Data.BOSSES[ds[0].boss]
		var h := Ui.hbox(40, BoxContainer.ALIGNMENT_CENTER)
		row.add_child(h)
		h.add_child(Ui.image("res://assets/portraits/%s.png" % b.portrait, 480))
		var w := Ui.vbox(14, BoxContainer.ALIGNMENT_CENTER)
		w.add_child(Ui.label(b.title.to_upper(), 24, Data.RED, "barlow700"))
		w.add_child(Ui.label(b.name, 58, Data.CREAM, "limelight"))
		w.add_child(Ui.wrap(b.rule, 30, 560, Color("f0a090")))
		w.add_child(Ui.label("Debt  %s" % TableScreen._n(Run.door_debt(ds[0])), 54, Data.RED, "bebas"))
		w.add_child(Ui.wrap("Pays [b]$%d[/b] and a choice of better charms." % Run.door_cash(ds[0]), 26, 560))
		var go := Ui.button("Sit down", main.play_table.bind(ds[0]), 34)
		go.size_flags_horizontal = SIZE_SHRINK_BEGIN
		w.add_child(go)
		h.add_child(w)
		Ui.pop(h, 0.15)
		return
	var i := 0
	for d: Dictionary in ds:
		var l: Dictionary = Data.LAYOUTS[d.layout]
		var desc: String = l.desc
		if d.mod != "none":
			desc += "\n\n[b]%s[/b]\n%s" % [Data.DOOR_MODS[d.mod].name, Data.DOOR_MODS[d.mod].desc]
		var pic := Ui.vbox(2)
		pic.add_child(Ui.icon(l.icon, 140, Data.CREAM))
		var c := Card.make(pic, l.name, desc, Data.BRASS if d.mod == "none" else Data.RED, main.play_table.bind(d),
			{"w": 340, "h": 460, "ts": 34, "ds": 23, "foot": "Pays $%d + %s" % [Run.door_cash(d), {"charm": "a charm", "ball": "a ball finish", "hex": "a hex"}[d.reward]], "tag": "DEBT  %s" % TableScreen._n(Run.door_debt(d))})
		row.add_child(c)
		Ui.pop(c, 0.1 + i * 0.08)
		i += 1


func _track() -> Control:
	var h := Ui.hbox(10, BoxContainer.ALIGNMENT_CENTER)
	for i in 9:
		var p := PanelContainer.new()
		var boss := i % 3 == 2
		var col := Data.BRASS if i == Run.floor_i else (Color("6a4a30") if i < Run.floor_i else Color("33222a"))
		p.add_theme_stylebox_override("panel", Ui.box(col, Data.RED if boss else Color.TRANSPARENT, 3 if boss else 0, 30, 0))
		p.custom_minimum_size = Vector2(38, 38) if boss else Vector2(26, 26)
		p.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(p)
	return h
