class_name TableScreen
extends Control
## The table itself: aiming, shooting, HUD, and acting out the score.

signal finished(phase: int)

enum S { INTRO, PLACE, AIM, CHARGE, ROLL, PLAY, CALL }

const HUD_Y := 890.0

var main: Node
var view: TableView
var rules: TableRules
var state := S.INTRO
var aim := Vector2.RIGHT
var fine := 0.0
var last_mouse := Vector2.ZERO
var press := Vector2.ZERO
var power := 0.0
var last_power := 0.5
var strike_t := -1.0
var slowmo := 0.0
var speedup := false
var fs_sim: PoolSim
var fs_paths := {}
var fs_key := ""
var probe := {}
var probe_key := ""
var sway := 0.0
var _acc := 0.0
var _roll_time := 0.0
var theirs := false        # the balls rolling now are the boss's doing
var clock := 0.0           # the Clockmaker: seconds left on this shot
var _tocked := 99

# displayed values
var d_score := 0.0

var l_debt: Label
var l_score: Label
var l_paid: Label
var l_shot: Label
var l_what: Label
var l_cash: Label
var hint: PanelContainer
var l_hint: Label
var banner: PanelContainer
var l_banner: Label
var matches: MatchRow
var souls: HBoxContainer
var charm_box: CharmRow
var hex_box: Control
var spin_w: SpinWidget
var angle_w: AngleWidget
var figure: TextureRect
var bubble: PanelContainer
var bubble_text: RichTextLabel
var bubble_tw: Tween
var popups: Control


func setup(m: Node, door: Dictionary) -> void:
	main = m
	view = m.view
	rules = TableRules.new()
	rules.setup(door)
	view.build(rules.sim, Run.act())


func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	_build_hud()
	_refresh_all()
	Run.changed.connect(_refresh_side)
	Sfx.music(rules.boss if rules.boss != "" else "table%d" % Run.act())
	Sfx.heat(false)
	_intro()


func _intro() -> void:
	_set_hint("")
	await _wait(0.5)
	if rules.boss != "":
		var b: Dictionary = Data.BOSSES[rules.boss]
		_banner(b.name, Data.RED, 1.2)
		await _wait(1.2)
		if Run.tries > 0:
			_say(Story.BOSS[rules.boss].retry)
	else:
		_banner(Data.LAYOUTS[rules.door.layout].name, Data.INK, 1.0)
		await _wait(0.9)
		if Run.floor_i == 0 and Run.tries == 0 and Save.s.last_run != "none":
			_say(Story.GOSSIP[Save.s.last_run])
		elif randf() < 0.6:
			_say(Data.BARKEEP[randi() % Data.BARKEEP.size()])
	if not Save.s.seen_help:
		Save.s.seen_help = true
		Save.write()
		main.show_help()
	_to_aim()


# --- HUD --------------------------------------------------------------------------------

func _put(c: Control, x: float, y: float) -> Control:
	add_child(c)
	c.position = Vector2(x, y)
	return c


