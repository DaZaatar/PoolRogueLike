extends SceneTree
## Checks the cue-ball physics: straight, curve, jump, leaving the table, obstacles, preview.
## godot --headless --path . -s tools/sim_test.gd
var fails := 0

func ok(name: String, cond: bool, info := "") -> void:
	if not cond: fails += 1
	print("%s  %s  %s" % ["ok  " if cond else "FAIL", name, info])

func table(others: Array, things: Array = []) -> Object:
	var s: Object = load("res://scripts/pool_sim.gd").new()
	s.setup(12.0, 6.0)
	s.add_ball(0, "plain", Vector2(-7.4, 0))
	var n := 1
	for p: Vector2 in others:
		s.add_ball(n, "plain", p); n += 1
	s.things.assign(things)
	return s

func roll(s: Object) -> Array:
	var top := 0.0
	var i := 0
	while s.moving and i < 6000:
		s.advance(1 / 120.0); top = maxf(top, s.cue().z); i += 1
	return [top, i]

func _initialize() -> void:
	await process_frame
	var X := Vector2.RIGHT
	var s := table([Vector2(0, 0), Vector2(6, 0)])
	s.strike(X, 26.0, Vector2.ZERO); roll(s)
	ok("level cue hits the blocker", s.first_contact == 1 and not s.hopped and s.bend == 0.0)
	for sg in [-1.0, 1.0]:
		s = table([]); s.strike(X, 26.0, Vector2(sg * 0.62, 0), 35.0)
		while s.moving and s.cue().rails == 0: s.advance(1 / 120.0)
		ok("raised cue + side %+.0f bends that way" % sg, signf(s.cue().pos.y) == sg and s.bend > 0.5 and not s.hopped, "bend %.2f" % s.bend)
	s = table([]); s.strike(X, 26.0, Vector2(0.62, 0), 0.0)
	while s.moving and s.cue().rails == 0: s.advance(1 / 120.0)
	ok("level cue with side stays straight", absf(s.cue().pos.y) < 0.01)
	s = table([Vector2(-4.8, 0), Vector2(6, 0)]); s.strike(X, 27.0, Vector2.ZERO, 55.0)
	var r := roll(s)
	ok("jump clears the blocker and hits the far ball", s.first_contact == 2 and s.hopped and s.cue().active, "top %.2f" % r[0])
	s = table([Vector2(-5.4, 0), Vector2(6, 0)]); s.strike(X, 12.0, Vector2.ZERO, 55.0); roll(s)
	ok("a soft jump does not clear it", s.first_contact == 1 and not s.hopped)
	s = table([]); s.cue().pos = Vector2(5, 1); s.strike(X, 40.0, Vector2.ZERO, 70.0); roll(s)
	ok("too much jump leaves the table", s.off_table and not s.cue().active and s.pots.is_empty())
	s = table([Vector2(6, 0)], [{"t": "pillar", "p": Vector2(-4, 0), "r": 0.75}]); s.strike(X, 30.0, Vector2.ZERO, 60.0); roll(s)
	ok("a jump does not clear a pillar", s.first_contact < 0)
	s = table([Vector2(6, 0)], [{"t": "web", "p": Vector2(-4.6, 0), "r": 1.2}]); s.strike(X, 30.0, Vector2.ZERO, 55.0); roll(s)
	ok("a jump clears a web", s.first_contact == 1 and s.hopped)
	# preview agrees with the shot
	var bad := 0; var hits := 0
	seed(5)
	for k in 60:
		var o := []
		for q in 9: o.append(Vector2(randf_range(-4, 11), randf_range(-5, 5)))
		var d := Vector2.from_angle(randf_range(-0.6, 0.6)); var sp := randf_range(12, 40); var spin := Vector2(randf_range(-1, 1), randf_range(-1, 1)); var li := randf_range(0, 75)
		s = table(o); var p: Dictionary = s.probe(d, sp, spin, li, 200.0)
		s.strike(d, sp, spin, li)
		while s.moving and s.first_contact < 0 and s.time < 1.7: s.advance(1 / 240.0)
		if s.first_contact >= 0: hits += 1
		if (p.ball.id if p.ball else -1) != s.first_contact: bad += 1
	ok("preview finds the ball the shot hits", bad <= 2, "%d of 60 differ, %d contacts" % [bad, hits])
	# nothing explodes or runs forever, energy stays sane
	var worst := 0; var nan := false
	for k in 80:
		var o := []
		for q in 12: o.append(Vector2(randf_range(-4, 11), randf_range(-5, 5)))
		s = table(o); s.strike(Vector2.from_angle(randf_range(0, TAU)), randf_range(5, 62), Vector2(randf_range(-1, 1), randf_range(-1, 1)), randf_range(0, 80))
		worst = maxi(worst, roll(s)[1])
		for b in s.balls: if is_nan(b.pos.x) or b.z != 0.0 or (b.active and (absf(b.pos.x) > 13.7 or absf(b.pos.y) > 7.8)): nan = true
	ok("80 wild shots all settle on the table", worst < 6000 and not nan, "longest %.1fs" % (worst / 120.0))
	# charms that once ended tables on the break
	var R := root.get_node("Run"); root.get_node("Save").enabled = false
	R.start("house", 0, 1); R.add_charm("wire"); R.cash = 80
	ok("Devil's Tail stops at +8", R.tail_mult() == 8); R.cash = 19; ok("and counts $4 at a time", R.tail_mult() == 4)
	var tr: RefCounted = load("res://scripts/table_rules.gd").new()
	tr.setup({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"})
	ok("Live Wire sleeps on the break", not tr.sim.static_charm)
	tr.shoot(X, 0.5, Vector2.ZERO); roll(tr.sim); tr.finish_shot()
	ok("and wakes after it", tr.sim.static_charm)
	tr.use_hex("rewind"); ok("rewinding the break puts it back to sleep", tr.breaking and not tr.sim.static_charm)
	# the Drain lets go of the balls
	var slowest := 0.0
	for k in 12:
		var o := []
		for q in 5: o.append(Vector2.from_angle(q * 1.25 + k) * 2.2)
		s = table(o); s.things.append({"t": "well", "p": Vector2.ZERO, "r": 4.4, "g": 8.5})
		s.strike(X.rotated(k * 0.02), 14.0 + k, Vector2.ZERO)
		var quick := 0.0
		while s.moving:
			s.advance(1.0 / 120)
			if s.max_speed() > 0.6: quick = s.time
		slowest = maxf(slowest, s.time - quick)
	ok("balls stop soon after they only drift on the Drain", slowest < 1.5, "%.1fs" % slowest)
	# strict rules
	var strict := func(score: int, brk := false) -> RefCounted:
		R.start("house", 0, 1, true)
		var u: RefCounted = load("res://scripts/table_rules.gd").new()
		u.setup({"boss": "", "layout": "classic", "mod": "none", "reward": "charm"})
		u.breaking = brk; u.ball_in_hand = false; u.score = score
		return u
	var sink := func(u: RefCounted, nums: Array, pocket: int) -> Dictionary:
		u._snapshot(); u.phase = 1; u.sim.begin_shot(); u.sim.moving = false
		for b in u.sim.balls:
			if b.num in nums:
				b.active = false
				u.sim.pots.append({"ball": b, "pocket": pocket, "rails": 0, "bumps": 0, "portals": 0, "combo": false, "dist": 1.0, "t": 0.0})
		return u.finish_shot()
	tr = strict.call(0); ok("no call before the 8 wakes", not tr.needs_call() and not tr.call_pocket(2))
	sink.call(tr, [0], 2); ok("a scratch puts you behind the line", tr.ball_in_hand and tr.behind_line() and not tr.place_cue(Vector2(3, 5)) and tr.place_cue(Vector2(-8, 3)))
	tr.use_hex("hand"); ok("the ball-in-hand hex goes anywhere", tr.place_cue(Vector2(3, 5)))
	tr = strict.call(9999); tr.sim.closed[1] = true
	ok("a woken 8 wants a call, not for a shut pocket", tr.needs_call() and not tr.call_pocket(1) and tr.call_pocket(2) and not tr.needs_call())
	var st: int = tr.strokes; var souls: int = R.souls
	var out: Dictionary = sink.call(tr, [8], 3)
	ok("wrong pocket: it comes back and costs a soul", out.eight == "wrong" and tr.phase == 0 and tr.sim.eight().active and tr.strokes == st - 1 and R.souls == souls - 1, out.eight)
	ok("each shot needs a new call", tr.needs_call()); tr.call_pocket(2)
	ok("right pocket wins", sink.call(tr, [8], 2).eight == "won" and tr.phase == 2)
	tr = strict.call(9999); tr.call_pocket(2); tr.strokes = 1; sink.call(tr, [8], 3)
	ok("on the last stroke it costs one soul, not two", R.souls == souls - 1 and tr.phase == 4, str(R.souls))
	tr = strict.call(9999); tr.call_pocket(2); R.souls = 1; sink.call(tr, [8], 3); ok("with the last soul it ends the run", R.souls == 0 and tr.phase == 3)
	tr = strict.call(tr.debt - 5); st = tr.strokes
	out = sink.call(tr, [5, 8], 2); ok("waking and sinking it in one shot doesn't count, or cost", out.eight == "uncalled" and tr.phase == 0 and tr.strokes == st - 1 and R.souls == souls, out.eight)
	tr = strict.call(0); ok("too early still costs a soul", sink.call(tr, [8], 2).eight == "early" and R.souls == souls - 1)
	R.strict = false; tr.score = 9999; ok("without strict rules nothing is called", not tr.needs_call() and sink.call(tr, [8], 4).eight == "won")
	var t0 := Time.get_ticks_usec()
	s = table([Vector2(6, 0)])
	for k in 50: s.probe(X.rotated(k * 0.01), 26.0, Vector2(0.5, 0), 40.0, 17.0)
	print("probe %.2f ms each" % ((Time.get_ticks_usec() - t0) / 50000.0))
	print("FAILS ", fails); quit(1 if fails else 0)
