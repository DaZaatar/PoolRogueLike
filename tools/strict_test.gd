extends SceneTree
## Strict rules with synthetic mouse events: the toggle, placing behind the line, calling a pocket.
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
	var S := root.get_node("Save"); var R := root.get_node("Run"); S.enabled = false; S.s.seen_help = true; S.s.stake = 4; S.s.strict = false
	S.s.unlocked = root.get_node("Data").CUES.keys()
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.2).timeout
	m.choose_cue(); await create_timer(1.6).timeout
	var tog: Button
	for b in m.current.find_children("*", "Button", true, false):
		if b.text.begins_with("STRICT"): tog = b
	var p := tog.get_global_rect().get_center()
	await ev(p, 1, true); await ev(p, 1, false)
	ck("the toggle turns on", S.s.strict and tog.text.ends_with("ON"), tog.text)
	await shot("strict_cues")
	m.start_run("house", 0); await create_timer(1.6).timeout
	ck("the run takes it", R.strict)
	m.play_table({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"}); await create_timer(4.0).timeout
	var t: Control = m.current; var s: Object = t.rules.sim; var at := func(q: Vector2) -> Vector2: return t.view.to_screen(q)
	# as if just scratched, with the debt paid
	t.rules.breaking = false; t.rules.ball_in_hand = true; t.rules.kitchen = true
	t.rules.score = t.rules.debt; t.d_score = t.rules.score
	for b in s.balls: b.active = b.num in [0, 8]
	s.eight().pos = Vector2(8, -3)
	t._to_aim()
	await ev(at.call(Vector2(4, 2))); await create_timer(0.1).timeout
	ck("the cue ball stays behind the line", t.state == 1 and s.cue().pos.x < -6.0, s.cue().pos); await shot("strict_place")
	await ev(at.call(Vector2(-8, 2)), 1, true); await ev(at.call(Vector2(-8, 2)), 1, false)
	ck("then it asks for a pocket", t.state == 6, t.state)
	await ev(at.call(Vector2(3, 0)), 1, true); await ev(at.call(Vector2(3, 0)), 1, false); ck("clicking the cloth calls nothing", t.state == 6 and t.rules.called == -1)
	await ev(at.call(s.pockets[2])); await shot("strict_call")
	await ev(at.call(s.pockets[2]), 1, true); await ev(at.call(s.pockets[2]), 1, false)
	ck("clicking a pocket calls it", t.state == 2 and t.rules.called == 2 and t.view.called == 2, t.rules.called)
	await ev(at.call(s.pockets[5]), 1, true); await ev(at.call(s.pockets[5]), 1, false)
	ck("clicking another changes it, without shooting", t.state == 2 and t.rules.called == 5, t.rules.called)
	await ev(at.call(s.pockets[2]), 1, true); await ev(at.call(s.pockets[2]), 1, false); await ev(at.call(s.eight().pos)); await shot("strict_aim")
	# straight in from close by
	s.cue().pos = Vector2(9, -4); s.eight().pos = Vector2(10.6, -4.9); s.cue().pos = s.eight().pos - (s.pockets[2] - s.eight().pos).normalized() * 3.0
	var tgt: Vector2 = at.call(s.eight().pos); var d: Vector2 = (s.pockets[2] - s.eight().pos).normalized()
	await ev(tgt); await ev(tgt, 1, true); await ev(tgt - d * 110); await ev(tgt - d * 110, 1, false)
	for i in 600:
		if t.rules.phase == 2: break
		await process_frame
	ck("sinking it there wins", t.rules.phase == 2, t.rules.phase)
	print("FAILS ", bad)
	quit(bad)