func _build_hud() -> void:
	var boss: Dictionary = Data.BOSSES[rules.boss] if rules.boss != "" else {}
	Ui.block(self, Rect2(0, 0, 346, 222), Data.PAPER)     # the cue slides under this
	# left column: who you're playing, what the catch is, what you have left
	var fig := Ui.figure(boss.get("portrait", "barkeep"), 600)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	clip.size = Vector2(344, 610)
	_put(clip, 0, 262)
	clip.add_child(fig)
	fig.position = Vector2(-6, 10)
	figure = fig
	Ui.block(self, Rect2(14, 869, 326, 6), Data.INK)
	var nm: String = boss.name if boss else Data.LAYOUTS[rules.door.layout].name
	var t := Ui.script(nm, 62)
	while t.get_theme_font("font").get_string_size(nm, 0, -1, t.get_theme_font_size("font_size")).x > 308:
		t.add_theme_font_size_override("font_size", t.get_theme_font_size("font_size") - 2)
	t.size = Vector2(320, 80)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(t, 20, 2)
	var rule: String = (boss.rule.replace("20", str(int(_clock_full()))) if rules.boss == "clockmaker" else boss.rule) if boss else Data.LAYOUTS[rules.door.layout].desc
	if rules.door.mod != "none":
		rule += " [b]%s.[/b]" % Data.DOOR_MODS[rules.door.mod].name
	var cr := Ui.wrap("[b]Circle %d.[/b] %s" % [Run.floor_i + 1, rule], 23, 316)
	cr.add_theme_constant_override("line_separation", -3)
	_put(cr, 20, 80)
	souls = Ui.hbox(3)
	_put(souls, 20, 176)
	l_cash = Ui.poster("", 44, Data.RED)
	_put(l_cash, 176, 170)
	var menu := Ui.button("Menu", func(): main.show_pause(), 24)
	Ui.tighten(menu, 14, 5)
	_put(menu, 262, 176)

	# the tab
	var bill := Bill.new()
	_put(bill, 20, HUD_Y)
	for r: Array in [["YOU OWE", 4], ["PAID", 44]]:
		var l := Ui.poster(r[0], 36)
		bill.add_child(l)
		l.position = Vector2(16, r[1])
	l_debt = _num(bill, 4, 40)
	l_score = _num(bill, 44, 40)
	l_what = Ui.poster("", 36, Data.RED)
	bill.add_child(l_what)
	l_what.position = Vector2(16, 108)
	l_shot = _num(bill, 92, 62)
	l_shot.add_theme_color_override("font_color", Data.RED)
	Ui.tip(bill, func(): return ["The tab", "Each shot scores [b]points x mult[/b]. Pay what you owe, then sink the 8.\n\n[b]Heat[/b]: every scoring shot in a row adds +1 mult to the next. A miss puts it out.", Data.RED])

	matches = MatchRow.new()
	_put(matches, 356, HUD_Y)
	Ui.tip(matches, func(): return ["Strokes", "The break is free. Pot two or more in one shot and you get the stroke back.", Data.RED])
	charm_box = CharmRow.new(Vector2(96, 176), 10, true, false)
	_put(charm_box, 600, HUD_Y)
	hex_box = Control.new()
	_put(hex_box, 1246, HUD_Y)

	# spin and cue angle
	Ui.block(self, Rect2(1424, HUD_Y, 480, 176), Data.CARD)
	spin_w = SpinWidget.new()
	_put(spin_w, 1424, HUD_Y)
	Ui.tip(spin_w, func(): return ["Spin", "Drag the dot, or use [b]W A S D[/b]. Right-click to centre it.", Data.RED])
	angle_w = AngleWidget.new()
	_put(angle_w, 1616, HUD_Y)
	Ui.tip(angle_w, func(): return ["Cue angle", "Drag the cue, or use [b]Q[/b] and [b]E[/b].\n\nRaised with side spin, the ball [b]curves[/b]. Raised and struck in the centre, it [b]jumps[/b].\n\nIt hits softer, and you see less of the line.", Data.RED])
	var fr := Panel.new()
	fr.add_theme_stylebox_override("panel", Ui.box(Color.TRANSPARENT, Data.INK, 4))
	fr.size = Vector2(480, 176)
	fr.mouse_filter = MOUSE_FILTER_IGNORE
	_put(fr, 1424, HUD_Y)
	Ui.block(self, Rect2(1614, HUD_Y, 4, 176), Data.INK)

	bubble = PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", Ui.box(Data.CARD, Data.INK, 4, 14))
	bubble_text = Ui.wrap("", 24, 278, Data.INK, true)
	bubble.add_child(bubble_text)
	bubble.mouse_filter = MOUSE_FILTER_IGNORE
	bubble.visible = false
	_put(bubble, 18, 226)

	hint = PanelContainer.new()
	var hb := Ui.box(Data.CARD, Data.INK, 3, 5)
	hb.content_margin_left = 14
	hb.content_margin_right = 14
	hint.add_theme_stylebox_override("panel", hb)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	l_hint = Ui.label("", 21, Data.INK, "barlow700", HORIZONTAL_ALIGNMENT_CENTER)
	hint.add_child(l_hint)
	add_child(hint)
	popups = Control.new()
	Ui.full(popups)
	popups.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(popups)
	banner = PanelContainer.new()
	l_banner = Ui.poster("", 150, Data.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_child(l_banner)
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	banner.visible = false
	add_child(banner)


class Bill extends Control:
	func _init() -> void:
		size = Vector2(318, 176)
	func _draw() -> void:
		var p := PackedVector2Array([Vector2(2, 2), Vector2(316, 2)])
		for i in 21:
			p.append(Vector2(316 - i * 15.7, 174 if i % 2 == 0 else 164))
		draw_colored_polygon(p, Data.CARD)
		p.append(p[0])
		draw_polyline(p, Data.INK, 4)
		draw_line(Vector2(16, 92), Vector2(302, 92), Data.INK, 3)


func _num(p: Control, y: float, fs: int) -> Label:
	var l := Ui.poster("", fs, Data.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	p.add_child(l)
	l.position = Vector2(100, y)
	l.size = Vector2(202, 0)
	return l


func _refresh_all() -> void:
	l_debt.text = _n(rules.debt)
	l_score.text = _n(int(d_score))
	var lv := d_score >= rules.wake()
	l_score.add_theme_color_override("font_color", Data.GREEN if lv else Data.INK)
	view.set_awake(lv and rules.phase != TableRules.Phase.WON)
	_show_heat()
	_refresh_side()


func _show_heat() -> void:
	## Between shots the bottom line of the tab says what the next shot has going for it.
	if d_score >= rules.wake():
		l_what.text = "SINK THE 8"
		l_shot.text = ""
	else:
		l_what.text = "HEAT" if rules.heat > 0 else "NEXT SHOT"
		_fit_shot("+%d MULT" % rules.heat if rules.heat > 0 else "x 1")


func _fit_shot(t: String) -> void:
	l_shot.text = t
	var room := 286.0 - l_what.get_theme_font("font").get_string_size(l_what.text, 0, -1, 36).x - 14.0
	var fs := 62
	while fs > 24 and l_shot.get_theme_font("font").get_string_size(t, 0, -1, fs).x > room:
		fs -= 2
	l_shot.add_theme_font_size_override("font_size", fs)
	l_shot.position = Vector2(302 - room, 128 - fs * 0.6)
	l_shot.size = Vector2(room, 0)


func _refresh_side() -> void:
	matches.show_strokes(rules.strokes, rules.max_strokes, "FREE BREAK" if rules.breaking else ("%d STROKE%s" % [rules.strokes, "" if rules.strokes == 1 else "S"]))
	view.heat = rules.heat
	l_cash.text = Run.money()
	for c in souls.get_children():
		c.queue_free()
	for i in maxi(Run.souls, 0):
		souls.add_child(Candle.new())
	charm_box.refresh()
	for c in hex_box.get_children():
		c.queue_free()
	for i in Run.MAX_HEXES:
		if i >= Run.hexes.size():
			var sl := EmptySlot.new(Vector2(158, 54))
			hex_box.add_child(sl)
			sl.position = Vector2(0, i * 61)
			continue
		var b := hex_tag(Run.hexes[i], Vector2(158, 54), 26)
		b.pressed.connect(_use_hex.bind(i))
		hex_box.add_child(b)
		b.position = Vector2(0, i * 61)


## A hex, as a printed ticket you can press.
static func hex_tag(id: String, sz: Vector2, fs: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size = sz
	b.add_theme_stylebox_override("normal", Ui.box(Data.INK, Data.INK, 4, 0))
	b.add_theme_stylebox_override("hover", Ui.box(Data.RED, Data.INK, 4, 0))
	b.add_theme_stylebox_override("pressed", Ui.box(Data.RED, Data.INK, 4, 0))
	var ic := Ui.icon(Data.HEXES[id].icon, sz.y - 12, Data.PAPER)
	ic.position = Vector2(6, 6)
	b.add_child(ic)
	var t := Ui.poster(Data.HEXES[id].name, fs, Data.PAPER)
	while fs > 14 and t.get_theme_font("font").get_string_size(t.text, 0, -1, fs).x > sz.x - sz.y - 8:
		fs -= 1
	t.add_theme_font_size_override("font_size", fs)
	t.size = Vector2(sz.x - sz.y, sz.y)
	t.position = Vector2(sz.y + 2, 0)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(t)
	b.mouse_entered.connect(func(): Sfx.play("hover", -10))
	Ui.tip(b, func(): return [Data.HEXES[id].name, Data.HEXES[id].desc, Data.INK, "Hex: one use, at the table"])
	return b


class Candle extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(26, 40)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_rect(Rect2(5, 17, 16, 23), Data.INK)
		draw_rect(Rect2(8, 20, 10, 17), Data.CARD)
		draw_colored_polygon(PackedVector2Array([Vector2(13, -4), Vector2(18, 5), Vector2(17, 12), Vector2(13, 15), Vector2(9, 12), Vector2(8, 5)]), Data.RED)


class EmptySlot extends Control:
	func _init(sz: Vector2) -> void:
		custom_minimum_size = sz
		size = sz
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			draw_dashed_line(c[i], c[(i + 1) % 4], Color(Data.INK, 0.6), 3, 9)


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
	bubble_text.text = "[center]%s[/center]" % t
	bubble.visible = true
	bubble.size = Vector2.ZERO
	bubble_text.visible_ratio = 0
	if bubble_tw:
		bubble_tw.kill()
	bubble_tw = create_tween()
	bubble_tw.tween_property(bubble_text, "visible_ratio", 1.0, t.length() * 0.018)
	bubble_tw.tween_interval(3.0 + t.length() * 0.03)
	bubble_tw.tween_callback(func(): bubble.visible = false)
	figure.pivot_offset = Vector2(180, 600)
	figure.scale = Vector2(1.03, 1.03)
	create_tween().tween_property(figure, "scale", Vector2.ONE, 0.25)


func _taunt(kind: String) -> void:
	if rules.boss != "" and randf() < 0.65:
		var a: Array = Data.BOSSES[rules.boss][kind]
		_say(a[randi() % a.size()])


func _banner(t: String, col: Color, hold := 0.8) -> void:
	## A strip of poster pasted across the table.
	l_banner.text = t.to_upper()
	banner.add_theme_stylebox_override("panel", Ui.box(col, Data.INK, 8, 10))
	banner.visible = true
	banner.modulate.a = 1.0
	banner.custom_minimum_size.x = 1100
	banner.size = Vector2.ZERO
	banner.reset_size()
	banner.position = TableView.CENTER - banner.size / 2
	banner.pivot_offset = banner.size / 2
	banner.rotation = -0.05
	banner.scale = Vector2(1.6, 1.6)
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): view.shake = maxf(view.shake, 0.3))
	tw.tween_interval(hold)
	tw.tween_property(banner, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func(): banner.visible = false)


func _popup(t: String, p: Vector2, col: Color, fs := 38) -> void:
	## Little printed tags. The ink says what kind of number it is.
	var tag := PanelContainer.new()
	var light := col == Data.CARD
	var sb := Ui.box(col, Data.INK, 4, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	tag.add_child(Ui.poster(t, fs, Data.INK if light else Data.PAPER, HORIZONTAL_ALIGNMENT_CENTER))
	popups.add_child(tag)
	tag.reset_size()
	var q := p - tag.size / 2
	q.x = clampf(q.x, 360, 1900 - tag.size.x)
	# stack above anything already popping nearby
	for i in 8:
		var clash := false
		for o: Control in popups.get_children():
			if o != tag and Rect2(o.position, o.size).grow(3).intersects(Rect2(q, tag.size)):
				q.y = o.position.y - tag.size.y - 4
				clash = true
		if not clash:
			break
	if q.y < 8:
		q.y = p.y + 40
	tag.position = q
	tag.rotation = randf_range(-0.04, 0.04)
	Ui.punch(tag, 1.35)
	var tw := create_tween()
	tw.tween_interval(0.85)
	tw.tween_property(tag, "modulate:a", 0.0, 0.2)
	tw.tween_callback(tag.queue_free)


# --- Input -----------------------------------------------------------------------------------

func _to_aim() -> void:
	Sfx.play("chalk", -16)
	theirs = false
	fs_key = ""
	probe_key = ""
	power = 0
	view.rebuild_things()
	view.sync()
	_refresh_all()
	if rules.ball_in_hand and not rules.breaking:
		state = S.PLACE
	else:
		_aim_or_call()
	view.set_called(rules.called)
	view.set_lot(rules.lot)
	if rules.boss == "clockmaker" and not rules.breaking:
		clock = _clock_full()
		_tocked = 99
	_hint()


func _clock_full() -> float:
	return TableRules.CLOCK * (2.0 if Save.s.slow_clock else 1.0)


## The Clockmaker counts while you think, and nothing else does.
func _tick(delta: float) -> void:
	if rules.boss != "clockmaker" or rules.breaking:
		return
	if not state in [S.AIM, S.CHARGE, S.PLACE, S.CALL]:
		view.set_clock(-1.0, 1.0)
		return
	if main.busy():
		return
	clock -= delta
	view.set_clock(maxf(clock, 0.0), _clock_full())
	if clock < 5.0 and ceili(clock) != _tocked:
		_tocked = ceili(clock)
		Sfx.play("tock", -4)
	if clock <= 0.0:
		_time_up()


func _time_up() -> void:
	state = S.PLAY
	power = 0.0
	view.guide_clear()
	view.hide_cue()
	_hint()
	var r := rules.time_up()
	Sfx.play("toll", -4, 1.3)
	_popup("TIME!  -1 STROKE", TableView.CENTER, Data.RED, 64)
	_refresh_all()
	await _wait(1.0)
	for t: String in r.notes:
		_popup(t, TableView.CENTER, Data.GREEN, 54)
		await _wait(0.8)
	await _next()


func _aim_or_call() -> void:
	state = S.CALL if rules.needs_call() else S.AIM


func _pocket_at(mp: Vector2) -> int:
	var p := view.mouse_on_table(mp)
	for i in 6:
		if not rules.sim.closed[i] and p.distance_to(rules.sim.pockets[i]) < rules.sim.pocket_r[i] + 0.7:
			return i
	return -1


func _call_pocket(i: int) -> bool:
	if i < 0 or not rules.call_pocket(i):
		return false
	Sfx.play("card", -2)
	view.set_called(i)
	state = S.AIM
	_hint()
	return true


func _set_hint(t: String) -> void:
	l_hint.text = t
	hint.visible = t != ""
	hint.size = Vector2.ZERO
	hint.reset_size()
	hint.position = Vector2(777 - hint.size.x / 2, 872 - hint.size.y / 2 - 14)     # between the pockets


func _hint() -> void:
	match state:
		S.PLACE: _set_hint("Click to place the cue ball" + (" behind the line" if rules.behind_line() else ""))
		S.CALL: _set_hint("Call your pocket: click where the 8 will go")
		S.AIM:
			_set_hint("Free break. Hold left mouse, pull back, let go.  Right-click: move ball" if rules.breaking \
				else "Hold left mouse, pull back, let go.  Click a pocket to change your call" if rules.called >= 0 \
				else "Hold left mouse, pull back, let go.  Wheel: fine aim  WASD: spin  Q E: cue angle")
		S.CHARGE: _set_hint("Release to shoot.  Right-click to cancel")
		S.ROLL: _set_hint("Right-click to pull the leash.  Hold Space to fast-forward" if rules.can_leash() and not theirs else "Hold Space to fast-forward")
		_: _set_hint("")


func _unhandled_input(e: InputEvent) -> void:
	if main.busy():
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and state == S.PLACE:
				if rules.place_cue(rules.sim.cue().pos):
					Sfx.play("clack", -8, 0.8)
					_aim_or_call()
					fine = 0
					_hint()
				else:
					Sfx.play("deny", -6)
			elif e.pressed and state == S.CALL:
				if not _call_pocket(_pocket_at(e.position)):
					Sfx.play("deny", -6)
			elif e.pressed and state == S.AIM:
				press = e.position
				power = 0
				state = S.CHARGE
				_hint()
			elif not e.pressed and state == S.CHARGE:
				if power < 0.03:
					state = S.AIM
					_call_pocket(_pocket_at(e.position))
					_hint()
				else:
					_shoot()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if state == S.CHARGE:
				state = S.AIM
				power = 0
				_hint()
			elif state == S.ROLL and not theirs:
				if rules.leash():
					Sfx.play("chop", -8, 1.5)
					view.shockwave(rules.sim.cue().pos, 1.3, Data.RED)
					_popup("HEEL!", view.to_screen(rules.sim.cue().pos), Data.RED, 44)
					_hint()
			elif state in [S.AIM, S.CALL] and rules.ball_in_hand:
				state = S.PLACE
				view.set_called(rules.called)
				_hint()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			fine += 0.0022
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			fine -= 0.0022


func _use_hex(i: int) -> void:
	if not state in [S.AIM, S.PLACE, S.CALL]:
		Sfx.play("deny", -6)
		return
	var id := Run.hexes[i]
	if not rules.use_hex(id):
		Sfx.play("deny", -6)
		return
	Run.hexes.remove_at(i)
	Ui.hide_tip()
	Sfx.play("heat", 0)
	_popup(Data.HEXES[id].name, TableView.CENTER, Data.INK, 60)
	if id == "rewind":
		d_score = rules.score
	if id in ["graves", "rewind"]:
		view.build(rules.sim, Run.act())
	if id == "midas":
		Sfx.play("coin")
	if id == "kick":
		view.guide_clear()
		view.hide_cue()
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
	if state in [S.AIM, S.CHARGE] and not main.busy():
		var s := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if s != Vector2.ZERO:
			spin_w.set_spin(spin_w.spin + s * delta * 1.6)
		var up := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		if up != 0.0:
			angle_w.set_lift(angle_w.lift + up * delta * 55.0)
	if angle_w.spin != spin_w.spin:
		angle_w.spin = spin_w.spin
		angle_w.queue_redraw()
	match state:
		S.PLACE:
			var c := rules.sim.cue()
			var p := rules.sim.clamp_inside(view.mouse_on_table(get_viewport().get_mouse_position()))
			if rules.behind_line():
				p.x = minf(p.x, -rules.sim.hx * 0.5 - 0.01)
			c.pos = p
			view.hide_cue()
			view.guide_begin()
			view.ring(p, PoolSim.R * 1.6, 5.0, Data.PAPER if rules.sim.is_free(p, c) else Data.RED)
			view.guide_end()
		S.CALL:
			view.hide_cue()
			view.guide_begin()
			var over := _pocket_at(get_viewport().get_mouse_position())
			if over != view.called:
				view.set_called(over)
				if over >= 0:
					Sfx.play("hover", -10)
			for i in 6:
				if not rules.sim.closed[i]:
					view.ring(rules.sim.pockets[i], rules.sim.pocket_r[i] + 0.1, 5.0, Data.CARD)
			view.guide_end()
		S.AIM, S.CHARGE:
			_aim(delta)
		S.ROLL:
			_roll(delta)
	if strike_t >= 0.0:
		strike_t += delta
		var back := lerpf(0.3 + power * 3.2, 0.0, clampf(strike_t / 0.07, 0, 1))
		view.show_cue(rules.sim.cue().pos, aim, back, spin_w.spin, angle_w.lift)
		if strike_t >= 0.07:
			strike_t = -1.0
			_fire()
	_tick(delta)
	var dark: bool = rules.boss == "lamplighter" and not rules.breaking and not rules.foresight and state in [S.AIM, S.CHARGE, S.PLACE, S.CALL]
	view.set_lamp(TableRules.LAMP if dark else 0.0)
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
		var sd := aim
		power = clampf((press - mp).dot(sd) / 340.0, 0.0, 1.0)
	var dir := _dir()
	if Run.has("moonshine"):
		sway += delta
	view.show_cue(c.pos, dir, 0.3 + power * 3.2, spin_w.spin, angle_w.lift)
	_guide(dir)


func _dir() -> Vector2:
	var a := fine
	if Run.has("moonshine"):
		a += sin(sway * 1.7) * 0.016 + sin(sway * 2.9) * 0.008
	return aim.rotated(a)


func _guide(dir: Vector2) -> void:
	view.guide_begin()
	var reach := 17.0 * float(Data.CUES[Run.cue].aim)
	if Run.has("lens"):
		reach *= 2.0
	if view.lamp > 0.0:
		reach = minf(reach, view.lamp)      # the line mustn't give away what's in the dark
	if angle_w.lift > 3.0:
		_guide_raised(dir, reach * (1.0 - 0.35 * angle_w.lift / 80.0))
	else:
		_guide_level(dir, reach)
	if state == S.CHARGE:
		view.dial(rules.sim.cue().pos, power)
	if rules.foresight:
		_foresight(dir)
	view.guide_end()


func _guide_level(dir: Vector2, reach: float) -> void:
	var sim := rules.sim
	var c := sim.cue()
	var o := c.pos
	var d := dir
	var left := reach
	var first := true
	for hop in 4:
		var h := sim.trace(o, d, c)
		var l := minf(h.t, left)
		view.line(o + d * (PoolSim.R if first else 0.0), o + d * l, 5.0, Data.PAPER, true)
		left -= h.t
		if left <= 0.0:
			break
		o += d * h.t
		if h.kind == "ball":
			_guide_hit(o, d, h.ball, -h.n, reach)
			break
		elif h.kind == "rail":
			d = d.bounce(h.n)
			view.ring(o, PoolSim.R, 3.0, Color(Data.PAPER, 0.5))
		elif h.kind == "portal":
			o = h.to + d * 0.75
		elif h.kind == "pocket":
			view.ring(sim.pockets[h.pocket], sim.pocket_r[h.pocket] * 0.8, 7.0, Data.RED)
			break
		first = false


func _guide_hit(o: Vector2, d: Vector2, b: PoolSim.Ball, n: Vector2, reach: float) -> void:
	## Where the cue ball will be, and where the ball it hits will go.
	var sim := rules.sim
	var bad := b.num == 8 and not rules.live()
	view.ring(o, PoolSim.R, 4.0, Data.RED if bad else Data.PAPER)
	var cut := maxf(d.dot(n), 0.0)
	var ol := clampf(1.5 + 3.6 * cut, 1.0, 5.0) * (2.4 if reach > 20 else 1.0) * (0.75 if Run.cue in ["viper", "sledge"] else 1.0)
	var ht := sim.trace(b.pos, n, b)
	var e := minf(ol, ht.t)
	view.line(b.pos + n * PoolSim.R, b.pos + n * e, 12.0, Data.PAPER)
	view.line(b.pos + n * PoolSim.R, b.pos + n * e, 7.0, Data.INK if bad else Data.RED)
	if ht.kind == "pocket" and ht.t < ol:
		view.ring(sim.pockets[ht.pocket], sim.pocket_r[ht.pocket] * 0.8, 7.0, Data.RED if bad else Data.PAPER)
	var tan := d - n * cut
	if tan.length() > 0.05:
		view.line(o, o + tan.normalized() * tan.length() * 2.2, 3.0, Color(Data.PAPER, 0.6))


func _guide_raised(dir: Vector2, reach: float) -> void:
	## A raised cue bends or lifts the ball, so follow it through the real physics.
	var sim := rules.sim
	var pw := power if state == S.CHARGE and power > 0.03 else last_power
	var key := "%.4f %.3f %s %.1f %s" % [dir.angle(), pw, spin_w.spin, angle_w.lift, sim.cue().pos]
	if key != probe_key:
		probe_key = key
		probe = sim.probe(dir, rules.shot_speed(pw, angle_w.lift), spin_w.spin * rules.spin_scale(), angle_w.lift, reach)
	var pts: Array = probe.pts
	var zs: Array = probe.zs
	var run := PackedVector2Array([pts[0] + dir * PoolSim.R])
	var i := 1
	while i < pts.size():
		if zs[i] > 0.02:
			if run.size() > 1:
				view.path(run, 5.0, Data.PAPER, true)
			# in the air: its shadow on the cloth, and the hop drawn above it
			var a := maxi(i - 1, 0)
			var arc := PackedVector2Array()
			var top := 0.0
			while i < pts.size() and zs[i] > 0.02:
				arc.append(pts[i] - Vector2(0, zs[i]))
				top = maxf(top, zs[i])
				i += 1
			var e := mini(i, pts.size() - 1)
			arc.insert(0, pts[a])
			var landed: bool = i < pts.size() or not (probe.off or probe.ball)
			if landed:
				arc.append(pts[e])
			if top > 0.12:
				view.line(pts[a], pts[e], 10.0, Data.INK)
				view.path(arc, 6.0, Data.PAPER)
				var n: Vector2 = (pts[e] - pts[a]).normalized().orthogonal() * 0.34
				if landed:
					view.line(pts[e] - n, pts[e] + n, 6.0, Data.PAPER)
			else:
				view.line(pts[a], pts[e], 5.0, Data.PAPER)
			run = PackedVector2Array([pts[e]])
			i = e + 1
		else:
			run.append(pts[i])
			i += 1
	if run.size() > 1:
		view.path(run, 5.0, Data.PAPER, true)
	if probe.off:
		view.ring(pts[-1], PoolSim.R * 1.6, 7.0, Data.RED)
		view.line(pts[-1] - Vector2(0.4, 0.4), pts[-1] + Vector2(0.4, 0.4), 8.0, Data.RED)
		view.line(pts[-1] - Vector2(-0.4, 0.4), pts[-1] + Vector2(-0.4, 0.4), 8.0, Data.RED)
	elif probe.pocket >= 0:
		view.ring(sim.pockets[probe.pocket], sim.pocket_r[probe.pocket] * 0.8, 7.0, Data.RED)
	elif probe.ball:
		var d: Vector2 = (pts[-1] - pts[-2]).normalized() if pts.size() > 1 else dir
		_guide_hit(pts[-1], d, probe.ball, probe.n, reach)


func _foresight(dir: Vector2) -> void:
	## Runs a cloned simulation a little each frame and draws where everything goes.
	var pw := power if state == S.CHARGE and power > 0.03 else last_power
	var key := "%.4f %.2f %s %.1f" % [dir.angle(), pw, spin_w.spin, angle_w.lift]
	if key != fs_key:
		fs_key = key
		fs_sim = rules.sim.clone()
		fs_sim.strike(dir, rules.shot_speed(pw, angle_w.lift), spin_w.spin * rules.spin_scale(), angle_w.lift)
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
		var col := Data.PAPER if b.num == 0 else Data.INK
		if not b.active:
			col = Data.RED
		view.path(PackedVector2Array(a), 4.0, Color(col, 0.85))
		if b.active:
			view.ring(a[-1], PoolSim.R, 4.0, col)


func _fire() -> void:
	var d := _dir()
	rules.shoot(d, power, spin_w.spin, angle_w.lift)
	last_power = power
	Sfx.play("strike", lerpf(-10, 2, power), lerpf(0.9, 1.15, power))
	view.shake = power * 0.35
	state = S.ROLL
	_roll_time = 0
	_acc = 0
	l_what.text = "THIS SHOT"
	_fit_shot("0")
	_hint()
	get_tree().create_timer(0.25).timeout.connect(func():
		if is_instance_valid(view) and state not in [S.AIM, S.CHARGE]: view.hide_cue())


func _roll(delta: float) -> void:
	if main.busy():
		return
	var k := 1.0
	_roll_time += delta
	Sfx.roll(rules.sim.max_speed() / 30.0)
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
		if theirs:
			_resolve_theirs()
		else:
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
					Sfx.play("crack", clampf(linear_to_db(v / 45.0), -9, 0))
					view.burst(e.p, Data.PAPER, 8, 5, 0.6, 0.35)
					view.shake = maxf(view.shake, 0.25)
			"rail", "gate", "pillar":
				if v > 1.5:
					Sfx.play("rail", clampf(linear_to_db(v / 24.0), -24, 0), 1.0 if e.t == "rail" else 1.5)
			"land":
				if v > 3.0:
					Sfx.play("clack", clampf(linear_to_db(v / 20.0), -20, -2), 0.6)
					view.burst(e.p, Data.PAPER, 8, 4, 0.7, 0.3)
			"off":
				Sfx.play("scratch", 0)
				Sfx.play("rail", 0, 0.6)
				view.burst(e.p, Data.RED, 30, 7)
				view.shake = 0.8
			"bumper":
				Sfx.play("bumper", -3, 1.0 + randf() * 0.3)
				view.bump_thing(e.at)
				view.burst(e.p, Data.RED, 14, 7)
				view.shake = maxf(view.shake, 0.2)
			"portal":
				Sfx.play("portal", -4)
				view.burst(e.p, Data.PAPER, 14, 5)
			"boom":
				Sfx.play("boom")
				view.burst(e.p, Data.RED, 60, 14, 2.0, 0.9)
				view.shockwave(e.p, e.r, Data.INK)
				view.shake = 1.4
			"twin":
				Sfx.play("glass", -8, 1.5)
				view.burst(e.p, Data.PAPER, 20, 6)
			"zap":
				Sfx.play("zap", -3)
				view.burst(e.to, Data.PAPER, 22, 8)
				view.shockwave(e.to, 1.2, Data.PAPER)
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
					Sfx.play("toll" if not rules.live() else "eight", -2, 1.0, true)
					view.burst(e.p, Data.INK, 60, 11, 1.6, 1.0)
				else:
					view.burst(e.p, Data.RED, 26, 8)
					view.shake = maxf(view.shake, 0.3)
	rules.sim.events.clear()


# --- Acting out the score -----------------------------------------------------------------------

func _resolve() -> void:
	state = S.PLAY
	spin_w.set_spin(Vector2.ZERO)
	angle_w.set_lift(0.0)
	_hint()
	view.hide_cue()
	var r := rules.finish_shot()
	if r.gained > 0:
		await _play_beats(r)
	elif not r.beats.is_empty():
		for b in r.beats:
			_popup(b.text, view.to_screen(b.pos) if b.has("pos") else TableView.CENTER, Data.GREEN)
			Sfx.play("coin", -4)
	for t: String in r.notes:
		_popup(t, TableView.CENTER, Data.GREEN if t == "PARDONED" or ":" in t and not "BLOOD" in t else Data.RED, 54)
		if "SHATTERS" in t:
			Sfx.play("glass")
		await _wait(0.55)
	if r.scratch and not "PARDONED" in r.notes:
		_banner("Off the table" if r.off else "Scratch", Data.RED, 0.6)
		_taunt("bad")
		await _wait(0.9)
	elif r.balls == 0 and r.eight == "":
		_taunt("bad")
	elif r.gained > 0 and r.gained > rules.debt * 0.12:
		_taunt("good")
	if r.refund > 0:
		_popup("+%d STROKE%s" % [r.refund, "S" if r.refund > 1 else ""], TableView.CENTER, Data.GREEN, 54)
		Sfx.play("mult", -4, 1.2)
		await _wait(0.4)
	if r.chopped >= 0:
		Sfx.play("chop")
		view.shake = 1.0
		for b in rules.sim.balls:
			if b.id == r.chopped:
				view.burst(b.pos, Data.INK, 40, 8)
				_popup("CHOP! THE %d IS GONE" % b.num, view.to_screen(b.pos), Data.RED, 54)
		view.sync()
		await _wait(0.8)
	if r.stolen != "":
		Sfx.play("card", 0, 0.8)
		_popup("%s? GONE." % Data.CHARMS[r.stolen].name, TableView.CENTER, Data.RED, 54)
		await _wait(0.7)
	elif r.returned != "":
		Sfx.play("coin")
		_popup("%s, RETURNED" % Data.CHARMS[r.returned].name, TableView.CENTER, Data.GREEN, 54)
		await _wait(0.7)
	match r.eight:
		"golden":
			_banner("8 on the break! +$8", Data.GREEN, 1.2)
			Sfx.play("win", -4, 1.0, true)
			await _wait(1.6)
		"early":
			_banner("TOO SOON", Data.RED, 1.1)
			Sfx.play("toll", 0, 1.0, true)
			view.shake = 1.0
			_popup("The 8 wasn't awake yet." + (" -1 soul." if r.soul_lost else ""), TableView.CENTER + Vector2(0, 170), Data.CARD, 44)
			await _wait(1.9)
		"spoiled":
			_banner("SPOILED", Data.RED, 1.0)
			_popup("You can't scratch on the 8.", TableView.CENTER + Vector2(0, 170), Data.CARD, 44)
			await _wait(1.6)
		"wrong":
			_banner("Wrong pocket", Data.RED, 1.0)
			Sfx.play("toll", 0, 1.0, true)
			view.shake = 1.0
			_popup("Not the one you called. The 8 comes back." + (" -1 soul." if r.soul_lost else ""), TableView.CENTER + Vector2(0, 170), Data.CARD, 44)
			await _wait(1.8)
		"uncalled":
			_banner("Not called", Data.INK, 1.0)
			_popup("You have to name the pocket first. The 8 comes back.", TableView.CENTER + Vector2(0, 170), Data.CARD, 44)
			await _wait(1.8)
	view.set_called(-1)
	_refresh_all()
	if not r.was_live and rules.live() and rules.phase == TableRules.Phase.AIM:
		view.sync()
		Sfx.play("eight", 0, 1, true)
		Sfx.heat(true)
		view.shockwave(rules.sim.eight().pos, 4.0, Data.PAPER)
		_banner("The 8 wakes" if rules.boss != "you" else "One ball left", Data.INK, 1.0)
		await _wait(1.5)
	if r.rerack:
		_banner("Re-rack", Data.GREEN, 0.6)
		Sfx.play("pocket")
		view.sync()
		await _wait(0.9)
	if r.phase_up:
		view.shake = 1.5
		Sfx.play("scratch", 2, 0.8)
		_say(Data.BOSSES.scratch.phase[rules.boss_phase])
		await _wait(2.2)
	await _next()


func _next() -> void:
	## Whatever the table has come to: another shot, their shot, or the end of it.
	match rules.phase:
		TableRules.Phase.AIM:
			if rules.their_turn:
				_their_shot()
				return
			if rules.strokes == 1:
				_popup("LAST STROKE", TableView.CENTER, Data.RED, 64)
				Sfx.play("toll", -10, 1.4)
			if rules.boss in ["shark", "scratch"]:
				Sfx.play("chop", -14, 1.6)
			_to_aim()
		TableRules.Phase.WON:
			Sfx.play("win", 0, 1.0, true)
			view.set_awake(false)
			for i in 6:
				view.burst(rules.sim.pockets[i], [Data.RED, Data.PAPER, Data.INK][i % 3], 50, 13, 1.4, 1.2)
			_banner("Debt paid" if rules.boss != "you" else "Straight in", Data.GREEN, 1.6)
			await _wait(2.2)
			finished.emit(rules.phase)
		TableRules.Phase.ESCAPED:
			Sfx.play("toll", 0, 1.0, true)
			_banner("THE 8 GOT AWAY", Data.RED, 1.8)
			_popup("The debt is paid, but he keeps a soul and the change.", TableView.CENTER + Vector2(0, 170), Data.CARD, 44)
			await _wait(2.6)
			finished.emit(rules.phase)
		TableRules.Phase.LOST:
			Sfx.play("lose", 0, 1.0, true)
			_taunt("bad")
			_banner("OUT OF STROKES" if Run.souls > 0 or rules.strokes <= 0 else "NO SOULS LEFT", Data.RED, 1.8)
			await _wait(2.6)
			finished.emit(rules.phase)


func _their_shot() -> void:
	theirs = true
	var a := rules.their_go()
	var c := rules.sim.cue()
	view.sync()
	_popup("HER SHOT" if rules.boss == "hustler" else "YOUR SHOT, AGAIN", TableView.CENTER, Data.INK, 60)
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		if not main.busy():
			t += get_process_delta_time() / (0.45 if speedup or Save.s.fast else 1.0)
		view.show_cue(c.pos, a.d, 0.3 + sin(minf(t, 0.92) / 0.92 * PI) * 2.2, a.s.limit_length(1.0), a.l)
	rules.strike_theirs(a)
	Sfx.play("strike", -4, 0.85)
	_roll_time = 0
	_acc = 0
	state = S.ROLL
	_hint()
	get_tree().create_timer(0.25).timeout.connect(func():
		if is_instance_valid(view) and state not in [S.AIM, S.CHARGE]: view.hide_cue())


func _resolve_theirs() -> void:
	state = S.PLAY
	_hint()
	view.hide_cue()
	var r := rules.finish_theirs()
	view.sync()
	if r.added > 0:
		Sfx.play("deny", -2)
		_popup("%s  DEBT +%s" % [" AND ".join(r.balls.map(func(n): return "THE %d" % n)), _n(r.added)], TableView.CENTER, Data.RED, 60)
		_refresh_all()
		Ui.punch(l_debt, 1.3)
		await _wait(1.1)
	if r.scratch:
		_popup("HER SCRATCH. BALL IN HAND" if rules.boss == "hustler" else "BALL IN HAND", TableView.CENTER, Data.GREEN, 54)
		await _wait(0.8)
	if r.rerack:
		_banner("Re-rack", Data.GREEN, 0.6)
		Sfx.play("pocket")
		await _wait(0.9)
	await _next()


func _play_beats(r: Dictionary) -> void:
	var pts := 0.0
	var mult := 1.0
	var n: int = r.beats.size()
	var step := clampf(3.4 / n, 0.1, 0.34)
	var i := 0
	var ordered: Array = r.beats.filter(func(b): return not b.has("x")) + r.beats.filter(func(b): return b.has("x"))
	for b: Dictionary in ordered:
		var p := TableView.CENTER
		if b.has("pos"):
			p = view.to_screen(b.pos)
		var pitch := Sfx.step(mini(i, 10))
		if b.has("charm"):
			for c in charm_box.nodes:
				if c[0] == b.charm and is_instance_valid(c[1]):
					Ui.punch(c[1], 1.25)
					p = Vector2(c[1].global_position.x - global_position.x + 48, 800)
		var col := Data.CARD
		if b.has("pts"):
			pts += b.pts
			Sfx.play("tick", -5, pitch, true)
		elif b.has("mult"):
			mult += b.mult
			col = Data.RED
			Sfx.play("mult", -5, Sfx.step(mini(i, 10) - 3), true)
		elif b.has("x"):
			mult *= b.x
			col = Data.INK
			view.shake = maxf(view.shake, 0.4)
			Sfx.play("xmult", -3, 1.0, true)
		elif b.has("cash"):
			col = Data.GREEN
			Sfx.play("coin", -4)
		_fit_shot("%s x %s" % [_n(int(pts)), _fmt(mult)])
		if b.text != "HEAT":
			_popup(b.text, p, col, 44 if b.has("x") else 38)
		i += 1
		await _wait(step)
	_fit_shot("%s x %s" % [_n(r.pts), _fmt(r.mult)])
	Ui.punch(l_shot, 1.3)
	await _wait(0.12)
	var big: bool = r.gained >= rules.debt * 0.4
	_popup("+" + _n(r.gained), TableView.CENTER, Data.RED, 170 if big else 110)
	Sfx.play("slam", 0 if big else -5, 1.0, true)
	view.shake = maxf(view.shake, 1.0 if big else 0.35)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		d_score = v
		l_score.text = _n(int(v)), d_score, float(rules.score), 0.45)
	Ui.punch(l_score, 1.3)
	await _wait(0.75)
	d_score = rules.score


static func _fmt(m: float) -> String:
	return str(int(m)) if absf(m - roundf(m)) < 0.05 or m >= 100 else String.num(m, 1)
