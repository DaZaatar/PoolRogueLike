extends Node
## Owns the sheet everything is printed on, and swaps screens on it. The run's flow lives here.

var view: TableView
var ui: Control
var current: Control
var overlay: Control
var iris: ColorRect
var tips: Control
var press_pass: ColorRect
var _busy := false
var door := {}


func _ready() -> void:
	randomize()
	var layer := CanvasLayer.new()
	add_child(layer)
	var paper := ColorRect.new()
	paper.color = Data.PAPER
	Ui.full(paper)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(paper)
	# The game is laid out on a fixed sheet, centred in whatever window there is.
	ui = Control.new()
	ui.theme = Ui.theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	view = TableView.new()
	view.visible = false
	ui.add_child(view)
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	tips = Control.new()
	tips.theme = Ui.theme()
	tips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(tips)
	Ui.tip_layer = tips
	get_viewport().size_changed.connect(_lay_sheet)
	_lay_sheet()
	iris = ColorRect.new()
	Ui.full(iris)
	iris.material = ShaderMaterial.new()
	iris.material.shader = load("res://shaders/iris.gdshader")
	iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(iris)
	var last := CanvasLayer.new()
	last.layer = 10
	add_child(last)
	press_pass = ColorRect.new()
	Ui.full(press_pass)
	press_pass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	press_pass.material = ShaderMaterial.new()
	press_pass.material.shader = load("res://shaders/press.gdshader")
	press_pass.material.set_shader_parameter("noise", load("res://assets/print/noise.png"))
	last.add_child(press_pass)
	set_press(Save.s.press)
	_iris(0.0)
	title()


func set_press(on: bool) -> void:
	press_pass.visible = on


func _lay_sheet() -> void:
	var vs := get_viewport().get_visible_rect().size
	for c: Control in [ui, tips]:
		c.size = Vector2(1920, 1080)
		c.position = ((vs - c.size) / 2).round()


func busy() -> bool:
	return _busy or overlay != null


func _iris(v: float) -> void:
	var s := iris.size
	iris.material.set_shader_parameter("aspect", s.x / maxf(s.y, 1))
	iris.material.set_shader_parameter("open", v)


