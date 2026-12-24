extends Node
## Owns the 3D view and swaps screens over it. The run's flow lives here.

var view: TableView
var ui: Control
var current: Control
var overlay: Control
var iris: ColorRect
var _busy := false
var door := {}


func _ready() -> void:
	randomize()
	view = TableView.new()
	add_child(view)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	Ui.full(ui)
	ui.theme = Ui.theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	var tips := Control.new()
	Ui.full(tips)
	tips.theme = Ui.theme()
	tips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(tips)
	Ui.tip_layer = tips
	iris = ColorRect.new()
	Ui.full(iris)
	iris.material = ShaderMaterial.new()
	iris.material.shader = load("res://shaders/iris.gdshader")
	iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(iris)
	_iris(0.0)
	title()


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
	go(func():
		_showcase()
		Sfx.music("bar")
		return TitleScreen.new(self))


func _showcase() -> void:
	## A dressed table for the title screen to orbit.
	Run.start_demo()
	var r := TableRules.new()
	r.setup({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"})
	r.shoot(Vector2(1, 0.03), 0.8, Vector2.ZERO)
	for i in 70:
		r.sim.advance(1.0 / 60.0)
	r.sim.events.clear()
	for b in r.sim.balls:
		b.active = true
		b.pos = r.sim.find_free(b.pos, b)
	view.build(r.sim, 0)
	view.set_awake(true)
	view.orbit = true
	Run.active = false


func choose_cue() -> void:
	go(func(): return CueScreen.new(self))


func start_run(cue: String, stake: int) -> void:
	Run.start(cue, stake)
	doors()


func resume_run() -> void:
	var d := Run.load_run()
	if d.is_empty():
		Run.clear_save()
		choose_cue()
	else:
		doors(d)


func doors(saved: Array = []) -> void:
	go(func():
		view.orbit = true
		Sfx.music("bar")
		var ds: Array = saved if not saved.is_empty() else Run.roll_doors()
		Run.save_run(ds)
		return DoorScreen.new(self, ds))


func play_table(d: Dictionary) -> void:
	door = d
	go(func():
		var t := TableScreen.new()
		t.setup(self, d)
		t.finished.connect(_table_done.bind(t))
		return t)


func _table_done(phase: int, t: TableScreen) -> void:
	if phase == TableRules.Phase.LOST:
		if Run.souls <= 0:
			ending(false)
		else:
			go(func(): return NoticeScreen.new(self, "The debt still stands.",
				"He pockets one of your souls and racks them again. You have [b]%d[/b] left." % Run.souls, "Again", play_table.bind(door)))
		return
	if Run.is_boss() and phase == TableRules.Phase.WON:
		Run.check_unlocks("boss")
		if Run.has("vampire"):
			Run.gain_soul()
	var pay := t.rules.payout()
	Run.cash += pay.base + pay.strokes + pay.over
	Run.floor_i += 1
	Save.s.best_floor = maxi(Save.s.best_floor, Run.floor_i)
	Save.write()
	if Run.floor_i >= 9:
		Save.s.wins += 1
		if Run.stake >= Save.s.stake:
			Save.s.stake = mini(5, Run.stake + 1)
		Run.check_unlocks("win")
		Save.write()
		ending(true)
		return
	go(func():
		view.orbit = true
		Sfx.music("bar")
		return RewardScreen.new(self, pay, t.rules, phase == TableRules.Phase.WON, door))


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


func ending(won: bool) -> void:
	Run.clear_save()
	Run.active = false
	Save.write()
	go(func():
		view.orbit = true
		Sfx.music("bar")
		return EndScreen.new(self, won))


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
