class_name NightScreen
extends Control
## What you remember of the night you died, and the ways you've left.

const PAGE := 10

var main: Node
var page := 0
var list: VBoxContainer
var turn: Button


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	Sfx.tune(Story.phrases())
	Ui.sheet(self)
	var h := Ui.script("The night you died", 100)
	add_child(h)
	h.position = Vector2(60, 6)
	var n := Ui.poster("%d of %d remembered" % [Story.remembered(), Story.NIGHT.size()], 44, Data.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(n)
	n.position = Vector2(760, 70)
	n.size = Vector2(400, 0)
	Ui.block(self, Rect2(60, 142, 1100, 7), Data.INK)
	list = Ui.vbox(9)
	add_child(list)
	list.position = Vector2(60, 164)
	turn = Ui.button("", func():
		page = 1 - page
		Sfx.play("card", -4)
		_fill(), 44)
	add_child(turn)
	turn.position = Vector2(860, 1002)
	_fill()
	var e := Ui.poster("Ways out: %d of %d" % [Save.s.endings.size(), Story.ENDINGS.size()], 44, Data.INK)
	add_child(e)
	e.position = Vector2(1230, 70)
	Ui.block(self, Rect2(1230, 142, 630, 7), Data.INK)
	var k := 0
	for id: String in Story.ENDINGS:
		var p := Vector2(1230 + (k % 3) * 216, 172 + (k / 3) * 392)
		var got: bool = id in Save.s.endings
		Ui.block(self, Rect2(p, Vector2(198, 306)), Data.INK if got else Data.DIM)
		if got:
			var im := Ui.image("res://assets/endings/%s.png" % id, Vector2(188, 296))
			im.stretch_mode = TextureRect.STRETCH_SCALE
			add_child(im)
			im.position = p + Vector2(5, 5)
		var c := Ui.wrap(Story.ENDINGS[id].name if got else "Remember the whole night" if id == "you" else "Win with %s" % (Data.CUES[id].name if id in Save.s.unlocked else "a cue you haven't found"), 24, 198, Data.INK if got else Data.DIM, true)
		c.add_theme_constant_override("line_separation", -4)
		add_child(c)
		c.position = p + Vector2(0, 312)
		k += 1
	var b := Ui.button("Back", main.title, 44)
	add_child(b)
	b.position = Vector2(60, 1002)
	var foot := "Everyone you play was there. They'll tell you what they saw."
	if Story.whole_night():
		foot = "Somebody is waiting for you, past Old Scratch."
	var f := Ui.label(foot, 28, Data.INK, "barlow700")
	add_child(f)
	f.position = Vector2(230, 1016)


func _fill() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var mem := Story.memories()
	for i in range(page * PAGE, mini(mem.size(), (page + 1) * PAGE)):
		var r := Ui.hbox(16)
		r.custom_minimum_size = Vector2(1100, 74)
		var num := Ui.poster(str(i + 1), 44, Data.RED if mem[i] else Data.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		num.custom_minimum_size.x = 44
		num.size_flags_vertical = SIZE_SHRINK_BEGIN
		r.add_child(num)
		if mem[i]:
			var t := Ui.wrap(mem[i], 29, 1036)
			t.add_theme_constant_override("line_separation", -3)
			r.add_child(t)
		else:
			r.add_child(Blot.new(i))
		list.add_child(r)
	turn.text = "LATER THAT NIGHT" if page == 0 else "EARLIER"


func _exit_tree() -> void:
	Sfx.hush()


class Blot extends Control:
	## A line you can't make out yet.
	var k: int
	func _init(i: int) -> void:
		k = i
		custom_minimum_size = Vector2(1036, 56)
	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 77 + k
		var x := 0.0
		var end := r.randf_range(560, 980)
		while x < end:
			var w := r.randf_range(36, 130)
			draw_rect(Rect2(x, 12 + r.randf_range(-2, 2), w, 26), Data.DIM)
			x += w + 11
