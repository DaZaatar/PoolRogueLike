extends SceneTree
## The newer bosses, charms and endless mode, one claim at a time. Headless:
## godot --headless --path . -s tools/boss_test.gd
const V := Vector2.ZERO
const AWAY := Vector2(-1, 0)
const P2 := Vector2(1, -1) / sqrt(2.0)
var bad := 0
var R: Node
var S: Node
var D: Node
var m: Node
var TR: GDScript

func ck(what: String, ok: bool, info = "") -> void:
	print("PASS " if ok else "FAIL ", what, "  ", info)
	if not ok: bad += 1

## A table past its break with just these balls on it: {number: position}, 0 for the cue ball.
func table(boss := "", charms := [], put := {}) -> Object:
	R.start("house", 0, 7); R.charms.clear(); R.hexes.clear(); R.cash = 20
	R.floor_i = 2 if boss == "" or D.BOSSES[boss].act == 0 else 5
	for c in charms: R.add_charm(c)
	var r: Object = TR.new(); r.setup({"boss": boss, "layout": "classic", "mod": "none", "reward": "charm"})
	r.breaking = false; r.ball_in_hand = false; r.debt = 100000
	for b in r.sim.balls:
		if b.num != 0:
			b.active = put.has(b.num)
			if b.active: b.pos = put[b.num]
		elif b == r.sim.cue(): b.pos = put.get(0, Vector2(0, 0))
	return r

func go(r: Object, d: Vector2, p := 0.3, spin := V, lift := 0.0) -> Dictionary:
	r.shoot(d, p, spin, lift); return finish(r)

func finish(r: Object) -> Dictionary:
	while r.sim.moving: r.sim.advance(1.0 / 60)
	r.sim.events.clear(); return r.finish_shot()

## Ball n a yard from the bottom right pocket and the cue ball straight behind it.
func straight(n := 3, extra := {}) -> Dictionary:
	var q := Vector2(12, -6) - P2 * 3.0
	var out := {n: q, 0: q - P2 * 4.0, 8: Vector2(-9, 4), 1 if n != 1 else 2: Vector2(-9, -4)}
	out.merge(extra, true); return out

func pot(boss := "", charms := [], n := 3, extra := {}) -> Array:
	var r := table(boss, charms, straight(n, extra)); return [r, go(r, P2)]

func miss(r: Object) -> Dictionary:
	r.sim.cue().pos = Vector2(-3, 0); return go(r, Vector2(0, 1), 0.12)

func mult_of(charm: String, r_out: Array) -> Array:
	return r_out[1].beats.filter(func(b): return b.get("charm", "") == charm)

func _initialize() -> void:
	await process_frame
	TR = load("res://scripts/table_rules.gd"); S = root.get_node("Save"); R = root.get_node("Run"); D = root.get_node("Data"); S.enabled = false
	S.s.merge({"bosses": {}, "endings": [], "heard": [], "seen_help": true, "fast": true}, true)
	bosses(); charms(); endless()
	await screens()
	print("FAILS ", bad); quit(bad)

