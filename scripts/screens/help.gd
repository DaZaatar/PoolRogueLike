class_name HelpOverlay
extends Control

var main: Node


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(Ui.backdrop(Color("2a5a48"), 0.92))
	var p := PanelContainer.new()
	add_child(Ui.center(p))
	var v := Ui.vbox(16)
	p.add_child(v)
	v.add_child(Ui.label("House rules", 54, Data.BRASS, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
	var cols := Ui.hbox(44)
	v.add_child(cols)
	for t: String in [
		"[b]The point[/b]\nEvery table has a [b]debt[/b]. Pot balls to pay it. Only then does the 8 wake up: [b]sink the 8 to leave[/b].\n\nSink it early and it costs you a soul. Run out of strokes and it costs you a soul. No souls, no you.\n\n[b]Scoring[/b]\nEach shot scores [b]points x mult[/b]. A ball is worth 10 plus its number.\n\n[b]Strokes[/b]\nThe break is free. Every shot after costs one stroke. Pot [b]two or more[/b] in one shot and you get it back. A scratch costs an extra stroke and the shot's score.",
		"[b]Show off[/b]\nBank off a cushion: [b]+2 mult[/b]\nCombo, ball into ball: [b]+2 mult[/b]\nKick, cushion before contact: [b]+3 mult[/b]\nLong shot: [b]+1 mult[/b]\nDouble, triple...: [b]+2, +4...[/b]\nHeat: [b]+1 mult[/b] per scoring shot in a row\n\n[b]Controls[/b]\nMouse: aim\nHold left button, pull back, release: shoot\nRight button: cancel, or re-place the cue ball\nWheel: fine aim\nWASD or the ball at bottom right: spin\nSpace: fast-forward     Esc: menu"]:
		cols.add_child(Ui.wrap(t, 25, 560))
	var b := Ui.button("Rack 'em", main.close_overlay, 32)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
