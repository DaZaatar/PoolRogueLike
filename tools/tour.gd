extends SceneTree
## Walks every screen and saves screenshots. Parts are independent, so they can run side by side:
## godot --path . -s tools/tour.gd -- <out dir> [menus|table|bosses|story]
var out: String
var m: Node
var R: Node

func snap(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])

func settle(t := 1.2) -> void:
	await create_timer(t).timeout

func aiming(t: Control) -> void:
	while t.state != 2:
		await process_frame
		if t.state == 1: t.state = 2

func script(p: String) -> Object:
	return load("res://scripts/screens/%s.gd" % p)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var part: String = a[1] if a.size() > 1 else ""
	await process_frame
	R = root.get_node("Run")
	var S := root.get_node("Save")
	S.enabled = false
	S.s.seen_help = true
	S.s.unlocked = ["house", "viper", "bone"]
	S.s.stake = 1
	S.s.runs = 4
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await settle(1.5)
	if part in ["", "menus"]: await snap("title")
	R.start("house", 0, 5)
	for c in ["cat", "tail", "crown", "hothand", "wire"]: R.add_charm(c)
	for h in ["foresight", "midas", "rewind"]: R.add_hex(h)
	var ks: Array = root.get_node("Data").KINDS.keys()
	for i in 12: R.rack[i].kind = ks[i + 1]
	R.cash = 30
	if part in ["", "menus"]: await menus()
	if part in ["", "table"]: await table()
	if part in ["", "bosses"]: await bosses()
	if part in ["", "story"]: await story()
	quit()

func menus() -> void:
	m.choose_cue(); await settle(1.6); await snap("cues")
	R.floor_i = 3
	m.doors([{"boss": "", "layout": "portals", "mod": "none", "reward": "charm"}, {"boss": "", "layout": "crooked", "mod": "cursed", "reward": "charm"}, {"boss": "", "layout": "tar", "mod": "short", "reward": "ball"}])
	await settle(1.6); await snap("doors")
	var pay := {"base": 9, "strokes": 4, "over": 3}
	m.go(func(): return script("reward").new(m, pay, null, true, {"boss": "shark", "reward": "charm"})); await settle(2.2); await snap("reward")
	m.go(func(): return script("bar").new(m)); await settle(2.4); await snap("bar")
	m.pick_ball("Which ball becomes Gold?", "gold", func(_i): pass); await settle(0.4); await snap("rack"); m.close_overlay()
	m.go(func(): return script("event").new(m, "stranger")); await settle(1.6); await snap("event")
	m.show_help(); await settle(0.4); await snap("help")
	m.show_pause(); await settle(0.4); await snap("pause"); m.close_overlay()
	m.go(func(): return script("misc").new(m, "The debt still stands.", "He pockets one of your souls and racks them again. You have [b]2[/b] left.", "Again", func(): pass)); await settle(1.4); await snap("notice")
	R.new_unlocks.assign(["bone"])
	m.ending(true); await settle(2.0); await snap("win")

func table() -> void:
	m.play_table({"boss": "", "layout": "pinball", "mod": "rich", "reward": "ball"})
	await settle(1.6); await snap("table_intro")
	var t: Control = m.current
	await aiming(t)
	t.rules.debt = 999999
	t.rules.shoot(Vector2(1, 0.02), 1.0, Vector2.ZERO)
	t.state = 4
	await settle(0.45); await snap("table_roll")
	await aiming(t)
	Input.warp_mouse(t.view.to_screen(t.rules.sim.balls[5].pos))
	t.rules.foresight = true
	await settle(1.2); await snap("table_foresight")
	Input.warp_mouse(Vector2(650, 960)); await settle(0.4); await snap("tip_charm")
	Input.warp_mouse(Vector2(1800, 960)); await settle(0.4); await snap("tip_angle")
	t.rules.foresight = false
	var s: Object = t.rules.sim
	s.things.clear(); t.view.rebuild_things()
	s.cue().pos = Vector2(-7.4, 2.9)
	var spots := [Vector2(-1.2, 0.03), Vector2(8.86, -4.35), Vector2(3.1, 3.7), Vector2(-4.4, -3.6), Vector2(6.6, 1.9), Vector2(10.4, 3.2), Vector2(-9.8, -2.6), Vector2(-3.2, 4.6), Vector2(3.6, -2.9), Vector2(1.6, -4.4), Vector2(0.4, 2.4), Vector2(9.6, 0.2), Vector2(-6.6, -5), Vector2(5.8, -0.8), Vector2(-1.8, -2.4)]
	for i in range(1, s.balls.size()):
		s.balls[i].active = i <= spots.size()
		if s.balls[i].active: s.balls[i].pos = spots[i - 1]
	t.last_power = 0.72
	t.spin_w.set_spin(Vector2(-0.62, 0)); t.angle_w.set_lift(35)
	Input.warp_mouse(t.view.to_screen(s.cue().pos + Vector2.from_angle(-0.196) * 6))
	await settle(0.5); await snap("table_curve")
	t.spin_w.set_spin(Vector2.ZERO); t.angle_w.set_lift(55)
	s.balls[1].pos = Vector2(-3.4, 1.05)
	t.last_power = 0.8
	Input.warp_mouse(t.view.to_screen(Vector2(8.2, -4.05)))
	await settle(0.5); await snap("table_jump")
	t.angle_w.set_lift(0)
	for b in s.balls:
		if b.num != 0 and b.num != 8 and b.active:
			b.pos = Vector2(11.2, 5.2); s.cue().pos = Vector2(5, -1); break
	t.rules.shoot(Vector2(6.0, 6.0), 0.5, Vector2.ZERO); t.state = 4
	while t.state == 4: await process_frame
	await settle(0.7); await snap("table_score")
	await aiming(t)
	t.rules.debt = 4000; t.rules.score = 5000; t.d_score = 5000; t._refresh_all(); t._banner("The 8 wakes", Color("1c1916"))
	await settle(0.4); await snap("table_awake")