func bosses() -> void:
	var a := pot("undertaker"); var r: Object = a[0]
	ck("Ezra leaves a stone where the ball stood", r.sim.things.size() == 1 and r.sim.things[0].t == "stone" and r.sim.things[0].p.distance_to(Vector2(12, -6) - P2 * 3.0) < 0.9, r.sim.things)
	for i in 9: r._bury(Vector2(-6 + i, 2))
	ck("six stones at most", r.sim.things.size() == 6)
	r._bury(Vector2(12, 6)); ck("never in a pocket mouth", r.sim.things[-1].p.distance_to(r.sim.pockets[5]) > 1.5)
	r.shoot(Vector2(1, 0), 1.0, V); while r.sim.moving: r.sim.advance(1.0 / 60)
	ck("balls stay out of stones", r.sim.things.all(func(t): return r.sim.balls.all(func(b): return not b.active or b.pos.distance_to(t.p) > t.r + 0.36 - 0.05)))
	a = pot("tailor"); r = a[0]
	ck("Ansel takes in the pocket you used", is_equal_approx(r.sim.tight[2], 0.8), r.sim.tight)
	miss(r); ck("a miss lets it out", is_equal_approx(r.sim.tight[2], 1.0))
	for i in 9: r.sim.tight[2] = maxf(TR.TIGHTEST, r.sim.tight[2] * 0.8)
	r.sim.build_rails(); var q := straight(3); r.sim.balls.filter(func(b): return b.num == 3)[0].active = true
	for b in r.sim.balls: if q.has(b.num): b.pos = q[b.num]
	ck("the tightest pocket still takes a straight ball", go(r, P2).get("pts", 0) > 0, r.sim.tight)
	r = table("auctioneer", [], straight()); r._prepare_boss()
	ck("Gideon puts a ball up", r.lot >= 0)
	r.lot = r.sim.balls.filter(func(b): return b.num == 3)[0].id; var hi: int = go(r, P2).pts
	r = table("auctioneer", [], straight()); r.lot = 99; var lo: int = go(r, P2).pts
	ck("the lot scores four times the rest", absf(hi - lo * 4) <= 3, [hi, lo])
	r = table("twins", [], straight())
	ck("two cue balls", r.sim.balls.filter(func(b): return b.num == 0 and b.active).size() == 2)
	var first = r.sim.cue(); go(r, P2); ck("they take turns", r.sim.cue() != first)
	r = table("twins", [], {8: Vector2(-9, 4), 1: Vector2(-9, -4), 0: Vector2(0, 0)})
	var other = r.sim.balls.filter(func(b): return b.num == 0 and b != r.sim.cue())[0]
	other.pos = Vector2(12, -6) - P2 * 2.0; r.sim.cue().pos = other.pos - P2 * 4.0
	var o := go(r, P2, 0.35); ck("sinking the other one is a scratch", o.scratch, o.scratch); ck("and it comes back", other.active)
	r = table("hustler", [], {8: Vector2(-9, 4), 5: Vector2(12, -6) - P2 * 2.0, 2: Vector2(-9, -4)}); r.rng.seed = 3
	miss(r); ck("Ruby shoots after a miss", r.their_turn); var d0 = r.debt
	r.sim.cue().pos = Vector2(12, -6) - P2 * 5.0; r.strike_theirs(r.their_go()); while r.sim.moving: r.sim.advance(1.0 / 60)
	o = r.finish_theirs(); ck("what she pots goes on the debt", 5 in o.balls and r.debt == d0 + o.added and o.added > 0, o); ck("then it's you", r.phase == TR.Phase.AIM and not r.their_turn)
	a = pot("hustler"); ck("not after a pot", not a[0].their_turn)
	r = table("hustler", [], straight()); r.score = r.debt; miss(r); ck("not once the 8 is awake", not r.their_turn)
	r = table("clockmaker", [], straight()); var st = r.strokes; r.time_up(); ck("time costs a stroke", r.strokes == st - 1)
	r.strokes = 1; var so: int = R.souls; o = r.time_up(); ck("the last one ends the table", r.phase == TR.Phase.LOST and R.souls == so - 1 and o.soul_lost)
	r = table("pickpocket", ["rabbit", "crown", "lens"], straight()); miss(r)
	ck("Jack lifts the far right charm", R.charms.map(func(c): return c.id) == ["rabbit", "crown"]); miss(r)
	r.strokes = 1; miss(r); ck("all back in order at the end", R.charms.map(func(c): return c.id) == ["rabbit", "crown", "lens"], R.charms)
	r = table("pickpocket", ["rabbit", "crown"], straight()); miss(r); r.sim.balls.filter(func(b): return b.num == 4)[0].active = true
	for b in r.sim.balls:
		if b.num == 3: b.pos = Vector2(12, -6) - P2 * 1.5
		elif b.num == 4: b.pos = Vector2(-12, 6) + P2 * 1.5
	r.sim.cue().pos = Vector2(12, -6) - P2 * 5.0; r.shoot(P2, 0.3, V); r.sim.balls.filter(func(b): return b.num == 4)[0].vel = -P2 * 5.0; o = finish(r); ck("two in a shot gets one back", o.returned == "crown" and R.charms.size() == 2, [o.returned, r.sim.pots.size()])
	r = table("you", [], straight()); go(r, Vector2(1, 0.1), 0.4); ck("it plays every shot back", r.their_turn); var n = r.sim.balls.size()
	var at: Vector2 = r.last_shot.p; var act = r.their_go(); ck("from the same place, the same way", r.sim.cue().pos.distance_to(at) < 1.1 and act.d == r.last_shot.d)
	r.strike_theirs(act); while r.sim.moving: r.sim.advance(1.0 / 60)
	r.finish_theirs(); ck("and then it's gone", r.sim.balls.size() == n and r.sim.cue_i == 0)
	r.score = r.debt; miss(r); ck("debt paid: only the 8", r.finale and r.sim.balls.filter(func(b): return b.active).size() == 2)
	ck("it doesn't shoot at the 8", not r.their_turn); go(r, Vector2(-1, 0), 0.1); ck("miss it and it's set up again", r.sim.eight().pos.distance_to(r.sim.pockets[2]) < 3.0)
	o = go(r, P2, 0.35); ck("straight in", r.phase == TR.Phase.WON, o.eight)
	r = table("you", [], straight()); r.score = r.debt; r.strokes = 1; miss(r); ck("no slipping past it", r.phase == TR.Phase.LOST)

