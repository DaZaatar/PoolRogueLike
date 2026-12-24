class_name TableScreen
extends Control
## The table itself: aiming, shooting, HUD, and acting out the score.

signal finished(phase: int)

enum S { INTRO, PLACE, AIM, CHARGE, ROLL, PLAY }

var main: Node
var view: TableView
var rules: TableRules
var state := S.INTRO
var aim := Vector2.RIGHT
var fine := 0.0
var last_mouse := Vector2.ZERO
var press := Vector2.ZERO
var power := 0.0
var strike_t := -1.0
var slowmo := 0.0
var speedup := false
var fs_sim: PoolSim
var fs_paths := {}
var fs_key := ""
var sway := 0.0
var _acc := 0.0
var _roll_time := 0.0
var _clack_cd := 0.0

# displayed values
var d_score := 0.0
var d_pts := 0.0
var d_mult := 0.0

var l_debt: Label
var l_score: Label
var l_pts: Label
var l_mult: Label
var l_heat: Label
var l_strokes: Label
var l_cash: Label
var l_hint: Label
var l_banner: Label
var l_live: Label
var bar: ProgressBar
var pips: HBoxContainer
var souls: HBoxContainer
var charm_grid: GridContainer
var hex_row: HBoxContainer
var spin_w: SpinWidget
var power_bar: ProgressBar
var portrait: TextureRect
var bubble: PanelContainer
var bubble_text: RichTextLabel
var charm_nodes := []
var heat_icon: TextureRect
var popups: Control
var left_grid: GridContainer


func setup(m: Node, door: Dictionary) -> void:
	main = m
	view = m.view
	rules = TableRules.new()
	rules.setup(door)
	view.orbit = false
	view.build(rules.sim, Run.act())


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	_build_hud()
	_refresh_all()
	Run.changed.connect(_refresh_side)
	if rules.boss == "scratch":
		Sfx.music("scratch")
	elif rules.boss != "":
		Sfx.music("boss")
	else:
		Sfx.music("table")
	_intro()


func _intro() -> void:
	l_hint.text = ""
	await _wait(0.5)
	if rules.boss != "":
		var b: Dictionary = Data.BOSSES[rules.boss]
		_say(b.intro[0])
		_banner(b.name.to_upper(), Data.RED, 1.6)
		await _wait(2.4)
		_say(b.intro[1])
	else:
		_banner(Data.LAYOUTS[rules.door.layout].name.to_upper(), Data.BRASS, 1.0)
		await _wait(0.9)
	if not Save.s.seen_help:
		Save.s.seen_help = true
		Save.write()
		main.show_help()
	_to_aim()


# --- HUD --------------------------------------------------------------------------------

func _panel(left: bool) -> VBoxContainer:
	var p := PanelContainer.new()
	add_child(p)
	p.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE if left else PRESET_RIGHT_WIDE)
	if left:
		p.offset_left = 18
		p.offset_right = 288
	else:
		p.offset_left = -288
		p.offset_right = -18
	p.offset_top = 18
	p.offset_bottom = -18
	p.add_theme_stylebox_override("panel", Ui.box(Color("140a0ee0"), Color("5a3d28"), 2, 10, 18))
	var v := Ui.vbox(10)
	p.add_child(v)
	return v


func _head(t: String) -> Label:
	return Ui.label(t, 18, Data.DIM, "barlow700")


