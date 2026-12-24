extends SceneTree
## Walks every screen and saves screenshots: godot --path . -s tools/tour.gd -- <out dir>
var out: String
var n := 0
var m: Node

func snap(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("%s/t%02d_%s.png" % [out, n, name])
	n += 1

func settle(t := 1.4) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	await process_frame
	var R := root.get_node("Run")
	var S := root.get_node("Save")
	S.enabled = false
	S.s.seen_help = true
	S.s.unlocked = ["house", "viper", "bone"]
	S.s.stake = 1
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await settle(2.0); await snap("title")
	m.choose_cue(); await settle(1.8); await snap("cues")
	m.start_run("house", 0); await settle(1.8); await snap("doors")
	for c in ["cat", "tail", "crown", "hothand", "wire"]: R.add_charm(c)
	for h in ["foresight", "midas", "rewind"]: R.add_hex(h)
	for i in 8: R.rack[i].kind = R.roll_kind()
	R.cash = 30
	m.play_table({"boss": "", "layout": "pinball", "mod": "rich", "reward": "ball"})
	await settle(3.0); await snap("table_break")
	var t: Control = m.current
	t.rules.debt = 999999
	t.rules.shoot(Vector2(1, 0.02), 1.0, Vector2.ZERO)
	t.state = 4
	await settle(0.45); await snap("table_roll")
	while t.state != 2:
		await settle(0.2)
		if t.state == 1: t.state = 2
	Input.warp_mouse(t.view.to_screen(t.rules.sim.balls[5].pos))
	t.rules.foresight = true
	await settle(1.5); await snap("table_aim")
	t.rules.foresight = false
	# guaranteed pot: put a ball on the lip
	var s: Object = t.rules.sim
	for b in s.balls:
		if b.num != 0 and b.num != 8 and b.active:
			b.pos = Vector2(11.2, 5.2); s.cue().pos = Vector2(5, -1); break
	t.rules.shoot(Vector2(6.0, 6.0), 0.5, Vector2.ZERO); t.state = 4
	while t.state == 4: await process_frame
	await settle(0.7); await snap("table_score")
	while t.state != 2:
		await settle(0.2)
		if t.state == 1: t.state = 2
	t.rules.debt = 4000; t.rules.score = 5000; t.d_score = 5000; t._refresh_all(); t._banner("THE 8 WAKES", Color("e2ae4a"))
	await settle(0.5); await snap("table_awake")
	var pay := {"base": 9, "strokes": 4, "over": 3}
	R.floor_i = 1
	m.go(func(): return load("res://scripts/screens/reward.gd").new(m, pay, t.rules, true, {"boss": "shark", "reward": "charm"})); await settle(2.8); await snap("reward")
	m.go(func(): return load("res://scripts/screens/bar.gd").new(m)); await settle(2.6); await snap("bar")
	m.pick_ball("Which ball becomes Gold?", "gold", func(_i): pass); await settle(0.6); await snap("rack"); m.close_overlay()
	m.go(func(): return load("res://scripts/screens/event.gd").new(m, "stranger")); await settle(1.8); await snap("event")
	R.floor_i = 5
	m.doors([{"boss": "butcher", "layout": "classic", "mod": "none", "reward": "charm"}]); await settle(1.8); await snap("boss_door")
	R.floor_i = 8
	m.play_table({"boss": "scratch", "layout": "classic", "mod": "none", "reward": "charm"}); await settle(2.8); await snap("boss_table")
	m.show_help(); await settle(0.4); await snap("help")
	m.show_pause(); await settle(0.4); await snap("pause"); m.close_overlay()
	R.new_unlocks.assign(["bone"])
	m.ending(true); await settle(2.2); await snap("win")
	quit()
