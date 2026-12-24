extends SceneTree
## Moves and sells charms with synthetic mouse and keyboard events, between tables and at one.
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
	await charms_test(m)
	print("FAILS ", bad)
	quit(bad)

func charms_test(m: Node) -> void:
	var R := root.get_node("Run")
	R.start("house", 0, 9); R.floor_i = 3
	for c in ["rabbit", "crown", "mirror", "tips"]: R.add_charm(c)
	var order := func() -> Array: return R.charms.map(func(c): return c.id)
	m.doors(); await create_timer(1.6).timeout
	var row: Control
	for c in m.current.get_children():
		if c.get_script() and c.get_script().get_global_name() == "RunBar": row = c.charms
	var at := func(i: int) -> Vector2: return row.nodes[i][1].get_global_rect().get_center()
	var slip := func() -> Control:
		for c in m.current.get_children():
			if c.has_method("_sell") and not c.is_queued_for_deletion(): return c
		return null
	var cash: int = R.cash
	await ev(at.call(0)); await shot("charm_tip")
	await ev(at.call(0), 2, true); await ev(at.call(0), 2, false)
	ck("right-click sells nothing, it asks", R.charms.size() == 4 and slip.call() != null)
	await shot("charm_sell")
	await ev(Vector2(960, 800), 1, true); await ev(Vector2(960, 800), 1, false)
	ck("clicking away keeps it", R.charms.size() == 4 and slip.call() == null and R.cash == cash)
	await ev(at.call(3), 1, true); await ev(at.call(3), 1, false); ck("a click opens it too", slip.call() != null)
	await hold(KEY_ESCAPE, 0.05); ck("Esc keeps it, without opening the menu", slip.call() == null and m.overlay == null and R.charms.size() == 4)
	var a: Vector2 = at.call(3); var b: Vector2 = at.call(0)
	await ev(a, 1, true); await ev(a.lerp(b, 0.5)); await ev(b); await shot("charm_drag"); await ev(b, 1, false)
	ck("dragging moves it", order.call() == ["tips", "rabbit", "crown", "mirror"], order.call())
	ck("a drag doesn't open the sell menu", slip.call() == null)
	a = at.call(0); b = at.call(2); await ev(a, 1, true); await ev(b); await ev(b, 2, true); await ev(b, 2, false); await ev(b, 1, false)
	ck("right-click while dragging puts it back", order.call() == ["tips", "rabbit", "crown", "mirror"] and slip.call() == null, order.call())
	ck("mirror copies its new neighbour", R.charm_ids() == ["tips", "rabbit", "crown", "crown"], R.charm_ids())
	await ev(at.call(0), 1, true); await ev(at.call(0), 1, false)
	var s: Control = slip.call(); var btn: Control = s.find_children("*", "BaseButton", true, false)[1]
	var p := btn.get_global_rect().get_center(); await ev(p, 1, true); await ev(p, 1, false)
	ck("Sell sells that one", order.call() == ["rabbit", "crown", "mirror"] and R.cash > cash and slip.call() == null, order.call())
	m._sit_down({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"}); await create_timer(4.0).timeout
	var t: Control = m.current; var row2: Control = t.charm_box; var strokes: int = t.rules.strokes
	at = func(i: int) -> Vector2: return row2.nodes[i][1].get_global_rect().get_center()
	a = at.call(0); b = at.call(1); await ev(a); await ev(a, 1, true); await ev(b + Vector2(10, 0)); await shot("charm_table"); R.changed.emit(); await ev(b + Vector2(10, 0), 1, false)
	ck("moves at the table, even if something changes mid-drag", order.call() == ["crown", "rabbit", "mirror"] and row2.nodes.map(func(n): return n[0]) == order.call(), order.call())
	await ev(at.call(0), 1, true); await ev(at.call(0), 1, false)
	ck("a click there neither sells nor shoots", R.charms.size() == 3 and t.state in [1, 2] and t.rules.strokes == strokes)
