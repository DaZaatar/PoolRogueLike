class_name TitleScreen
extends Control

var main: Node


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	Ui.sheet(self)
	Ui.block(self, Rect2(46, 52, 760, 990), Data.INK)
	Ui.block(self, Rect2(40, 44, 760, 990), Data.GREEN)
	var dev := Ui.figure("scratch", 1010)
	dev.position = Vector2(116, 24)
	add_child(dev)
	Ui.block(self, Rect2(0, 1034, 806, 46), Data.PAPER)
	var tw := create_tween().set_loops()
	tw.tween_interval(2.8)
	tw.tween_property(dev, "position:y", 30.0, 0.0)
	tw.tween_interval(0.16)
	tw.tween_property(dev, "position:y", 24.0, 0.0)

	var t := Ui.script("Old Scratch", 236)
	add_child(t)
	t.position = Vector2(846, -34)
	var y := 258.0
	for line: String in ["Nine circles.", "Fifteen balls.", "One soul."]:
		var l := Ui.poster(line, 138)
		add_child(l)
		l.position = Vector2(866, y)
		y += 122
	Ui.block(self, Rect2(866, 652, 1010, 8), Data.INK)
	var sub := Ui.label("You died owing the Devil. He plays pool. So do you." if not Story.whole_night() else "You had it straight in. You'd do it again.", 34, Data.INK, "barlow700")
	add_child(sub)
	sub.position = Vector2(866, 672)
	var items := []
	if Run.has_save():
		items.append(["Continue", main.resume_run])
	items.append(["New run", main.choose_cue])
	if Save.s.bosses.values().any(func(r): return r.met > 0):
		items.append(["That night", main.night])
	items.append_array([["How to play", main.show_help], ["Settings", main.show_pause], ["Quit", func(): get_tree().quit()]])
	var g := GridContainer.new()
	g.columns = 3 if items.size() > 4 else 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	add_child(g)
	g.position = Vector2(866, 746)
	for i in items.size():
		var b := Ui.button(items[i][0], items[i][1], 56, i == 0)
		b.custom_minimum_size = Vector2(324 if g.columns == 3 else 496, 98)
		g.add_child(b)
	if Save.s.runs > 0:
		var deep: String = "Deepest circle %d" % mini(9, Save.s.best_floor + 1) if Save.s.best_endless < 10 else "Endless best: circle %d" % Save.s.best_endless
		var st := Ui.label("Runs %d     Wins %d     %s     Best shot %s" % [Save.s.runs, Save.s.wins, deep, TableScreen._n(Save.s.best_shot)], 26, Data.DIM, "barlow700")
		add_child(st)
		st.position = Vector2(866, 990)
