class_name EndScreen
extends Control

var main: Node
var won: bool
var by := ""
var way := ""        # which ending


func _init(m: Node, w: bool, killer := "") -> void:
	main = m
	by = killer
	won = w
	way = "you" if killer == "you" else Run.cue


func _ready() -> void:
	Ui.full(self)
	if not won:
		Sfx.play("lose", 0, 1.0, true)
	if won:
		_story()
	else:
		_tally()


## How you got out, which depends on the cue you brought.
func _story() -> void:
	Ui.sheet(self)
	var d: Dictionary = Story.ENDINGS[way]
	_print()
	var t := Ui.script(d.name, 128, Data.GREEN)
	add_child(t)
	while Ui.font("yellowtail").get_string_size(d.name, 0, -1, t.get_theme_font_size("font_size")).x > 1060:
		t.add_theme_font_size_override("font_size", t.get_theme_font_size("font_size") - 4)
	t.position = Vector2(790, 40)
	Ui.block(self, Rect2(790, 214, 1070, 7), Data.INK)
	var v := Ui.vbox(26)
	add_child(v)
	v.position = Vector2(790, 250)
	for k in d.text.size():
		var p := Ui.wrap(d.text[k], 40, 1070)
		v.add_child(p)
		p.modulate.a = 0
		create_tween().tween_property(p, "modulate:a", 1.0, 0.5).set_delay(0.5 + k * 1.6)
	var n := Ui.poster("Way out %d of %d" % [Save.s.endings.size(), Story.ENDINGS.size()], 40, Data.DIM)
	add_child(n)
	n.position = Vector2(1240, 988)
	var b := Ui.button("The tally", func():
		for c in get_children():
			remove_child(c)
			c.queue_free()
		_tally(), 54, true)
	add_child(b)
	b.position = Vector2(790, 974)


func _print() -> void:
	Ui.block(self, Rect2(40, 34, 674, 1012), Data.INK)
	var im := Ui.image("res://assets/endings/%s.png" % way, Vector2(658, 996))
	im.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(im)
	im.position = Vector2(48, 42)


func _tally() -> void:
	Ui.sheet(self)
	if won:
		_print()
	else:
		_frame()
	var v := Ui.vbox(12)
	add_child(v)
	v.position = Vector2(790, 20)
	v.add_child(Ui.script("Soul recovered" if won else "He keeps it", 150, Data.GREEN if won else Data.RED))
	v.add_child(Ui.wrap("One soul, paid in full." if won else (Story.BOSS[by].death if by else Story.DEATH), 34, 1070))
	v.add_child(Ui.rule(7))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", -4)
	v.add_child(g)
	var st := Run.stats
	for r: Array in [["Circle reached", "%d, %s" % ([9, Data.CIRCLES[8]] if won else [Run.floor_i + 1, Run.circle_name()])], ["Balls potted", st.pots], ["Shots taken", st.shots],
			["Best shot", TableScreen._n(st.best_shot)], ["Scratches", st.scratches], ["Spent at the bar", "$%d" % st.spent]]:
		var k := Ui.poster(r[0], 44)
		k.custom_minimum_size.x = 640
		g.add_child(k)
		var x := Ui.poster(str(r[1]), 44, Data.RED, HORIZONTAL_ALIGNMENT_RIGHT)
		x.custom_minimum_size.x = 430
		g.add_child(x)
	v.add_child(Ui.rule(7))
	if not Run.charms.is_empty():
		var ch := Ui.hbox(10)
		for e in Run.charms:
			var t := Matchbox.new(e.id, Vector2(96, 150))
			Ui.tip(t, func(): return Ui.charm_tip(e.id, e))
			ch.add_child(t)
		v.add_child(ch)
	for u in Run.new_unlocks:
		var l := Ui.poster("New cue unlocked: %s" % Data.CUES[u].name, 48, Data.GREEN)
		v.add_child(l)
		Ui.pop(l, 0.9)
		get_tree().create_timer(0.9).timeout.connect(Sfx.play.bind("unlock"))
	if Run.endless:
		v.add_child(Ui.label("Endless. Your deepest is circle %d." % Save.s.best_endless, 30, Data.GREEN, "barlow700"))
	if won and Save.s.stake > 0:
		v.add_child(Ui.label("Higher stakes are open: up to %d." % Save.s.stake, 30, Data.INK, "barlow700"))
	var b := Ui.hbox(18)
	b.add_child(Ui.button("Another rack", main.choose_cue, 54, true))
	b.add_child(Ui.button("Title", main.title, 54))
	add_child(b)
	b.position = Vector2(790, 974)


func _frame() -> void:
	Ui.block(self, Rect2(40, 44, 690, 1036), Data.INK)
	Ui.block(self, Rect2(54, 58, 662, 1022), Data.PAPER)
	var f := Ui.figure(Data.BOSSES[by].portrait if by else "scratch", 990)
	add_child(f)
	f.position = Vector2(88, 90)