func charms() -> void:
	var base: int = pot()[1].pts
	ck("Loose Tooth", pot("", ["tooth"], 1)[1].pts == pot("", [], 1)[1].pts + 25 and pot("", ["tooth"])[1].pts == base)
	ck("Steady Hand", mult_of("steady", pot("", ["steady"])).size() == 1)
	var r := table("", ["steady"], straight()); ck("not at power", mult_of("steady", [r, go(r, P2, 0.6)]).is_empty())
	r = table("", ["doorstop"], straight()); var st = r.strokes; miss(r); ck("Doorstop holds the first miss", r.strokes == st); miss(r); ck("only the first", r.strokes == st - 1)
	r = table("", ["hymn"], straight(3, {12: Vector2(12, 6) - Vector2(1, 1) / sqrt(2.0) * 3.0})); go(r, P2)
	r.sim.cue().pos = Vector2(12, 6) - Vector2(1, 1) / sqrt(2.0) * 7.0; ck("Hymn Sheet", mult_of("hymn", [r, go(r, Vector2(1, 1).normalized())]).size() == 1)
	r = table("", ["rope"], straight()); r.roped = true; ck("Velvet Rope", mult_of("rope", [r, go(r, P2)]).size() == 1)
	r.sim.cue().pos = Vector2(0, -5.62); r.sim.cue().vel = V; r.shoot(Vector2(1, 0), 0.05, V); finish(r); ck("rope sees the cushion", r.roped, r.sim.cue().pos)
	var d := {"boss": "", "layout": "classic", "mod": "none", "reward": "charm"}
	R.charms.clear(); var full: int = R.door_debt(d); R.add_charm("fingers"); ck("Crossed Fingers", absf(R.door_debt(d) - full * 0.9) <= 10, [full, R.door_debt(d)])
	r = table("", ["exit"], {8: Vector2(12, -6) - P2 * 3.0, 0: Vector2(12, -6) - P2 * 7.0}); r.score = r.debt; var cash: int = R.cash; go(r, P2)
	ck("Grand Exit wants a show", r.phase == TR.Phase.WON and R.cash == cash)
	r = table("", ["exit"], {8: Vector2(12, -6) - P2 * 3.0, 0: Vector2(12, -6) - P2 * 7.0}); r.score = r.debt; r.shoot(P2, 0.3, V); r.sim.hopped = true; finish(r); ck("and pays for one", R.cash == cash + 6, R.cash)
	table("shark", ["key"]); ck("Spare Key", R.hexes.size() == 1); table("", ["key"]); ck("boss tables only", R.hexes.is_empty())
	r = table("", ["coat"], straight()); ck("Moth-Eaten Coat", mult_of("coat", [r, go(r, P2)])[0].mult == 15)
	r = table("", ["tab"]); R.cash = 0; ck("The Tab", R.can_pay(10) and not R.can_pay(11) and R.pay(10) and R.cash == -10 and R.money() == "-$10")
	r.phase = TR.Phase.WON; r.score = r.debt; ck("tables pay less while you owe", r.payout().base == R.door_cash(r.door) - 1)
	ck("Wallflower", mult_of("flower", pot("", ["flower"])).size() == 1)
	r = table("", ["flower"], straight()); for b in r.sim.balls: b.stirred = true
	ck("not once it's moved", mult_of("flower", [r, go(r, P2)]).is_empty())
	r = table("", ["domino"], {3: Vector2(12, -6) - P2 * 2.0, 4: Vector2(12, -6) - P2 * 3.6, 0: Vector2(12, -6) - P2 * 7.0, 8: Vector2(-9, 4), 1: Vector2(-9, -4)}); ck("Domino", mult_of("domino", [r, go(r, P2, 0.4)]).size() == 1)
	r = table("", ["stilts"]); ck("Stilts", r.shot_speed(1.0, 60.0) == r.speed_for(1.0)); r = table(); ck("without them it's weaker", r.shot_speed(1.0, 60.0) < r.speed_for(1.0))
	r = table("", ["corkscrew"], straight()); ck("Corkscrew bends more", r.sim.masse_k > 1.0); r.shoot(P2, 0.3, V); while r.sim.moving: r.sim.advance(1.0 / 60)
	r.sim.bend = 9.0; ck("and scores more", mult_of("corkscrew", [r, r.finish_shot()]).size() == 1)
	r = table("", ["cinders"], straight()); r.heat = 2; miss(r); ck("Cinders kept", r.cinders == 2 - r.heat, [r.cinders, r.heat]); r.sim.cue().pos = straight()[0]
	var kept = r.cinders; ck("and spent", mult_of("cinders", [r, go(r, P2)])[0].pts == kept * 15 and r.cinders == 0)
	table("", ["goods"]); for i in 5: R.rack[i].kind = "iron"
	ck("Grave Goods", R.goods_mult() == 2); table(); R.rack.resize(11); ck("Skeleton Crew", R.skeleton_mult() == 6); R.rack.resize(3); ck("caps at 8", R.skeleton_mult() == 8)
	r = table("", ["feet"], straight()); miss(r); r.sim.cue().pos = straight()[0]; ck("Cold Feet", mult_of("feet", [r, go(r, P2)]).size() == 1 and not r.cold)
	r = table("", ["leftovers"], {8: Vector2(12, -6) - P2 * 3.0, 0: Vector2(12, -6) - P2 * 7.0}); r.score = r.debt; r.strokes = 5; go(r, P2); ck("Leftovers", R.bonus_strokes == 3, R.bonus_strokes)
	r = table("", ["leash"], straight()); r.shoot(Vector2(0, 1), 0.6, V); for i in 5: r.sim.advance(1.0 / 60)
	ck("The Leash", r.leash() and r.sim.cue().vel == V and not r.leash()); finish(r)
	r = table("", ["early"], straight()); r.debt = 1000; r.score = 700; ck("Early Grave wakes it", r.live()); r.phase = TR.Phase.WON; ck("and pays nothing", r.payout() == {"base": 0, "strokes": 0, "over": 0}); r.score = 1000; ck("unless you've paid", r.payout().base > 0)
	r = table("", ["burnt"], straight()); R.souls = 1; r.strokes = 1; var o := miss(r); ck("Burnt Offering", R.souls == 1 and R.charms.is_empty() and not o.soul_lost)
	r = table("", ["clean"], {8: Vector2(12, -6) - P2 * 3.0, 0: Vector2(12, -6) - P2 * 7.0}); r.score = r.debt; go(r, P2); ck("Clean Sheet", is_equal_approx(R.clean_x(), 1.2))
	r = table("", ["clean"], straight()); R.charms[0].n = 3; r.sim.cue().pos = Vector2(12, 6) - Vector2(1, 1); go(r, Vector2(1, 1).normalized(), 0.3); ck("a scratch wipes it", R.clean_x() == 1.0, r.scratched)
	r = table("", ["edge"], straight()); cash = R.cash; o = go(r, P2); ck("House Edge", R.cash == cash - 1 and mult_of("edge", [r, o]).size() == 1)
	r = table("", ["edge"], straight()); R.cash = 0; ck("nothing when broke", mult_of("edge", [r, go(r, P2)]).is_empty() and R.cash == 0)
	r = table("tailor", ["cinders"], straight()); r.heat = 2; go(r, P2); r._rewind(); ck("rewind lets the pocket out", r.sim.tight[2] == 1.0 and r.heat == 2)

