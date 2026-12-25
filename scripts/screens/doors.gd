class_name DoorScreen
extends Control
## Choose the next table.

const NTH := ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth"]

var main: Node
var ds: Array


func _init(m: Node, d: Array) -> void:
	main = m
	ds = d


func _ready() -> void:
	Ui.full(self)
	Ui.sheet(self)
	add_child(RunBar.new(main))
	if ds[0].boss != "":
		_boss()
		return
	var h := Ui.script(("The %s Circle" % NTH[Run.floor_i]) if Run.floor_i < 9 else "Circle %d" % (Run.floor_i + 1), 92)
	add_child(h)
	h.position = Vector2(60, 104)
	var n := Ui.poster(Run.circle_name(), 92, Data.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(n)
	n.position = Vector2(1060, 118)
	n.size = Vector2(800, 0)
	_track(Vector2(60, 246))
	var i := 0
	for d: Dictionary in ds:
		var l: Dictionary = Data.LAYOUTS[d.layout]
		var desc: String = l.desc
		if d.mod != "none":
			desc += "\n\n[b]%s.[/b] %s" % [Data.DOOR_MODS[d.mod].name, Data.DOOR_MODS[d.mod].desc]
		var c := Card.make(Ui.icon(l.icon, 170, Data.PAPER), l.name, desc, [Data.INK, Data.RED, Data.GREEN][i], main.play_table.bind(d),
			{"w": 580, "h": 726, "block": 220, "ts": 74, "ds": 31, "fs": 42,
			"foot": "Pays $%d + %s" % [Run.door_cash(d), {"charm": "a charm", "ball": "a ball finish", "hex": "a hex"}[d.reward]]})
		var debt := Ui.poster("Debt %s" % TableScreen._n(Run.door_debt(d)), 88, Data.INK, HORIZONTAL_ALIGNMENT_CENTER)
		c.price_label.get_parent().add_child(debt)
		c.price_label.get_parent().move_child(debt, c.price_label.get_index())
		add_child(c)
		c.position = Vector2(60 + i * 610, 312)
		Ui.pop(c, 0.1 + i * 0.07)
		i += 1


func _track(p: Vector2) -> void:
	## Nine circles in a row: struck through behind you, bosses horned.
	var t := Track.new()
	t.position = p
	add_child(t)


class Track extends Control:
	func _init() -> void:
		size = Vector2(1800, 50)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_line(Vector2(0, 25), Vector2(1800, 25), Data.INK, 6)
		for i in 9:
			var c := Vector2(24 + i * 219, 25)
			var boss := i % 3 == 2
			var r := 23.0 if boss else 17.0
			if boss:
				for s: float in [-1.0, 1.0]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(s * 6, -18), c + Vector2(s * 22, -10), c + Vector2(s * 25, -36)]), Data.INK)
			draw_circle(c, r + 5, Data.INK, true, -1, true)
			draw_circle(c, r, Data.RED if i == Run.floor_i % 9 else (Data.INK if i < Run.floor_i % 9 else Data.CARD), true, -1, true)


func _boss() -> void:
	var b: Dictionary = Data.BOSSES[ds[0].boss]
	var f := Ui.figure(b.portrait, 960)
	add_child(f)
	f.position = Vector2(80, 120)
	Ui.block(self, Rect2(700, 260, 1160, 7), Data.INK)
	var top := Ui.poster(Run.circle_title() if ds[0].boss != "you" else "At the foot of the stairs", 74)
	add_child(top)
	top.position = Vector2(700, 150)
	var v := Ui.vbox(10)
	add_child(v)
	v.position = Vector2(700, 280)
	var nm := Ui.script(b.name, 160)
	while Ui.font("yellowtail").get_string_size(b.name, 0, -1, nm.get_theme_font_size("font_size")).x > 1120:
		nm.add_theme_font_size_override("font_size", nm.get_theme_font_size("font_size") - 4)
	v.add_child(nm)
	v.add_child(Ui.poster(b.title, 64))
	var tally := Story.score_line(ds[0].boss)
	if tally:
		v.add_child(Ui.label(tally, 34, Data.GREEN, "barlow700"))
	v.add_child(Ui.wrap(b.rule, 42, 1100))
	v.add_child(Ui.poster("Debt %s" % TableScreen._n(Run.door_debt(ds[0])), 170, Data.RED))
	v.add_child(Ui.wrap("Pays [b]$%d[/b] and a choice of better charms." % Run.door_cash(ds[0]) if ds[0].boss != "you" else "Pays nothing. You know what this one is for.", 34, 1100))
	var go := Ui.button("Sit down", main.play_table.bind(ds[0]), 64, true)
	go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	v.add_child(go)
	Ui.pop(f, 0.1)
