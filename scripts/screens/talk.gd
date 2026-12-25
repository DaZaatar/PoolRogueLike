class_name TalkScreen
extends Control
## A conversation: one figure, a few lines, sometimes a question.

var main: Node
var who: String
var lines: Array
var ask: Dictionary
var gives := ""
var done: Callable
var done_text := ""
var other := []       # a second way to leave: [label, callable]
var note := ""
var i := 0
var fig: TextureRect
var frames := {}
var said: VBoxContainer
var row: HBoxContainer
var cur: RichTextLabel
var shown := 0.0
var typing := false
var _t := 0.0
var _blink := 2.0


func _init(m: Node, id: String, talk: Dictionary, label: String, cb: Callable) -> void:
	main = m
	who = id
	lines = talk.lines
	ask = talk.get("ask", {})
	gives = talk.get("gives", "")
	done_text = label
	done = cb


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	Ui.sheet(self)
	get_child(0).mouse_filter = MOUSE_FILTER_IGNORE     # clicks anywhere move the talk along
	var b: Dictionary = Data.BOSSES[who]
	fig = Ui.figure(b.portrait, 1000)
	add_child(fig)
	fig.position = Vector2(50, 90)
	frames = {"": fig.texture}
	for k in ["blink", "talk"]:
		frames[k] = load("res://assets/figures/%s_%s.png" % [b.portrait, k])
	var nm := Ui.script(b.name, 120)
	add_child(nm)
	nm.position = Vector2(740, 36)
	while Ui.font("yellowtail").get_string_size(b.name, 0, -1, nm.get_theme_font_size("font_size")).x > 1120:
		nm.add_theme_font_size_override("font_size", nm.get_theme_font_size("font_size") - 4)
	Ui.block(self, Rect2(740, 206, 1120, 7), Data.INK)
	said = Ui.vbox(24, BoxContainer.ALIGNMENT_END)
	add_child(said)
	said.position = Vector2(740, 240)
	said.size = Vector2(1120, 600)
	row = Ui.hbox(18)
	add_child(row)
	row.position = Vector2(740, 930)
	_say(lines[0])


func _say(t: String, color := Data.INK) -> void:
	for c in said.get_children():
		c.add_theme_color_override("default_color", Data.DIM)
	while said.get_child_count() > 3:
		var old := said.get_child(0)
		said.remove_child(old)
		old.queue_free()
	cur = Ui.wrap(t, 46, 1120, color)
	cur.visible_characters = 0
	said.add_child(cur)
	shown = 0.0
	typing = true
	_buttons([["Next", advance, true]] + ([["Skip", _skip, false]] if i < lines.size() - 1 else []))


func _buttons(bs: Array) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for b: Array in bs:
		row.add_child(Ui.button(b[0], b[1], 52, b[2]))


func _process(delta: float) -> void:
	_t += delta
	var face := ""
	if typing:
		var before := int(shown / 5.0)
		shown += delta * (150.0 if Save.s.fast else 48.0)
		cur.visible_characters = int(shown)
		if int(shown / 5.0) != before:
			Sfx.play("voice_" + who, -15, Sfx.step(randi_range(-2, 4)), true)
		face = "talk" if fmod(_t, 0.24) < 0.12 else ""
		if shown >= cur.get_total_character_count():
			_finish_line()
	_blink -= delta
	if _blink < 0.13 and face == "":
		face = "blink"
	if _blink < 0.0:
		_blink = randf_range(1.8, 5.0)
	fig.texture = frames[face]


func _exit_tree() -> void:
	Sfx.hush()


func _finish_line() -> void:
	typing = false
	cur.visible_characters = -1
	if i >= lines.size() - 1:
		_end_of_lines()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_poke()


func _unhandled_input(e: InputEvent) -> void:
	if main.busy():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER]:
		_poke()


func _poke() -> void:
	## A click anywhere hurries the line along, but never answers a question or leaves.
	if typing or i < lines.size() - 1:
		advance()


func advance() -> void:
	if typing:
		_finish_line()
	elif i < lines.size() - 1:
		i += 1
		_say(lines[i])


func _skip() -> void:
	i = lines.size() - 1
	_say(lines[i])
	_finish_line()


func _end_of_lines() -> void:
	if not ask.is_empty():
		var d := Ui.poster(ask["do"], 40, Data.GREEN)
		said.add_child(d)
		_buttons([[ask.a, _answer.bind("a"), false], [ask.b, _answer.bind("b"), false]])
		return
	if gives != "":
		_remember()
	_buttons([[done_text, done, true]] + ([[other[0], other[1], false]] if other else []))
	if note != "":
		var n := Ui.label(note, 28, Data.INK, "barlow700")
		add_child(n)
		n.position = Vector2(740, 1034)
		row.position.y = 922


func _answer(which: String) -> void:
	var q := ask
	ask = {}
	lines = [Story.answer(who, q, which)]
	i = 0
	_say(lines[0])


func _remember() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Data.INK, Data.INK, 0, 22))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	var v := Ui.vbox(2)
	v.add_child(Ui.poster("You remember", 36, Data.PAPER))
	v.add_child(Ui.wrap(gives, 38, 1070, Data.PAPER))
	p.add_child(v)
	while said.get_child_count() > 2:
		var old := said.get_child(0)
		said.remove_child(old)
		old.queue_free()
	said.add_child(p)
	Sfx.tune(Story.phrases())     # the more you remember, the more of the tune comes back
	Ui.pop(p)