func _build_hud() -> void:
	var L := _panel(true)
	var roman: String = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"][Run.floor_i]
	L.add_child(_head("CIRCLE " + roman))
	var nm := Ui.label(Data.CIRCLES[Run.floor_i], 40, Data.CREAM, "limelight")
	L.add_child(nm)
	L.add_child(HSeparator.new())
	var hb := Ui.hbox(8)
	var dl := _head("DEBT")
	dl.size_flags_horizontal = SIZE_EXPAND_FILL
	hb.add_child(dl)
	l_debt = Ui.label("", 34, Data.RED, "bebas")
	hb.add_child(l_debt)
	L.add_child(hb)
	l_score = Ui.label("0", 78, Data.CREAM, "bebas", HORIZONTAL_ALIGNMENT_CENTER)
	l_score.add_theme_constant_override("line_spacing", -10)
	L.add_child(l_score)
	bar = _bar(Data.RED)
	bar.custom_minimum_size.y = 16
	L.add_child(bar)
	l_live = Ui.label("Pay up, then sink the 8", 20, Data.DIM, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
	L.add_child(l_live)
	# points x mult
	var pm := Ui.hbox(8, BoxContainer.ALIGNMENT_CENTER)
	for i in 2:
		if i == 1:
			pm.add_child(Ui.label("x", 34, Data.CREAM, "barlow700"))
		var b := PanelContainer.new()
		b.add_theme_stylebox_override("panel", Ui.box([Color("1f4a7a"), Color("8a2318")][i], Color(1, 1, 1, 0.15), 2, 6, 4))
		b.custom_minimum_size = Vector2(98, 62)
		var l := Ui.label("0", 44, Color.WHITE, "bebas", HORIZONTAL_ALIGNMENT_CENTER)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		pm.add_child(b)
		if i == 0: l_pts = l
		else: l_mult = l
	L.add_child(pm)
	var cap := Ui.hbox(0)
	for t: String in ["POINTS", "MULT"]:
		var x := Ui.label(t, 16, Data.DIM, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
		x.size_flags_horizontal = SIZE_EXPAND_FILL
		cap.add_child(x)
	L.add_child(cap)
	var hr := Ui.hbox(10)
	heat_icon = Ui.icon("fire", 38, Data.DIM)
	hr.add_child(heat_icon)
	l_heat = Ui.label("", 26, Data.CREAM, "barlow700")
	hr.add_child(l_heat)
	var hw := PanelContainer.new()
	hw.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hw.add_child(hr)
	Ui.tip(hw, func(): return ["Heat", "Every scoring shot in a row adds [b]+1[/b] mult to the next. A miss puts it out.", Color("ff8a3a")])
	L.add_child(hw)
	L.add_child(HSeparator.new())
	var sr := Ui.hbox(8)
	var sl := _head("STROKES")
	sl.size_flags_horizontal = SIZE_EXPAND_FILL
	sr.add_child(sl)
	l_strokes = Ui.label("", 40, Data.CREAM, "bebas")
	sr.add_child(l_strokes)
	L.add_child(sr)
	pips = Ui.hbox(4)
	pips.custom_minimum_size.y = 16
	L.add_child(pips)
	L.add_child(_head("STILL ON THE TABLE"))
	left_grid = GridContainer.new()
	left_grid.columns = 6
	left_grid.add_theme_constant_override("h_separation", 5)
	left_grid.add_theme_constant_override("v_separation", 5)
	L.add_child(left_grid)
	var sp := Control.new()
	sp.size_flags_vertical = SIZE_EXPAND_FILL
	sp.mouse_filter = MOUSE_FILTER_IGNORE
	L.add_child(sp)
	L.add_child(_head("SOULS"))
	souls = Ui.hbox(6)
	souls.custom_minimum_size.y = 44
	L.add_child(souls)
	l_cash = Ui.label("", 44, Data.BRASS, "bebas")
	L.add_child(l_cash)

	var Rr := _panel(false)
	Rr.add_child(_head("CHARMS"))
	charm_grid = GridContainer.new()
	charm_grid.columns = 2
	charm_grid.add_theme_constant_override("h_separation", 14)
	charm_grid.add_theme_constant_override("v_separation", 10)
	charm_grid.custom_minimum_size.y = 344
	Rr.add_child(charm_grid)
	Rr.add_child(_head("HEXES  (click to use)"))
	hex_row = Ui.hbox(6)
	hex_row.custom_minimum_size.y = 74
	Rr.add_child(hex_row)
	var sp2 := Control.new()
	sp2.size_flags_vertical = SIZE_EXPAND_FILL
	sp2.mouse_filter = MOUSE_FILTER_IGNORE
	Rr.add_child(sp2)
	Rr.add_child(_head("SPIN  (drag, or WASD)"))
	spin_w = SpinWidget.new()
	spin_w.size_flags_horizontal = SIZE_SHRINK_CENTER
	Rr.add_child(spin_w)
	Rr.add_child(_head("POWER"))
	power_bar = _bar(Data.BRASS)
	power_bar.custom_minimum_size.y = 22
	power_bar.max_value = 1.0
	power_bar.step = 0.001
	Rr.add_child(power_bar)
	var menu := Ui.button("Menu  (Esc)", func(): main.show_pause(), 20)
	Rr.add_child(menu)

	# top centre
	var top := Ui.hbox(16, BoxContainer.ALIGNMENT_CENTER)
	add_child(top)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_left = 310
	top.offset_right = -310
	top.offset_top = 6
	top.offset_bottom = 166
	if rules.boss != "":
		var b: Dictionary = Data.BOSSES[rules.boss]
		portrait = Ui.image("res://assets/portraits/%s.png" % b.portrait, 168)
		top.add_child(portrait)
		var v := Ui.vbox(4, BoxContainer.ALIGNMENT_CENTER)
		v.custom_minimum_size.x = 640
		var nm2 := Ui.hbox(12)
		nm2.add_child(Ui.label(b.name, 30, Data.BRASS, "limelight"))
		nm2.add_child(Ui.label(b.title, 22, Data.DIM))
		v.add_child(nm2)
		v.add_child(Ui.wrap(b.rule, 21, 640, Color("f0a090")))
		bubble = PanelContainer.new()
		bubble.add_theme_stylebox_override("panel", Ui.box(Color("f3e6cb"), Color.TRANSPARENT, 0, 10, 10))
		bubble.size_flags_horizontal = SIZE_SHRINK_BEGIN
		bubble_text = Ui.wrap("", 23, 600, Data.INK)
		bubble.add_child(bubble_text)
		bubble.modulate.a = 0
		v.add_child(bubble)
		top.add_child(v)
	else:
		var v := Ui.vbox(0, BoxContainer.ALIGNMENT_CENTER)
		var ly: Dictionary = Data.LAYOUTS[rules.door.layout]
		v.add_child(Ui.label(ly.name, 34, Data.BRASS, "limelight", HORIZONTAL_ALIGNMENT_CENTER))
		var t: String = ly.desc
		if rules.door.mod != "none":
			t += "  [b]%s[/b]: %s" % [Data.DOOR_MODS[rules.door.mod].name, Data.DOOR_MODS[rules.door.mod].desc]
		v.add_child(Ui.wrap(t, 22, 900, Data.CREAM, true))
		top.add_child(v)
	l_hint = Ui.label("", 23, Data.CREAM, "barlow500", HORIZONTAL_ALIGNMENT_CENTER)
	l_hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(l_hint)
	l_hint.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	l_hint.offset_top = -52
	l_hint.offset_bottom = -14
	popups = Control.new()
	Ui.full(popups)
	popups.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(popups)
	l_banner = Ui.label("", 96, Data.BRASS, "limelight", HORIZONTAL_ALIGNMENT_CENTER)
	l_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_banner.add_theme_constant_override("outline_size", 22)
	l_banner.add_theme_color_override("font_outline_color", Color("0c0609"))
	add_child(l_banner)
	Ui.full(l_banner)
	l_banner.modulate.a = 0


func _bar(col: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.add_theme_stylebox_override("background", Ui.box(Color("0a0508"), Color("4a3226"), 2, 4, 0))
	p.add_theme_stylebox_override("fill", Ui.box(col, Color.TRANSPARENT, 0, 4, 0))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p


func _refresh_all() -> void:
	l_debt.text = _n(rules.debt)
	l_score.text = _n(int(d_score))
	l_score.add_theme_font_size_override("font_size", 78 if d_score < 100000 else 56)
	bar.max_value = rules.debt
	bar.value = minf(d_score, rules.debt)
	var lv := d_score >= rules.debt
	(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Data.BRASS if lv else Data.RED
	l_live.text = "THE 8 IS AWAKE. SINK IT." if lv else "Pay up, then sink the 8"
	l_live.add_theme_color_override("font_color", Data.BRASS if lv else Data.DIM)
	view.set_awake(lv and rules.phase != TableRules.Phase.WON)
	_refresh_side()


func _refresh_side() -> void:
	l_strokes.text = "BREAK" if rules.breaking else str(rules.strokes)
	l_strokes.add_theme_color_override("font_color", Data.RED if rules.strokes <= 2 and not rules.breaking else Data.CREAM)
	for c in pips.get_children():
		c.queue_free()
	for i in mini(rules.strokes, 14):
		var r := ColorRect.new()
		r.color = Color("5a9fd0") if rules.strokes > 2 else Data.RED
		r.custom_minimum_size = Vector2(12, 14)
		pips.add_child(r)
	l_heat.text = "Heat  +%d mult" % rules.heat if rules.heat > 0 else "No heat"
	heat_icon.modulate = Data.DIM if rules.heat == 0 else Color("ff9a3a").lerp(Color("ff3a1a"), clampf(rules.heat / 8.0, 0, 1))
	if view.flame:
		view.flame.emitting = rules.heat >= 3 and rules.sim.cue().active
	l_cash.text = "$%d" % Run.cash
	for c in souls.get_children():
		c.queue_free()
	for i in maxi(Run.souls, 0):
		souls.add_child(Ui.icon("candle-flame", 40, Color("ffcf7a")))
	for c in left_grid.get_children():
		c.queue_free()
	for b in rules.sim.balls:
		if b.active and b.num != 0 and b.num != 8:
			var kind := b.kind
			var ic := Ui.ball(b.num, kind, 33)
			ic.mouse_filter = MOUSE_FILTER_STOP
			Ui.tip(ic, func(): return [Data.KINDS[kind].name, Data.KINDS[kind].desc, Data.CREAM])
			left_grid.add_child(ic)
	for c in charm_grid.get_children():
		c.queue_free()
	charm_nodes.clear()
	for e in Run.charms:
		var t := Ui.image("res://assets/icons/charm_%s.png" % e.id, 104)
		t.mouse_filter = MOUSE_FILTER_STOP
		Ui.tip(t, func(): return Ui.charm_tip(e.id, e))
		charm_grid.add_child(t)
		charm_nodes.append([e.id, t])
	for c in hex_row.get_children():
		c.queue_free()
	for i in Run.hexes.size():
		var id := Run.hexes[i]
		var b := TextureButton.new()
		b.texture_normal = load("res://assets/icons/hex_%s.png" % id)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(72, 72)
		b.pivot_offset = Vector2(36, 36)
		b.mouse_entered.connect(func(): b.scale = Vector2.ONE * 1.12; Sfx.play("hover", -10))
		b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
		Ui.tip(b, func(): return [Data.HEXES[id].name, Data.HEXES[id].desc, Data.VIOLET])
		b.pressed.connect(_use_hex.bind(i))
		hex_row.add_child(b)


static func _n(v: int) -> String:
	var s := str(v)
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(-3)
	return s + o


func _wait(t: float) -> void:
	var k := 0.45 if speedup or Save.s.fast else 1.0
	await get_tree().create_timer(t * k).timeout
	while main.overlay:
		await get_tree().process_frame


func _say(t: String) -> void:
	if bubble == null:
		return
	bubble_text.text = t
	bubble.modulate.a = 1
	bubble_text.visible_ratio = 0
	var tw := create_tween()
	tw.tween_property(bubble_text, "visible_ratio", 1.0, t.length() * 0.018)
	Ui.punch(portrait, 1.07)


func _taunt(kind: String) -> void:
	if rules.boss != "" and randf() < 0.65:
		var a: Array = Data.BOSSES[rules.boss][kind]
		_say(a[randi() % a.size()])


func _banner(t: String, col: Color, hold := 0.8) -> void:
	l_banner.text = t
	l_banner.add_theme_color_override("font_color", col)
	l_banner.pivot_offset = l_banner.size / 2
	l_banner.scale = Vector2(1.5, 1.5)
	var tw := create_tween()
	tw.tween_property(l_banner, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(l_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(l_banner, "modulate:a", 0.0, 0.3)


func _popup(t: String, at: Vector2, col: Color, size := 36) -> void:
	var l := Ui.label(t, size, col, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color("0c0609"))
	popups.add_child(l)
	l.reset_size()
	var p := at - l.size / 2
	p.x = clampf(p.x, 300, get_viewport_rect().size.x - 300 - l.size.x)
	# stack above anything already popping nearby
	for o in popups.get_children():
		if o != l and absf(o.position.y - p.y) < 34 and absf(o.position.x + o.size.x / 2 - at.x) < 180:
			p.y = o.position.y - 38
	p.y = maxf(p.y, 60)
	l.position = p
	Ui.punch(l, 1.5)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "position:y", p.y - 30, 0.35)
	tw.tween_callback(l.queue_free)


# --- Input -----------------------------------------------------------------------------------

func _to_aim() -> void:
	fs_key = ""
	power = 0
	view.rebuild_things()
	view.sync()
	_refresh_all()
	if rules.ball_in_hand and not rules.breaking:
		state = S.PLACE
	else:
		state = S.AIM
	_hint()


func _hint() -> void:
	match state:
		S.PLACE: l_hint.text = "Click to place the cue ball" + (" behind the line" if rules.breaking else "")
		S.AIM:
			l_hint.text = "The break is free. Hold left mouse, pull back, let go.    Right-click: move the cue ball" if rules.breaking \
				else "Hold left mouse and pull back to shoot    Wheel: fine aim    WASD: spin"
		S.CHARGE: l_hint.text = "Release to shoot    Right-click to cancel"
		S.ROLL: l_hint.text = "Hold Space to fast-forward"
		_: l_hint.text = ""


func _unhandled_input(e: InputEvent) -> void:
	if main.busy():
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and state == S.PLACE:
				if rules.place_cue(rules.sim.cue().pos):
					Sfx.play("clack", -8, 0.8)
					state = S.AIM
					fine = 0
					_hint()
				else:
					Sfx.play("deny", -6)
			elif e.pressed and state == S.AIM:
				press = e.position
				power = 0
				state = S.CHARGE
				_hint()
			elif not e.pressed and state == S.CHARGE:
				if power < 0.03:
					state = S.AIM
					_hint()
				else:
					_shoot()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if state == S.CHARGE:
				state = S.AIM
				power = 0
				_hint()
			elif state == S.AIM and rules.ball_in_hand:
				state = S.PLACE
				_hint()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			fine += 0.0022
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			fine -= 0.0022


func _use_hex(i: int) -> void:
	if state != S.AIM and state != S.PLACE:
		Sfx.play("deny", -6)
		return
	var id := Run.hexes[i]
	if not rules.use_hex(id):
		Sfx.play("deny", -6)
		return
	Run.hexes.remove_at(i)
	Ui.hide_tip()
	Sfx.play("heat", 0)
	_popup(Data.HEXES[id].name.to_upper(), get_viewport_rect().size * Vector2(0.5, 0.4), Data.VIOLET, 48)
	if id == "rewind":
		d_score = rules.score
	if id == "graves":
		view.build(rules.sim, Run.act())
	if id == "midas":
		Sfx.play("coin")
	if id == "kick":
		view.guide_clear()
		view.cue_stick.visible = false
		view.shake = 1.5
		Sfx.play("boom", -4)
		state = S.ROLL
		_roll_time = 0
		_refresh_all()
		_hint()
		return
	_to_aim()


func _shoot() -> void:
	state = S.PLAY
	view.guide_clear()
	strike_t = 0.0
	_hint()


func _process(delta: float) -> void:
	if rules == null:
		return
	speedup = Input.is_key_pressed(KEY_SPACE)
	_clack_cd -= delta
	if state in [S.AIM, S.CHARGE] and not main.busy():
		var s := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if s != Vector2.ZERO:
			spin_w.set_spin(spin_w.spin + s * delta * 1.6)
	match state:
		S.PLACE:
			var c := rules.sim.cue()
			var p := rules.sim.clamp_inside(view.mouse_on_table(get_viewport().get_mouse_position()))
			if rules.breaking:
				p.x = minf(p.x, -rules.sim.hx * 0.5 - 0.01)
			c.pos = p
			view.cue_stick.visible = false
			view.guide_begin()
			view.ring(p, PoolSim.R * 1.5, 0.08, Data.TEAL if rules.sim.is_free(p, c) else Data.RED)
			view.guide_end()
		S.AIM, S.CHARGE:
			_aim(delta)
		S.ROLL:
			_roll(delta)
	if strike_t >= 0.0:
		strike_t += delta
		var back := lerpf(0.3 + power * 3.2, 0.0, clampf(strike_t / 0.07, 0, 1))
		view.show_cue(rules.sim.cue().pos, aim, back, spin_w.spin)
		if strike_t >= 0.07:
			strike_t = -1.0
			_fire()
	power_bar.value = power
	view.sync(delta)


func _aim(delta: float) -> void:
	var mp := get_viewport().get_mouse_position()
	var c := rules.sim.cue()
	if state == S.AIM:
		if mp.distance_to(last_mouse) > 3.0:
			fine = 0.0
			last_mouse = mp
		var d := view.mouse_on_table(mp) - c.pos
		if d.length() > 0.3:
			aim = d.normalized()
	else:
		var sd := (view.to_screen(c.pos + aim * 3.0, 0.3) - view.to_screen(c.pos, 0.3)).normalized()
		power = clampf((press - mp).dot(sd) / 340.0, 0.0, 1.0)
	var dir := _dir()
	if Run.has("moonshine"):
		sway += delta
	view.show_cue(c.pos, dir, 0.3 + power * 3.2, spin_w.spin)
	_guide(dir)


func _dir() -> Vector2:
	var a := fine
	if Run.has("moonshine"):
		a += sin(sway * 1.7) * 0.016 + sin(sway * 2.9) * 0.008
	return aim.rotated(a)


func _guide(dir: Vector2) -> void:
	view.guide_begin()
	var sim := rules.sim
	var c := sim.cue()
	var reach := 17.0 * float(Data.CUES[Run.cue].aim)
	if Run.has("lens"):
		reach *= 2.0
	var white := Color(1, 1, 1, 0.75)
	var o := c.pos
	var d := dir
	var left := reach
	var first := true
	for hop in 4:
		var h := sim.trace(o, d, c)
		var l := minf(h.t, left)
		view.line(o + d * (PoolSim.R if first else 0.0), o + d * l, 0.07, white, Color(1, 1, 1, 0.75 if h.t < left else 0.0), 0.42)
		left -= h.t
		if left <= 0.0:
			break
		o += d * h.t
		if h.kind == "ball":
			var b: PoolSim.Ball = h.ball
			var bad := b.num == 8 and not rules.live()
			view.ring(o, PoolSim.R, 0.06, Data.RED if bad else white)
			var n: Vector2 = -h.n
			var cut := d.dot(n)
			var ol := clampf(1.5 + 3.6 * cut, 1.0, 5.0) * (2.4 if reach > 20 else 1.0) * (0.75 if Run.cue in ["viper", "sledge"] else 1.0)
			var col := Data.RED if bad else Data.BRASS
			var ht := sim.trace(b.pos, n, b)
			var e := minf(ol, ht.t)
			view.line(b.pos + n * PoolSim.R, b.pos + n * e, 0.09, Color(col, 0.95), Color(col, 0.95 if ht.kind == "pocket" and ht.t < ol else 0.1))
			if ht.kind == "pocket" and ht.t < ol:
				view.ring(sim.pockets[ht.pocket], sim.pocket_r[ht.pocket] * 0.8, 0.1, Color(col, 0.9), 0.66)
			var tan := d - n * cut
			if tan.length() > 0.05:
				view.line(o, o + tan.normalized() * tan.length() * 2.2, 0.05, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.0))
			break
		elif h.kind == "rail":
			d = d.bounce(h.n)
			view.ring(o, PoolSim.R, 0.04, Color(1, 1, 1, 0.3))
		elif h.kind == "portal":
			o = h.to + d * 0.75
		elif h.kind == "pocket":
			view.ring(sim.pockets[h.pocket], sim.pocket_r[h.pocket] * 0.8, 0.1, Data.RED, 0.66)
			break
		first = false
	if rules.foresight:
		_foresight(dir)
	view.guide_end()


func _foresight(dir: Vector2) -> void:
	## Runs a cloned simulation a little each frame and draws where everything goes.
	var pw := power if state == S.CHARGE and power > 0.03 else 0.5
	var key := "%.4f %.2f %s" % [dir.angle(), pw, spin_w.spin]
	if key != fs_key:
		fs_key = key
		fs_sim = rules.sim.clone()
		fs_sim.strike(dir, rules.speed_for(pw), spin_w.spin * rules.spin_scale())
		fs_paths = {}
		for b in fs_sim.balls:
			fs_paths[b.id] = [b.pos]
	var t0 := Time.get_ticks_msec()
	while fs_sim.moving and Time.get_ticks_msec() - t0 < 7:
		for k in 3:
			fs_sim.advance(1.0 / 120.0)
		for b in fs_sim.balls:
			if not fs_paths.has(b.id):
				fs_paths[b.id] = [b.pos]
			var a: Array = fs_paths[b.id]
			if b.pos.distance_squared_to(a[-1]) > 0.04:
				a.append(b.pos)
	for b in fs_sim.balls:
		var a: Array = fs_paths[b.id]
		if a.size() < 2:
			continue
		var col := Color(1, 1, 1, 0.5) if b.num == 0 else Color(Data.VIOLET, 0.7)
		if not b.active:
			col = Color(Data.RED if b.num in [0, 8] else Data.BRASS, 0.9)
		for i in range(1, a.size()):
			view.line(a[i - 1], a[i], 0.05, col, col, 0.0, 0.03)
		if b.active:
			view.ring(a[-1], PoolSim.R, 0.05, col, 0.03)


func _fire() -> void:
	var d := _dir()
	rules.shoot(d, power, spin_w.spin)
	Sfx.play("strike", lerpf(-10, 2, power), lerpf(0.9, 1.15, power))
	view.shake = power * 0.35
	state = S.ROLL
	_roll_time = 0
	_acc = 0
	d_pts = 0
	d_mult = 0
	l_pts.text = "0"
	l_mult.text = "0"
	_hint()
	get_tree().create_timer(0.25).timeout.connect(func():
		if is_instance_valid(view) and state != S.AIM: view.cue_stick.visible = false)


func _roll(delta: float) -> void:
	if main.busy():
		return
	var k := 1.0
	_roll_time += delta
	if slowmo > 0.0:
		slowmo -= delta
		k = 0.22
	elif speedup:
		k = 4.0
	elif _roll_time > 6.0 or Save.s.fast:
		k = 1.8
	_acc += minf(delta, 0.05) * k
	while _acc >= 1.0 / 120.0 and rules.sim.moving:
		_acc -= 1.0 / 120.0
		rules.sim.advance(1.0 / 120.0)
	_events()
	if not rules.sim.moving:
		_resolve()


func _events() -> void:
	var n := 0
	for e in rules.sim.events:
		var v: float = e.get("v", 0.0)
		match e.t:
			"hit":
				n += 1
				if n <= 3 and v > 0.7:
					Sfx.play("clack", clampf(linear_to_db(v / 26.0), -26, 1))
				if v > 28:
					view.burst(e.p, Color(1, 0.95, 0.8), 8, 5, 0.06, 0.35)
					view.shake = maxf(view.shake, 0.25)
			"rail", "gate", "pillar":
				if v > 1.5:
					Sfx.play("rail", clampf(linear_to_db(v / 24.0), -24, 0), 1.0 if e.t == "rail" else 1.5)
			"bumper":
				Sfx.play("bumper", -3, 1.0 + randf() * 0.3)
				view.bump_thing(e.at)
				view.burst(e.p, Color("ff5a3a"), 14, 7)
				view.shake = maxf(view.shake, 0.2)
			"portal":
				Sfx.play("portal", -4)
				view.burst(e.p, Data.TEAL, 14, 5)
			"boom":
				Sfx.play("boom")
				view.burst(e.p, Color("ff8a2a"), 60, 14, 0.2, 0.9)
				view.shockwave(e.p, e.r, Color("ff9a4a"))
				view.shake = 1.4
			"twin":
				Sfx.play("glass", -8, 1.5)
				view.burst(e.p, Data.TEAL, 20, 6)
			"zap":
				Sfx.play("zap", -3)
				view.burst(e.to, Color("8ad0ff"), 22, 8)
				view.shockwave(e.to, 1.2, Color("8ad0ff"))
			"pot":
				view.drop_ball(e.a, e.pocket)
				Sfx.play("pocket", 1)
				var b: PoolSim.Ball = null
				for x in rules.sim.balls:
					if x.id == e.a:
						b = x
				if b.num == 0:
					Sfx.play("scratch", 0)
					view.burst(e.p, Data.RED, 30, 7)
				elif b.num == 8:
					slowmo = 0.7
					view.shake = 0.6
					Sfx.play("toll" if not rules.live() else "eight", -2)
					view.burst(e.p, Data.BRASS if rules.live() else Data.RED, 60, 11, 0.16, 1.1)
				else:
					view.burst(e.p, Data.BRASS, 26, 8)
					view.shake = maxf(view.shake, 0.3)
	rules.sim.events.clear()


# --- Acting out the score -----------------------------------------------------------------------

func _resolve() -> void:
	state = S.PLAY
	_hint()
	view.cue_stick.visible = false
	view.flame.emitting = false
	var r := rules.finish_shot()
	if r.gained > 0:
		await _play_beats(r)
	elif not r.beats.is_empty():
		for b in r.beats:
			_popup(b.text, view.to_screen(b.pos) if b.has("pos") else size / 2, Data.BRASS)
			Sfx.play("coin", -4)
	for t: String in r.notes:
		_popup(t, size * Vector2(0.5, 0.42), Data.RED if t != "PARDONED" else Data.TEAL, 46)
		if "SHATTERS" in t:
			Sfx.play("glass")
		await _wait(0.55)
	if r.scratch and not "PARDONED" in r.notes:
		_banner("SCRATCH", Data.RED, 0.6)
		_taunt("bad")
		await _wait(0.9)
	elif r.balls == 0 and r.eight == "":
		_taunt("bad")
	elif r.gained > 0 and r.gained > rules.debt * 0.12:
		_taunt("good")
	if r.refund > 0:
		_popup("+%d STROKE%s" % [r.refund, "S" if r.refund > 1 else ""], size * Vector2(0.5, 0.5), Color("7ac0f0"), 44)
		Sfx.play("mult", -4, 1.2)
		await _wait(0.4)
	if r.chopped >= 0:
		Sfx.play("chop")
		view.shake = 1.0
		for b in rules.sim.balls:
			if b.id == r.chopped:
				view.burst(b.pos, Data.RED, 40, 8)
				_popup("CHOP! THE %d IS GONE" % b.num, view.to_screen(b.pos), Data.RED, 44)
		view.sync()
		await _wait(0.8)
	match r.eight:
		"golden":
			_banner("8 ON THE BREAK!  +$8", Data.BRASS, 1.2)
			Sfx.play("win", -4)
			await _wait(1.6)
		"early":
			_banner("TOO SOON", Data.RED, 1.1)
			Sfx.play("toll")
			view.shake = 1.0
			_popup("The 8 wasn't awake yet. -1 soul.", size * Vector2(0.5, 0.62), Data.CREAM, 34)
			await _wait(1.9)
		"spoiled":
			_banner("SPOILED", Data.RED, 1.0)
			_popup("You can't scratch on the 8.", size * Vector2(0.5, 0.62), Data.CREAM, 34)
			await _wait(1.6)
	_refresh_all()
	if not r.was_live and rules.live() and rules.phase == TableRules.Phase.AIM:
		view.sync()
		Sfx.play("eight")
		view.shockwave(rules.sim.eight().pos, 4.0, Data.BRASS)
		_banner("THE 8 WAKES", Data.BRASS, 1.0)
		await _wait(1.5)
	if r.rerack:
		_banner("RE-RACK", Data.TEAL, 0.6)
		Sfx.play("pocket")
		view.sync()
		await _wait(0.9)
	if r.phase_up:
		view.shake = 1.5
		Sfx.play("scratch", 2, 0.8)
		_say(Data.BOSSES.scratch.phase[rules.boss_phase])
		await _wait(2.2)
	match rules.phase:
		TableRules.Phase.AIM:
			if rules.strokes == 1:
				_popup("LAST STROKE", size * Vector2(0.5, 0.4), Data.RED, 50)
				Sfx.play("toll", -10, 1.4)
			if rules.boss in ["shark", "scratch"]:
				Sfx.play("chop", -14, 1.6)
			_to_aim()
		TableRules.Phase.WON:
			Sfx.play("win")
			view.set_awake(false)
			for i in 6:
				view.burst(rules.sim.pockets[i], [Data.BRASS, Data.TEAL, Data.RED][i % 3], 50, 13, 0.14, 1.4)
			_banner("DEBT PAID", Data.BRASS, 1.6)
			if rules.boss != "":
				_say(Data.BOSSES[rules.boss].lose)
				await _wait(1.6)
			await _wait(2.2)
			finished.emit(rules.phase)
		TableRules.Phase.ESCAPED:
			Sfx.play("toll")
			_banner("THE 8 GOT AWAY", Data.RED, 1.8)
			_popup("The debt is paid, but he keeps a soul and the change.", size * Vector2(0.5, 0.63), Data.CREAM, 32)
			await _wait(2.6)
			finished.emit(rules.phase)
		TableRules.Phase.LOST:
			Sfx.play("lose")
			_taunt("bad")
			_banner("OUT OF STROKES" if Run.souls > 0 or rules.strokes <= 0 else "NO SOULS LEFT", Data.RED, 1.8)
			await _wait(2.6)
			finished.emit(rules.phase)


func _play_beats(r: Dictionary) -> void:
	var pts := 0.0
	var mult := 1.0
	l_pts.text = "0"
	l_mult.text = "1"
	var n: int = r.beats.size()
	var step := clampf(3.4 / n, 0.1, 0.34)
	var i := 0
	var ordered: Array = r.beats.filter(func(b): return not b.has("x")) + r.beats.filter(func(b): return b.has("x"))
	for b: Dictionary in ordered:
		var at: Vector2 = size * Vector2(0.5, 0.45)
		if b.has("pos"):
			at = view.to_screen(b.pos)
		var pitch := 1.0 + minf(i, 16) * 0.055
		if b.has("charm"):
			for c in charm_nodes:
				if c[0] == b.charm and is_instance_valid(c[1]):
					Ui.punch(c[1], 1.3)
		var col := Data.CREAM
		if b.has("pts"):
			pts += b.pts
			l_pts.text = _n(int(pts))
			Ui.punch(l_pts, 1.3)
			col = Color("8ac4ff")
			Sfx.play("tick", -5, pitch)
		elif b.has("mult"):
			mult += b.mult
			l_mult.text = _fmt(mult)
			Ui.punch(l_mult, 1.3)
			col = Color("ff8a6a")
			Sfx.play("mult", -5, pitch)
		elif b.has("x"):
			mult *= b.x
			l_mult.text = _fmt(mult)
			Ui.punch(l_mult, 1.6)
			col = Color("ffd24a")
			view.shake = maxf(view.shake, 0.4)
			Sfx.play("xmult", -3, 0.9 + i * 0.03)
		elif b.has("cash"):
			col = Data.BRASS
			Sfx.play("coin", -4)
		if b.text != "HEAT":
			_popup(b.text, at, col, 40 if b.has("x") else 34)
		i += 1
		await _wait(step)
	l_mult.text = _fmt(r.mult)
	await _wait(0.12)
	var big: bool = r.gained >= rules.debt * 0.4
	_popup("+" + _n(r.gained), size * Vector2(0.5, 0.36), Data.BRASS, 110 if big else 72)
	Sfx.play("slam", 0 if big else -5)
	view.shake = maxf(view.shake, 1.0 if big else 0.35)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		d_score = v
		l_score.text = _n(int(v))
		bar.value = minf(v, rules.debt), d_score, float(rules.score), 0.45)
	Ui.punch(l_score, 1.3)
	await _wait(0.6)
	d_score = rules.score


static func _fmt(m: float) -> String:
	return str(int(m)) if absf(m - roundf(m)) < 0.05 or m >= 100 else String.num(m, 1)
