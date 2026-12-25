extends SceneTree
## Plays with synthetic mouse and keyboard events: aim, cancel, place, then a level, a curved and a jumped shot.
## -- [screenshot dir]
var bad := 0

func ck(what: String, ok: bool, info = "") -> void:
	print("PASS " if ok else "FAIL ", what, "  ", info)
	if not ok: bad += 1

func ev(pos: Vector2, btn := 0, pressed := false) -> void:
	Input.warp_mouse(pos)
	await create_timer(0.12).timeout
	if btn:
		var e := InputEventMouseButton.new()
		e.button_index = btn; e.pressed = pressed; e.position = pos; e.global_position = pos
		Input.parse_input_event(e)
		await create_timer(0.12).timeout

func hold(k: Key, secs: float) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = p
		Input.parse_input_event(e)
		if p: await create_timer(secs).timeout
	await process_frame

func shot(name: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a:
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], name])

func _initialize() -> void:
	await process_frame
	var S := root.get_node("Save"); S.enabled = false; S.s.seen_help = true
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.2).timeout
	root.get_node("Run").start("house", 0, 3)
	m.play_table({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"})
	await create_timer(4.0).timeout
	var t: Control = m.current
	ck("ready to aim", t.state == 2)
	var tgt: Vector2 = t.view.to_screen(Vector2(5.4, 0))
	await ev(tgt)
	ck("aims at the mouse", t.aim.distance_to(Vector2.RIGHT) < 0.01, t.aim)
	await ev(tgt, 1, true)
	await ev(tgt - Vector2(150, 0)); ck("pulls back", t.state == 3 and t.power > 0.3, t.power)
	await ev(tgt - Vector2(150, 0), 2, true); ck("right-click cancels", t.state == 2)
	await ev(tgt - Vector2(150, 0), 1, false)
	await ev(tgt, 2, true); ck("right-click picks up the cue ball", t.state == 1)
	var spot: Vector2 = t.view.to_screen(Vector2(-8, 2))
	await ev(spot); await ev(spot, 1, true); await ev(spot, 1, false)
	ck("places it", t.state == 2 and t.rules.sim.cue().pos.distance_to(Vector2(-8, 2)) < 0.05, t.rules.sim.cue().pos)
	await ev(tgt); await ev(tgt, 1, true); await ev(tgt - Vector2(300, -45)); await ev(tgt - Vector2(300, -45), 1, false)
	ck("shoots", t.state == 4)
	await create_timer(0.5).timeout
	ck("cue is put away", not t.view.cue_visible)
	await shot("live_roll")
	while t.state != 2 and t.state != 1: await process_frame
	t.state = 2
	# an open lane, one blocker, and a target behind it
	var s: Object = t.rules.sim
	for b in s.balls: b.active = b.num in [0, 1, 8, 9]
	s.cue().pos = Vector2(-7, 0)
	for b in s.balls:
		b.vel = Vector2.ZERO
		if b.num == 1: b.pos = Vector2(-3.2, 0)
		if b.num == 9: b.pos = Vector2(4, 0.2)
		if b.num == 8: b.pos = Vector2(9, 5)
	t.view.sync()
	await hold(KEY_E, 1.0)
	ck("E raises the cue", t.angle_w.lift > 40 and t.angle_w.lift < 70, t.angle_w.lift)
	tgt = t.view.to_screen(Vector2(4, 0))
	await ev(tgt); await ev(tgt, 1, true); await ev(tgt - Vector2(290, 0))
	await create_timer(0.2).timeout
	await shot("live_jump_aim")
	var want: Dictionary = t.probe
	ck("preview clears the blocker", want.ball == null or want.ball.num != 1)
	await ev(tgt - Vector2(290, 0), 1, false)
	var top := 0.0
	var free := true
	while t.state == 4:
		top = maxf(top, s.cue().z)
		for b in s.balls:
			if b.num == 1 and b.vel.length() > 0.01 and s.cue().pos.x < -2: free = false
		await process_frame
	ck("cue ball left the cloth and cleared it", top > 0.6 and free, top)
	ck("cue goes back to level", t.angle_w.lift == 0.0)
	while t.state != 2 and t.state != 1: await process_frame
	t.state = 2
	await hold(KEY_E, 0.6); await hold(KEY_Q, 0.2); await hold(KEY_A, 0.4)
	ck("Q lowers it, A adds left spin", t.angle_w.lift > 12 and t.angle_w.lift < 33 and t.spin_w.spin.x < -0.3, [t.angle_w.lift, t.spin_w.spin])
	for b in s.balls: b.active = b.num in [0, 1, 8]
	s.cue().pos = Vector2(-7, -3)
	tgt = t.view.to_screen(Vector2(4, -3))
	await ev(tgt); await ev(tgt, 1, true); await ev(tgt - Vector2(200, 0))
	await create_timer(0.2).timeout
	await shot("live_curve_aim")
	var end: Vector2 = t.probe.pts[-1]
	ck("preview bends", absf(end.y + 3) > 0.4, end)
	await ev(tgt - Vector2(200, 0), 1, false)
	var near := 99.0
	while t.state == 4:
		near = minf(near, s.cue().pos.distance_to(end))
		await process_frame
	ck("the ball follows the preview", near < 0.5, near)
	var w: Control = t.angle_w
	while t.state != 2 and t.state != 1: await process_frame
	var from: Vector2 = w.global_position + Vector2(140, 114)
	await ev(from); await ev(from, 1, true); await ev(w.global_position + Vector2(100, 60)); 
	var mv := InputEventMouseMotion.new(); mv.position = w.global_position + Vector2(100, 60); mv.global_position = mv.position; mv.button_mask = 1
	Input.parse_input_event(mv); await create_timer(0.1).timeout
	await ev(mv.position, 1, false)
	ck("dragging the little cue raises it", absf(t.angle_w.lift - 45) < 6, t.angle_w.lift)
	# The keys move the dot in small steps, which must add up at any frame rate.
	t.spin_w.set_spin(Vector2.ZERO)
	for i in 60: t.spin_w.set_spin(t.spin_w.spin + Vector2(-1, 0) / 144.0 * 1.6)
	ck("spin keys work at 144 fps", t.spin_w.spin.x < -0.6, t.spin_w.spin)
	print("FAILS ", bad)
	quit(bad)
