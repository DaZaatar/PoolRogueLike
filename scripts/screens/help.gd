class_name HelpOverlay
extends Control

var main: Node


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	Ui.sheet(self)
	var p := PanelContainer.new()
	var sb := Ui.box(Data.CARD, Data.INK, 5, 40)
	sb.content_margin_top = 16
	sb.content_margin_bottom = 26
	p.add_theme_stylebox_override("panel", sb)
	add_child(Ui.center(p))
	var v := Ui.vbox(16)
	p.add_child(v)
	v.add_child(Ui.script("House rules", 100, Data.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var cols := Ui.hbox(44)
	v.add_child(cols)
	for t: String in [
		"[b]The point[/b]\nEvery table has a [b]debt[/b]. Pot balls to pay it. Only then does the 8 wake up: [b]sink the 8 to leave[/b].\n\nSink it early and it costs you a soul. Run out of strokes and it costs you a soul. No souls, no you.\n\n[b]Scoring[/b]\nEach shot scores [b]points x mult[/b]. A ball is worth 10 plus its number.\n\n[b]Strokes[/b]\nThe break is free. Every shot after costs one stroke. Pot [b]two or more[/b] in one shot and you get it back. A scratch costs an extra stroke and the shot's score.",
		"[b]Show off[/b]\nBank off a cushion: [b]+2 mult[/b]\nCombo, ball into ball: [b]+2 mult[/b]\nKick, cushion before contact: [b]+3 mult[/b]\nLong shot: [b]+1 mult[/b]\nDouble, triple...: [b]+2, +4...[/b]\nHeat: [b]+1 mult[/b] per scoring shot in a row\n\n[b]Strict rules[/b]\nTurn them on when you choose a cue. After a scratch, the cue ball goes [b]behind the white line[/b]. Once the 8 wakes, [b]call its pocket[/b] before each shot. The wrong pocket costs you [b]a soul[/b].\n\n[b]Endless[/b]\nTurn it on beside Strict, or stay on after you beat Old Scratch.",
		"[b]Lift the cue[/b]\nRaise it with [b]Q[/b] and [b]E[/b], or drag the cue at bottom right.\n\nHit the left or right side of the ball and it [b]curves[/b]. Bend it round something and pot: [b]+3 mult[/b]\n\nHit the centre and it [b]jumps[/b]. Clear a ball, ice, tar or a web and pot: [b]+4 mult[/b]\n\nA raised cue hits softer and shows you less of the line. Jump off the table and it's a scratch.\n\n[b]Controls[/b]\nMouse: aim\nHold left button, pull back, release: shoot\nRight button: cancel, or re-place the cue ball\nWheel: fine aim\nW A S D, or the ball at bottom right: spin\nQ E, or the cue at bottom right: cue angle\nSpace: fast-forward     Esc: menu"]:
		cols.add_child(Ui.wrap(t, 27, 520))
	var b := Ui.button("Rack 'em", main.close_overlay, 50, true)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
