class_name EndScreen
extends Control

var main: Node
var won: bool


func _init(m: Node, w: bool) -> void:
	main = m
	won = w


func _ready() -> void:
	Ui.full(self)
	Ui.sheet(self)
	Ui.block(self, Rect2(40, 44, 690, 1036), Data.GREEN if won else Data.INK)
	Ui.block(self, Rect2(54, 58, 662, 1022), Data.PAPER)
	var f := Ui.figure("barkeep" if won else "scratch", 990)
	add_child(f)
	f.position = Vector2(88, 90)
	Sfx.play("win" if won else "lose")
	var v := Ui.vbox(12)
	add_child(v)
	v.position = Vector2(790, 20)
	v.add_child(Ui.script("Soul recovered" if won else "He keeps it", 150, Data.GREEN if won else Data.RED))
	v.add_child(Ui.wrap("The barkeep slides your soul across the counter in a paper bag. It's lighter than you remember. \"Door's that way,\" he says. \"You'll be back. You all play one more.\"" if won
		else "Old Scratch chalks his cue and doesn't look up. \"Same time tomorrow?\" There's no tomorrow here. There's always another rack.", 34, 1070))
	v.add_child(Ui.rule(7))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", -4)
	v.add_child(g)
	var st := Run.stats
	for r: Array in [["Circle reached", "%d, %s" % [mini(9, Run.floor_i + 1), Data.CIRCLES[mini(8, Run.floor_i)]]], ["Balls potted", st.pots], ["Shots taken", st.shots],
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
	if won and Save.s.stake > 0:
		v.add_child(Ui.label("Higher stakes are open: up to %d." % Save.s.stake, 30, Data.INK, "barlow700"))
	var b := Ui.hbox(18)
	b.add_child(Ui.button("Another rack", main.choose_cue, 54, true))
	b.add_child(Ui.button("Title", main.title, 54))
	add_child(b)
	b.position = Vector2(790, 974)
