class_name PauseOverlay
extends Control
## Menu and settings.

var main: Node


func _init(m: Node) -> void:
	main = m


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	Ui.sheet(self)
	var p := PanelContainer.new()
	add_child(Ui.center(p))
	var v := Ui.vbox(13)
	v.custom_minimum_size.x = 720
	p.add_child(v)
	v.add_child(Ui.script("Settings" if not Run.active else "Paused", 110, Data.RED, HORIZONTAL_ALIGNMENT_CENTER))
	for k: Array in [["Music", "music"], ["Sound", "sfx"]]:
		var h := Ui.hbox(16)
		var l := Ui.poster(k[0], 40)
		l.custom_minimum_size.x = 170
		h.add_child(l)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = Save.s[k[1]]
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.focus_mode = FOCUS_NONE
		s.value_changed.connect(func(x: float):
			Save.s[k[1]] = x
			Sfx.refresh_volume()
			if k[1] == "sfx": Sfx.play("clack")
			Save.write())
		h.add_child(s)
		v.add_child(h)
	for k: Array in [["Fullscreen (F11)", "fullscreen"], ["Screen shake", "shake"], ["Fast animations", "fast"], ["Worn print effect", "press"], ["Clockmaker gives 40 seconds", "slow_clock"]]:
		var h := Ui.hbox(16)
		var l := Ui.poster(k[0], 40)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(l)
		var c := Ui.button("On" if Save.s[k[1]] else "Off", Callable(), 34)
		c.custom_minimum_size.x = 110
		c.pressed.connect(func():
			Save.s[k[1]] = not Save.s[k[1]]
			c.text = "ON" if Save.s[k[1]] else "OFF"
			main.set_press(Save.s.press)
			Save.apply()
			Save.write())
		h.add_child(c)
		v.add_child(h)
	v.add_child(Ui.button("Back" if not Run.active else "Resume", main.close_overlay, 44, true))
	v.add_child(Ui.button("How to play", main.show_help))
	if Run.active:
		v.add_child(Ui.button("Save and leave to title", func():
			main.close_overlay()
			main.title()))
		v.add_child(Ui.label("Saved at the last door you were offered.", 26, Data.DIM, "barlow700", HORIZONTAL_ALIGNMENT_CENTER))