func go(make: Callable) -> void:
	if _busy:
		return
	_busy = true
	iris.mouse_filter = Control.MOUSE_FILTER_STOP
	if current:
		var tw := create_tween()
		tw.tween_method(_iris, 1.0, 0.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		await tw.finished
		current.queue_free()
		current = null
	Ui.hide_tip()
	var s: Control = make.call()
	current = s
	view.visible = s is TableScreen
	ui.add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_method(_iris, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t2.finished
	iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE and not _busy:
			if overlay:
				close_overlay()
			elif not current is TitleScreen:
				show_pause()
		elif e.keycode == KEY_F11:
			Save.s.fullscreen = not Save.s.fullscreen
			Save.apply()
			Save.write()


# --- Flow -----------------------------------------------------------------------------------

func title() -> void:
	Run.active = false
	go(func():
		Sfx.music("bar")
		return TitleScreen.new(self))


func choose_cue() -> void:
	go(func(): return CueScreen.new(self))


func start_run(cue: String, stake: int) -> void:
	Run.start(cue, stake, 0, Save.s.strict, Save.s.endless)
	doors()


func resume_run() -> void:
	var d := Run.load_run()
	if d.is_empty():
		Run.clear_save()
		choose_cue()
	else:
		doors(d)


func night() -> void:
	go(func(): return NightScreen.new(self))


func doors(saved: Array = []) -> void:
	Run.tries = 0
	go(func():
		Sfx.music("bar")
		var ds: Array = saved if not saved.is_empty() else Run.roll_doors()
		Run.save_run(ds)
		return DoorScreen.new(self, ds))


func play_table(d: Dictionary) -> void:
	door = d
	if d.boss != "" and Run.tries == 0:
		var talk := Story.meeting(d.boss)
		go(func():
			Sfx.music(d.boss)
			return TalkScreen.new(self, d.boss, talk, "Play", _sit_down.bind(d)))
	else:
		_sit_down(d)


func _sit_down(d: Dictionary) -> void:
	go(func():
		var t := TableScreen.new()
		t.setup(self, d)
		t.finished.connect(_table_done.bind(t))
		return t)


func _table_done(phase: int, t: TableScreen) -> void:
	var boss: String = door.boss
	if boss != "" and phase != TableRules.Phase.WON:
		Story.lost_to(boss)
	Run.tries += 1
	if phase == TableRules.Phase.LOST:
		if Run.souls <= 0:
			ending(false, boss)
		else:
			go(func(): return NoticeScreen.new(self, "The debt still stands.",
				(("\"%s\"\n\nYou have [b]%%d[/b] left." % Story.BOSS[boss].beat) if boss != "" else "He pockets one of your souls and racks them again. You have [b]%d[/b] left.") % Run.souls,
				"Again", play_table.bind(door), Data.BOSSES[boss].portrait if boss != "" else "scratch"))
		return
	var after := {}
	if Run.is_boss() and phase == TableRules.Phase.WON:
		after = Story.beat(boss)
		Run.check_unlocks("boss")
		if Run.has("vampire"):
			Run.gain_soul()
	var pay := t.rules.payout()
	Run.cash += pay.base + pay.strokes + pay.over
	Run.floor_i += 1
	Save.s.best_floor = maxi(Save.s.best_floor, Run.floor_i)
	Save.write()
	if boss == "you":
		go(func(): return TalkScreen.new(self, boss, after, "Up the stairs", ending.bind(true, "you")))
		return
	if Run.floor_i == 9:
		Save.s.wins += 1
		if Run.stake >= Save.s.stake:
			Save.s.stake = mini(5, Run.stake + 1)
		Run.check_unlocks("win")
	if Run.endless:
		Save.s.best_endless = maxi(Save.s.best_endless, Run.floor_i + 1)
	Save.write()
	var rules := t.rules
	var reward := func():
		go(func():
			Sfx.music("bar")
			return RewardScreen.new(self, pay, rules, phase == TableRules.Phase.WON, door))
	if after.is_empty():
		reward.call()
	elif Run.floor_i == 9 and not Run.endless:
		go(func():
			var talk := TalkScreen.new(self, boss, after, "Up the stairs", up_the_stairs)
			talk.other = ["Stay and play", stay.bind(reward)]
			talk.note = "Stay, and the circles go on for ever. There's no way out after this one."
			return talk)
	else:
		go(func(): return TalkScreen.new(self, boss, after, "Take what's yours", reward))


func up_the_stairs() -> void:
	if not Story.whole_night():
		ending(true)
		return
	Run.floor_i = 8      # one more table, on the same floor
	doors([{"boss": "you", "layout": "classic", "mod": "none", "reward": "charm"}])


func stay(then: Callable) -> void:
	Run.endless = true
	Save.s.best_endless = maxi(Save.s.best_endless, Run.floor_i + 1)
	Save.write()
	then.call()


func after_reward() -> void:
	var e := ""
	if Run.floor_i % 3 != 0 and Run.rng.randf() < 0.6:
		e = Run.roll_event()
	if e != "":
		go(func(): return EventScreen.new(self, e))
	else:
		bar()


func bar() -> void:
	go(func(): return BarScreen.new(self))


func ending(won: bool, by := "") -> void:
	Story.end_run(won, by)
	Run.clear_save()
	Run.active = false
	Save.write()
	go(func():
		Sfx.music("out" if won else "bar")
		return EndScreen.new(self, won, by))


# --- Overlays -------------------------------------------------------------------------------

func _open(o: Control) -> void:
	close_overlay()
	overlay = o
	ui.add_child(o)
	Ui.hide_tip()


func close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


func show_pause() -> void:
	_open(PauseOverlay.new(self))


func show_help() -> void:
	_open(HelpOverlay.new(self))


func pick_ball(title_text: String, kind: String, cb: Callable) -> void:
	_open(RackOverlay.new(self, title_text, kind, cb))