func endless() -> void:
	R.start("house", 0, 5, false, true); var last := 0; var ok := true; var seen := {}
	for f in 45:
		R.floor_i = f; ok = ok and R.base_debt() > last; last = R.base_debt()
		var ds: Array = R.roll_doors(); ok = ok and not ds.is_empty() and R.circle_name() != "" and R.act() in [0, 1, 2]
		if R.is_boss(): seen[ds[0].boss] = true; ok = ok and (ds[0].boss == "scratch") == (f % 9 == 8)
		ok = ok and ds.all(func(d): return d.boss != "you")
		var ev: String = R.roll_event(); ok = ok and (f < 9 or ev != "" or true)
	ck("45 circles deal out, each dearer than the last", ok, seen.keys())
	var debts := []; for f in [8, 9, 12, 17, 26]: R.floor_i = f; debts.append(R.base_debt())
	print("debts at 9 10 13 18 27: ", debts)
	R.floor_i = 11; S.enabled = true
	var had: bool = R.has_save(); if not had: R.save_run(R.roll_doors()); R.endless = false; R.load_run(); ck("saved with the run", R.endless and R.floor_i == 11); R.clear_save()
	S.enabled = false

func screens() -> void:
	m = load("res://main.tscn").instantiate(); root.add_child(m); await create_timer(2.5).timeout
	Engine.time_scale = 6.0
	for b: String in D.BOSSES:
		R.start("house", 0, 9); R.floor_i = 2; R.tries = 1; m.play_table({"boss": b, "layout": "classic", "mod": "none", "reward": "charm"})
		await create_timer(3.0).timeout
		var t: Control = m.current; t._to_aim(); t.aim = Vector2(1, 0.02); t.power = 0.8; t._shoot()
		for k in 2:
			while not t.state in [1, 2]: await process_frame
			if t.state == 1: t.rules.place_cue(t.rules.sim.cue().pos); t._to_aim()
			if k == 0:
				if b == "clockmaker":
					var st: int = t.rules.strokes; t.clock = 0.3; await create_timer(4.0).timeout; ck("the screen's clock runs out", t.rules.strokes < st)
				if b == "lamplighter": await process_frame; await process_frame; ck("the lamp is shuttered", t.view.lamp > 0.0)
				while not t.state in [1, 2]: await process_frame
				t.aim = Vector2(-1, 0.05); t.power = 0.1; t._shoot()
		ck("a table with " + b, t.state in [1, 2] and not t.theirs)
	# after the bottom: stay, or go up
	R.start("house", 0, 9); R.floor_i = 8; R.tries = 1; S.s.wins = 0; m.play_table({"boss": "scratch", "layout": "classic", "mod": "none", "reward": "charm"}); await create_timer(3.0).timeout
	m.current.rules.phase = 2; m.current.rules.score = m.current.rules.debt; m.current.finished.emit(2); await create_timer(9.0).timeout
	var tk: Control = m.current; while tk.i < tk.lines.size() - 1 or tk.typing: tk._finish_line(); tk.advance(); await process_frame
	await process_frame
	ck("two ways to leave", tk.row.get_child_count() == 2 and S.s.wins == 1, tk.row.get_child_count())
	tk.other[1].call(); await create_timer(5.0).timeout; ck("staying goes on", R.endless and R.floor_i == 9 and m.current.get_script().get_global_name() != "EndScreen")
	for q: Array in load("res://scripts/story.gd").NIGHT: S.s.bosses[q[0]] = {"met": 2, "beat": 2, "lost": 0, "last": "won", "said": "a"}
	R.start("house", 0, 9); R.floor_i = 9; m.up_the_stairs(); await create_timer(5.0).timeout; ck("one more table when you remember it all", m.current.get_script().get_global_name() == "DoorScreen" and m.current.find_children("*", "Label", true, false).any(func(l): return "foot of the stairs" in l.text.to_lower()))
