class_name EndScreen
extends Control

var main: Node
var won: bool


func _init(m: Node, w: bool) -> void:
	main = m
	won = w


func _ready() -> void:
	Ui.full(self)
	add_child(Ui.backdrop(Color("c98a2a") if won else Color("8a1408"), 0.84))
	var h := Ui.hbox(50, BoxContainer.ALIGNMENT_CENTER)
	add_child(Ui.center(h))
	h.add_child(Ui.image("res://assets/portraits/%s.png" % ("barkeep" if won else "scratch"), 620))
	var v := Ui.vbox(18, BoxContainer.ALIGNMENT_CENTER)
	h.add_child(v)
	Sfx.play("win" if won else "lose")
	v.add_child(Ui.label("Soul recovered" if won else "He keeps it", 76, Data.BRASS if won else Data.RED, "limelight"))
	v.add_child(Ui.wrap("The barkeep slides your soul across the counter in a paper bag. It's lighter than you remember. \"Door's that way,\" he says. \"You'll be back. You all play one more.\"" if won
		else "Old Scratch chalks his cue and doesn't look up. \"Same time tomorrow?\" There's no tomorrow here. There's always another rack.", 28, 760))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	v.add_child(g)
	var st := Run.stats
	for r: Array in [["Circle reached", "%d, %s" % [mini(9, Run.floor_i + 1), Data.CIRCLES[mini(8, Run.floor_i)]]], ["Balls potted", st.pots], ["Shots taken", st.shots],
			["Best shot", TableScreen._n(st.best_shot)], ["Scratches", st.scratches], ["Spent at the bar", "$%d" % st.spent]]:
		g.add_child(Ui.label(r[0], 26, Data.DIM))
		g.add_child(Ui.label(str(r[1]), 28, Data.CREAM, "barlow700"))
	var ch := Ui.hbox(8)
	for e in Run.charms:
		var t := Ui.image("res://assets/icons/charm_%s.png" % e.id, 84)
		t.mouse_filter = MOUSE_FILTER_STOP
		Ui.tip(t, func(): return Ui.charm_tip(e.id, e))
		ch.add_child(t)
	v.add_child(ch)
	for u in Run.new_unlocks:
		var l := Ui.label("New cue unlocked: %s" % Data.CUES[u].name, 32, Data.TEAL, "barlow700")
		v.add_child(l)
		Ui.pop(l, 0.9)
		get_tree().create_timer(0.9).timeout.connect(Sfx.play.bind("unlock"))
	if won and Save.s.stake > 0:
		v.add_child(Ui.label("Higher stakes are open: up to %d." % Save.s.stake, 26, Data.TEAL))
	var b := Ui.hbox(16)
	b.add_child(Ui.button("Another rack", main.choose_cue, 32))
	b.add_child(Ui.button("Title", main.title, 32))
	v.add_child(b)
