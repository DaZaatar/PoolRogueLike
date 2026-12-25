extends SceneTree
## Plays whole runs through the real screens, clicking the real buttons. Headless:
## godot --headless --path . -s tools/e2e.gd -- runs=5
## rig=long wins every table at once with that cue, to check the way out. Add `whole` to have the night
## remembered already, or `stay` to turn down the stairs and keep going to circle 21.
var m: Node
var R: Node

func buttons(n: Node, out: Array = []) -> Array:
	if n is BaseButton and n.is_visible_in_tree() and not n.disabled and not n.is_queued_for_deletion():
		out.append(n)
	for c in n.get_children(): buttons(c, out)
	return out

func _initialize() -> void:
	await process_frame
	R = root.get_node("Run")
	var S := root.get_node("Save")
	S.enabled = false
	S.s.merge({"bosses": {}, "endings": [], "heard": [], "last_run": "none"}, true)
	S.s.seen_help = true
	S.s.fast = true
	S.s.unlocked = root.get_node("Data").CUES.keys()
	S.s.stake = 2
	var runs := 5
	var rig := ""
	var stay := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("runs="): runs = int(a.substr(5))
		if a == "stay": stay = true
		if a == "whole":
			for q: Array in load("res://scripts/story.gd").NIGHT: S.s.bosses[q[0]] = {"met": 2, "beat": 2, "lost": 0, "last": "won", "said": "a"}
		if a.begins_with("rig="): rig = a.substr(4)
	Engine.time_scale = 12.0
	Engine.max_fps = 0
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	var ends := 0
	var hist := {}
	var talks := {}
	var stuck := 0
	var last := ""
	while ends < runs:
		await process_frame
		if m._busy or m.current == null: continue
		var cur: Control = m.current
		var name: String = cur.get_script().get_global_name()
		if name == "TalkScreen": talks[cur.who] = talks.get(cur.who, 0) + 1 if name != last else talks.get(cur.who, 0)
		if name != last:
			hist[name] = hist.get(name, 0) + 1
			if rig != "": print("at ", name, " circle ", R.floor_i + 1, " ", Time.get_ticks_msec() / 1000, "s")
			last = name
			stuck = 0
		stuck += 1
		if stuck > 60000:
			print("STUCK in ", name, " state ", cur.get("state")); quit(1); return
		if name == "TableScreen" and m.overlay == null:
			if rig != "" and cur.state in [1, 2, 6]:
				cur.state = 5
				cur.rules.score = cur.rules.debt
				cur.rules.phase = 2
				cur.finished.emit(2)
				await process_frame
				continue
			if cur.state == 1:
				cur.rules.place_cue(cur.rules.sim.find_free(Vector2(-8 if cur.rules.behind_line() else -3, 0), cur.rules.sim.cue()))
				cur._aim_or_call()
			elif cur.state == 6:
				cur._call_pocket(cur.rules.sim.closed.find(false))
			elif cur.state == 2:
				if randf() < 0.3 and R.hexes.size() > 0:
					cur._use_hex(randi() % R.hexes.size())
					continue
				var a: Array = load("res://tools/bot_aim.gd").think(cur.rules, 0.003)
				cur.angle_w.set_lift([0.0, 0.0, 25.0, 50.0][randi() % 4]); cur.spin_w.set_spin(Vector2(randf_range(-1, 1), 0) if randf() < 0.3 else Vector2.ZERO)
				cur.aim = a[0]; cur.fine = 0.0; cur.power = a[1]
				cur._shoot()
			continue
		if rig != "" and name == "CueScreen":
			m.start_run(rig, 0)
			await process_frame
			continue
		if name == "EndScreen" and not buttons(cur).any(func(b): return b is Button and b.text.to_upper() == "THE TALLY"):
			ends += 1
			print("END won=%s floor=%d charms=%s best=%d" % [cur.won, R.floor_i, R.charms.map(func(c): return c.id), R.stats.best_shot])
		var bs := buttons(m.overlay if m.overlay else cur)
		bs = bs.filter(func(b): return not (b is Button and b.text in ["QUIT", "MENU", "TITLE", "BACK", "SETTINGS", "HOW TO PLAY", "THAT NIGHT"]))
		if bs.is_empty(): continue
		var fork := bs.filter(func(b): return b is Button and b.text.to_upper() == ("STAY AND PLAY" if stay else "UP THE STAIRS"))
		if fork: bs = fork
		if R.floor_i > 20: print("DEEP ENOUGH endless=", R.endless); quit(); return
		var b: BaseButton = bs[randi() % bs.size()]
		b.pressed.emit()
	print("screens ", hist, " talks ", talks, " endings ", S.s.endings, " remembered ", load("res://scripts/story.gd").remembered())
	quit()