func bosses() -> void:
	R.floor_i = 5
	m.doors([{"boss": "butcher", "layout": "classic", "mod": "none", "reward": "charm"}]); await settle(1.6); await snap("boss_door")
	for b: Array in [["shark", 2], ["widow", 2], ["drunk", 5], ["banker", 5], ["scratch", 8]]:
		R.floor_i = b[1]
		m.play_table({"boss": b[0], "layout": "classic", "mod": "none", "reward": "charm"})
		await settle(2.0)
		m.current._to_aim(); await settle(0.3); await snap("boss_" + b[0])
	for l in ["ice", "tar", "portals", "mill", "well", "crooked", "pillars", "coffin"]:
		R.floor_i = 3
		m.play_table({"boss": "", "layout": l, "mod": "none", "reward": "charm"})
		await settle(1.0); m.current._to_aim(); m.current.banner.modulate.a = 0; m.current.banner.visible = false; await settle(0.3); await snap("lay_" + l)

func talk(id: String, d: Dictionary, name: String, pick := "") -> void:
	m.go(func(): return script("talk").new(m, id, d, "Play", func(): pass))
	await settle(1.2)
	var t: Control = m.current
	while true:
		await process_frame
		if t.typing: t._finish_line()
		elif t.i < t.lines.size() - 1: t.advance()
		elif not t.ask.is_empty() and pick: await snap(name + "_ask"); t._answer(pick)
		else: break
	await settle(0.4); await snap(name)

func story() -> void:
	var St = load("res://scripts/story.gd")
	var Sv := root.get_node("Save")
	await talk("shark", St.meeting("shark"), "talk_shark", "a")
	R.tries = 0; St.lost_to("shark")
	await talk("butcher", {"lines": St.BOSS.butcher.win[1], "gives": St.BOSS.butcher.gives[1]}, "talk_butcher")
	await talk("widow", {"lines": St.BOSS.widow.win[1], "gives": St.BOSS.widow.gives[1]}, "talk_widow")
	for id in ["shark", "widow", "drunk", "drunk", "butcher", "scratch"]: St.beat(id)
	await talk("scratch", St.meeting("scratch"), "talk_scratch")
	R.floor_i = 2; m.doors([{"boss": "shark", "layout": "classic", "mod": "none", "reward": "charm"}]); await settle(1.6); await snap("door_tally")
	Sv.s.heard = [0, 1, 2, 3, 4, 5]; m.go(func(): return script("bar").new(m)); await settle(2.4); await snap("bar_line")
	m.go(func(): return script("misc").new(m, "The debt still stands.", "\"%s\"\n\nYou have [b]2[/b] left." % St.BOSS.drunk.beat, "Again", func(): pass, "drunk")); await settle(1.4); await snap("retry")
	for c in ["house", "long", "viper", "sledge", "bone"]:
		R.cue = c; m.ending(true); await settle(6.0); await snap("end_" + c)
	m.current._tally(); await settle(0.4); await snap("end_tally")
	m.ending(false, "widow"); await settle(1.6); await snap("end_lost")
	Sv.s.endings = ["house", "viper", "bone"]
	m.night(); await settle(1.2); await snap("night")
	for id in St.ORDER: St.beat(id); St.beat(id)
	m.night(); await settle(1.2); await snap("night_full")
	Sv.s.endings = []; m.title(); await settle(1.4); await snap("title_story")
