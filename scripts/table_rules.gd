class_name TableRules
extends RefCounted
## One table of pool: strokes, debt, scoring, boss behaviour. Presentation-free.
## The view calls shoot(), steps `sim`, then calls finish_shot() and plays back the returned beats.

const CURVE_MULT := 3
const JUMP_MULT := 4
const CURVE_MIN := 0.5     # ball must leave its line by this much to count

enum Phase { AIM, ROLLING, WON, LOST, ESCAPED }

var sim := PoolSim.new()
var door: Dictionary
var boss := ""
var debt := 100
var base_debt := 100
var score := 0
var strokes := 12
var max_strokes := 12
var heat := 0
var organ := 0
var breaking := true
var ball_in_hand := false
var kitchen := false       # strict rules: the cue ball goes back behind the line
var called := -1           # strict rules: the pocket named for the 8
var phase := Phase.AIM
var pockets_used := {}
var potted_here := 0
var pardon_used := 0
var boss_phase := 0
var double_active := false
var graves_active := false
var foresight := false
var spun := false
var charged := 0        # extra strokes lost for reasons other than shooting
var prev: Dictionary = {}
var rng: RandomNumberGenerator
var base_pocket := 1.0


func setup(d: Dictionary) -> void:
	door = d
	boss = d.boss
	rng = Run.rng
	base_debt = Run.door_debt(d)
	debt = base_debt
	strokes = 12 + int(Data.CUES[Run.cue].strokes) + 2 * Run.count("wind") + Run.bonus_strokes
	if boss != "":
		strokes += 1
	if d.mod == "short":
		strokes -= 2
	Run.bonus_strokes = 0
	Run.debt_mult = 1.0
	max_strokes = strokes
	base_pocket = 1.0
	for i in Run.count("digger"):
		base_pocket *= 1.18
	if d.mod == "tight":
		base_pocket *= 0.88
	var h := Vector2(12, 6)
	if d.layout == "coffin":
		h = Vector2(9.5, 4.9)
	sim.setup(h.x, h.y, base_pocket)
	if Run.has("bouncer"):
		sim.rail_e = 0.9
	sim.static_charm = false      # Live Wire sleeps through the break
	_build_layout(d.layout)
	sim.add_ball(0, "plain", Vector2(-h.x * 0.55, 0))
	_rack_balls(true)
	if Run.has("crown"):
		heat = 3
	ball_in_hand = true   # behind the head string, for the break
	_prepare_boss()


func _build_layout(l: String) -> void:
	var t := sim.things
	match l:
		"ice":
			for i in 3:
				t.append({"t": "ice", "p": Vector2(-7.0 + i * 7.0, rng.randf_range(-2.8, 2.8)), "r": rng.randf_range(1.9, 2.6)})
		"pinball":
			var o := rng.randf_range(-0.6, 0.6)
			for p: Vector2 in [Vector2(-1.5, -2.7 + o), Vector2(-1.5, 2.7 + o), Vector2(0.6, o)]:
				t.append({"t": "bumper", "p": p, "r": 0.62})
		"pillars":
			for p: Vector2 in [Vector2(-1.2, -2.6), Vector2(-1.2, 2.6)]:
				t.append({"t": "pillar", "p": p + Vector2(rng.randf_range(-1, 1), 0), "r": 0.75})
			t.append({"t": "pillar", "p": Vector2(10.0, 0), "r": 0.5})
		"tar":
			for i in 3:
				t.append({"t": "tar", "p": Vector2(-3.0 + i * 5.0, rng.randf_range(-4, 4)), "r": rng.randf_range(1.1, 1.6)})
		"portals":
			var a := Vector2(-4.2, rng.randf_range(2.8, 4.2) * (1 if rng.randf() < 0.5 else -1))
			var b := Vector2(9.8, -signf(a.y) * rng.randf_range(2.4, 3.6))
			t.append({"t": "portal", "p": a, "to": b, "r": 0.72, "c": 0})
			t.append({"t": "portal", "p": b, "to": a, "r": 0.72, "c": 1})
		"mill":
			t.append({"t": "mill", "p": Vector2(-0.6, 0), "r": 2.4, "ang": rng.randf_range(0.6, 2.5), "w": 1.9 * (1 if rng.randf() < 0.5 else -1), "spin": 0.0})
		"well":
			t.append({"t": "well", "p": Vector2(0, 0), "r": 4.4, "g": 8.5})
		"crooked":
			sim.tilt = Vector2.from_angle(rng.randf_range(0, TAU)) * 1.7


func _rack_balls(first: bool) -> void:
	var foot := Vector2(sim.hx * 0.45, 0)
	var spots: Array[Vector2] = []
	var gap := PoolSim.R * 2.0 + 0.012
	for row in 5:
		for k in row + 1:
			spots.append(foot + Vector2(row * gap * 0.866, (k - row * 0.5) * gap))
	var order := range(Run.rack.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var si := 0
	if first:
		sim.add_ball(8, "plain", spots[4])
	for idx: int in order:
		if si == 4:
			si += 1
		var r: Dictionary = Run.rack[idx]
		var p := spots[mini(si, 14)]
		if not first:
			p = sim.find_free(p)
		sim.add_ball(r.num, r.kind, p, idx)
		si += 1


# --- Shooting -------------------------------------------------------------------------

func live() -> bool:
	return score >= debt


func max_power() -> float:
	return PoolSim.MAX_SPEED * float(Data.CUES[Run.cue].power)


func spin_scale() -> float:
	return float(Data.CUES[Run.cue].spin) * (1.5 if Run.has("snakeoil") else 1.0)


func speed_for(power: float) -> float:
	return lerpf(2.5, max_power(), pow(clampf(power, 0, 1), 1.6))


func shot_speed(power: float, lift: float) -> float:
	## A raised cue hits softer: down to 60% at the steepest.
	return speed_for(power) * (1.0 - 0.4 * clampf(lift / 80.0, 0.0, 1.0))


func shoot(dir: Vector2, power: float, spin: Vector2, lift := 0.0) -> void:
	_snapshot()
	spun = spin.length() > 0.25
	ball_in_hand = false
	kitchen = false
	phase = Phase.ROLLING
	sim.strike(dir, shot_speed(power, lift), spin * spin_scale(), lift)


func behind_line() -> bool:
	return breaking or kitchen


func needs_call() -> bool:
	return Run.strict and live() and called < 0 and phase == Phase.AIM


func call_pocket(i: int) -> bool:
	if not Run.strict or not live() or sim.closed[i]:
		return false
	called = i
	return true


func place_cue(p: Vector2) -> bool:
	var c := sim.cue()
	if behind_line() and p.x > -sim.hx * 0.5:
		return false
	if not sim.is_free(p, c):
		return false
	c.pos = p
	c.active = true
	return true


func _snapshot() -> void:
	prev = {"balls": sim.balls.map(func(b): return b.copy()), "score": score, "strokes": strokes, "heat": heat, "organ": organ,
		"debt": debt, "breaking": breaking, "hand": ball_in_hand, "kitchen": kitchen, "pockets": pockets_used.duplicate(), "potted": potted_here,
		"pardon": pardon_used, "boss_phase": boss_phase, "souls": Run.souls, "cash": Run.cash,
		"charms": Run.charms.duplicate(true), "closed": sim.closed.duplicate(), "tilt": sim.tilt,
		"things": sim.things.duplicate(true), "rack": Run.rack.duplicate(true)}


func use_hex(id: String) -> bool:
	## Returns false if it can't be used right now.
	if phase != Phase.AIM:
		return false
	match id:
		"foresight":
			foresight = true
		"hand":
			ball_in_hand = true
			kitchen = false
		"kick":
			_snapshot()
			sim.begin_shot()
			for b in sim.balls:
				if b.active:
					b.vel = Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(6, 17)
					b.hit_by_cue = true
			sim.cue().vel *= 0.4
			sim.eight().vel *= 0.35
			phase = Phase.ROLLING
			charged = -1   # this "shot" is free
		"graves":
			if graves_active:
				return false
			graves_active = true
			sim.setup(sim.hx, sim.hy, base_pocket * 1.5)
		"dynamite":
			sim.next_hit_explodes = true
		"double":
			if double_active:
				return false
			double_active = true
		"rewind":
			if prev.is_empty():
				return false
			_rewind()
		"midas":
			var pool := sim.balls.filter(func(b): return b.active and b.num != 0 and b.num != 8 and b.kind == "plain")
			if pool.is_empty():
				return false
			for i in 2:
				if pool.is_empty():
					break
				var b: PoolSim.Ball = pool.pop_at(rng.randi_range(0, pool.size() - 1))
				b.kind = "gold"
				if b.deck_index >= 0 and b.deck_index < Run.rack.size():
					Run.rack[b.deck_index].kind = "gold"
		"siren":
			sim.siren = true
		"flask":
			strokes += 3
	return true


func _rewind() -> void:
	sim.balls.assign(prev.balls)
	score = prev.score; strokes = prev.strokes; heat = prev.heat; organ = prev.organ
	debt = prev.debt; breaking = prev.breaking; ball_in_hand = prev.hand
	kitchen = prev.kitchen
	called = -1
	sim.static_charm = Run.has("wire") and not breaking
	pockets_used = prev.pockets; potted_here = prev.potted; pardon_used = prev.pardon
	boss_phase = prev.boss_phase
	Run.souls = prev.souls
	Run.cash = prev.cash
	Run.charms.assign(prev.charms)
	Run.rack.assign(prev.rack)
	sim.closed.assign(prev.closed)
	sim.tilt = prev.tilt
	sim.things.assign(prev.things)
	prev = {}
	Run.changed.emit()


func finish_shot() -> Dictionary:
	## Resolves the finished shot. Returns everything the view needs to act it out:
	## {beats:[{text,pts,mult,x,pos}], gained, pts, mult, scratch, notes:[], eight:"", souls_lost, outcome}
	var out := {"beats": [], "gained": 0, "pts": 0, "mult": 0.0, "scratch": false, "notes": [], "eight": "",
		"soul_lost": false, "balls": 0, "refund": 0, "was_live": live(), "off": sim.off_table, "rerack": false, "chopped": -1, "phase_up": false}
	var free := breaking or charged < 0
	charged = 0
	var objs := sim.pots.filter(func(p): return p.ball.num != 0 and p.ball.num != 8)
	var cue_down := sim.off_table or sim.pots.any(func(p): return p.ball.num == 0)
	var eight_down := sim.pots.any(func(p): return p.ball.num == 8)
	out.balls = objs.size()
	Run.stats.shots += 1
	out.scratch = cue_down
	var forgiven := false
	if cue_down and pardon_used < Run.count("pardon"):
		pardon_used += 1
		forgiven = true
		out.notes.append("PARDONED")
	var foul := cue_down and not forgiven
	if foul:
		Run.stats.scratches += 1
		for c in Run.charms:
			if c.id == "cat":
				c.n += 1

	if not free:
		strokes -= 1
	if not objs.is_empty() and not foul:
		_score(objs, out)
	elif not objs.is_empty():
		out.notes.append("SCRATCH: NO SCORE")
	for p in objs:
		potted_here += 1
		Run.stats.pots += 1
		Save.s.pots += 1
		_on_potted(p, out)
	if objs.size() >= 3:
		Run.check_unlocks("multi", objs.size())
	Run.check_unlocks("pots")

	# Glass
	var broken := []
	for b in sim.balls:
		if b.kind == "glass" and b.peak_hit > 34.0:
			broken.append(b)
	for b: PoolSim.Ball in broken:
		b.active = false
		out.notes.append("THE %d SHATTERS" % b.num)
		_remove_from_rack(b)

	var pot_ok := not objs.is_empty() and not foul
	if pot_ok:
		heat += 1 + Run.count("hothand")
		organ += 1
		if objs.size() >= 2 and not free:
			out.refund = 1 + Run.count("barrel")
			strokes += out.refund
	elif not free or foul:
		organ = 0
		if Run.has("gloves"):
			@warning_ignore("integer_division")
			heat = heat / 2
		else:
			heat = 0
		if double_active:
			strokes -= 2
			out.notes.append("NOTHING! -2 STROKES")
	if Run.has("crown"):
		heat = maxi(heat, 3)
	if foul:
		strokes -= 1

	if boss == "banker" and not free:
		debt += int(ceilf(base_debt * 0.05)) if not out.was_live else 0
	if boss == "butcher" and not free and objs.is_empty() and not eight_down:
		var top: PoolSim.Ball = null
		for b in sim.balls:
			if b.active and b.num != 0 and b.num != 8 and (top == null or b.num > top.num):
				top = b
		if top and sim.object_count() > 1:
			top.active = false
			out.chopped = top.id

	# The 8
	if eight_down:
		var in_call: bool = not Run.strict or sim.pots.any(func(p): return p.ball.num == 8 and p.pocket == called)
		if live() and not foul and in_call:
			phase = Phase.WON
			out.eight = "won"
		elif breaking:
			out.eight = "golden"
			Run.cash += 8
			_respot_eight()
		elif live() and not foul:
			out.eight = "wrong" if called >= 0 else "uncalled"      # fluked in: no harm, but it doesn't count
			if called >= 0:
				out.soul_lost = true
				Run.lose_soul()
			_respot_eight()
		elif live():
			out.eight = "spoiled"
			_respot_eight()
		else:
			out.eight = "early"
			out.soul_lost = true
			Run.lose_soul()
			_respot_eight()

	if not out.was_live and live() and phase != Phase.WON:
		strokes = maxi(strokes, 4)
	breaking = false
	called = -1
	sim.static_charm = Run.has("wire")
	double_active = false
	foresight = false
	sim.siren = false
	sim.next_hit_explodes = false
	if graves_active:
		graves_active = false
		sim.setup(sim.hx, sim.hy, base_pocket)

	if phase != Phase.WON:
		if Run.souls <= 0:
			phase = Phase.LOST
		elif strokes <= 0:
			strokes = 0
			if out.eight != "wrong":      # that shot has already cost one
				out.soul_lost = true
				Run.lose_soul()
			phase = Phase.ESCAPED if live() and Run.souls > 0 and boss != "scratch" else Phase.LOST     # no slipping past the last one
		else:
			phase = Phase.AIM
			if not sim.cue().active:
				sim.cue().active = true
				sim.cue().vel = Vector2.ZERO
				sim.cue().w = Vector3.ZERO
				sim.cue().pos = sim.find_free(Vector2(-sim.hx * 0.55, 0), sim.cue())
				ball_in_hand = true
				kitchen = Run.strict
			if sim.object_count() == 0 and not live():
				_rerack()
				out.rerack = true
			for b in sim.balls:
				b.rails = 0
			var bp := boss_phase
			_prepare_boss()
			out.phase_up = boss_phase > bp
	else:
		Run.stats.tables += 1
	Run.changed.emit()
	return out


func _rerack() -> void:
	sim.balls.assign(sim.balls.filter(func(b): return b.num == 0 or b.num == 8))
	_rack_balls(false)
	potted_here = 0


func _respot_eight() -> void:
	var e := sim.eight()
	e.active = true
	e.vel = Vector2.ZERO
	e.w = Vector3.ZERO
	e.pos = sim.find_free(Vector2(sim.hx * 0.45, 0), e)


func _remove_from_rack(b: PoolSim.Ball) -> void:
	if b.deck_index < 0 or b.deck_index >= Run.rack.size() or Run.rack.size() <= 6:
		return
	Run.rack.remove_at(b.deck_index)
	var gone := b.deck_index
	for o in sim.balls:
		if o.deck_index == gone:
			o.deck_index = -1
		elif o.deck_index > gone:
			o.deck_index -= 1


func _on_potted(p: Dictionary, out: Dictionary) -> void:
	var b: PoolSim.Ball = p.ball
	if b.kind == "gold":
		Run.cash += 2
		out.beats.append({"text": "GOLD  +$2", "cash": 2, "pos": sim.pockets[p.pocket]})
	if b.kind == "blood":
		strokes -= 1
		out.notes.append("BLOOD: -1 STROKE")
	for c in Run.charms:
		if c.id == "bones":
			c.n += 1
		elif c.id == "tips":
			c.n += 1
			if int(c.n) % 4 == 0:
				Run.cash += 2
				out.beats.append({"text": "TIP JAR  +$2", "cash": 2, "charm": "tips"})


# --- Scoring --------------------------------------------------------------------------------

func _score(objs: Array, out: Dictionary) -> void:
	var ids := Run.charm_ids()
	var pts := 0.0
	var mult := 1.0 + heat
	var x := 1.0
	var beats: Array = out.beats
	var tricks := 0
	if heat > 0:
		beats.append({"text": "HEAT", "mult": heat})
	var bones := 0
	for c in Run.charms:
		if c.id == "bones":
			@warning_ignore("integer_division")
			bones += int(c.n) / 4
	var order := 0
	for p: Dictionary in objs:
		var b: PoolSim.Ball = p.ball
		var pos: Vector2 = sim.pockets[p.pocket]
		var side: bool = int(p.pocket) % 3 == 1
		var reps := 2 if b.kind == "echo" else 1
		for rep in reps:
			var bp := 10.0 + b.num
			for id in ids:
				if id == "seven" and b.num == 7:
					bp = 77.0
			if b.kind == "iron": bp += 20
			elif b.kind == "frost": bp += 12
			elif b.kind == "bomb": bp += 10
			if b.burning: bp += 15
			bp += bones
			for id in ids:
				if id == "corner" and not side: bp += 10
				elif id == "stripes" and b.num > 8: bp += 12
			pts += bp
			beats.append({"text": ("ECHO  +%d" if rep else "+%d") % bp, "pts": bp, "pos": pos, "ball": b.num})
			var bm := 0.0
			var why := []
			if b.kind == "rubber" and p.rails > 0:
				bm += 2 * p.rails
				why.append("RUBBER")
			if b.kind == "ghost":
				bm += 2
				why.append("GHOST")
			for id in ids:
				if id == "rabbit" and side:
					bm += 3
					why.append("RABBIT'S FOOT")
				elif id == "solids" and b.num < 8:
					bm += 2
					why.append("SOLID")
			if bm > 0.0:
				mult += bm
				beats.append({"text": "%s  +%d MULT" % [" ".join(why), bm], "mult": bm, "pos": pos})
			if not breaking:
				if p.rails > 0:
					var m := 2 + 3 * ids.count("rail") + (2 if Run.cue == "viper" else 0)
					mult += m
					tricks += 1
					beats.append({"text": "BANK  +%d MULT" % m, "mult": m, "pos": pos})
				if p.combo:
					mult += 2
					tricks += 1
					beats.append({"text": "COMBO  +2 MULT", "mult": 2, "pos": pos})
				if p.dist > 11.0:
					var m := 1 + 2 * ids.count("lens")
					mult += m
					tricks += 1
					beats.append({"text": "LONG SHOT  +%d MULT" % m, "mult": m, "pos": pos})
			if p.bumps > 0:
				mult += p.bumps
				tricks += 1
				beats.append({"text": "BUMPER  +%d MULT" % p.bumps, "mult": p.bumps, "pos": pos})
			if p.portals > 0:
				mult += 3
				tricks += 1
				beats.append({"text": "THROUGH THE DOOR  +3 MULT", "mult": 3, "pos": pos})
			if b.kind == "glass":
				x *= 2
				beats.append({"text": "GLASS  x2", "x": 2.0, "pos": pos})
			elif b.kind == "blood":
				x *= 3
				beats.append({"text": "BLOOD  x3", "x": 3.0, "pos": pos})
		if order > 0:
			mult += order * 2
			beats.append({"text": ["", "DOUBLE", "TRIPLE", "QUADRUPLE"][mini(order, 3)] + "  +%d MULT" % (order * 2), "mult": order * 2, "pos": pos})
		order += 1
		if not pockets_used.has(p.pocket):
			pockets_used[p.pocket] = true
			for k in ids.count("tour"):
				mult += 4
				beats.append({"text": "GRAND TOUR  +4 MULT", "mult": 4, "charm": "tour"})
	var kicked := not breaking and sim.cue_rails_before > 0 and sim.first_contact >= 0
	if kicked:
		var m := 3 + (2 if Run.cue == "viper" else 0)
		mult += m
		tricks += 1
		beats.append({"text": "KICK SHOT  +%d MULT" % m, "mult": m})
	# The cue ball bent round something, or went over it.
	if not breaking and sim.first_contact >= 0:
		if sim.bend > CURVE_MIN:
			mult += CURVE_MULT
			tricks += 1
			beats.append({"text": "CURVE  +%d MULT" % CURVE_MULT, "mult": CURVE_MULT})
		if sim.hopped:
			mult += JUMP_MULT
			tricks += 1
			beats.append({"text": "JUMP  +%d MULT" % JUMP_MULT, "mult": JUMP_MULT})
	var total_rails := 0
	for b in sim.balls:
		total_rails += b.rails
	var rung := {}
	for id in ids:
		var name: String = Data.CHARMS[id].name.to_upper()
		var add := 0
		var xx := 1.0
		match id:
			"moonshine": add = 4
			"snakeoil": add = 2 if spun else 0
			"tail": add = Run.tail_mult()
			"cat": add = int(Run.charm("cat").n)
			"barrel": add = 3 if objs.size() >= 2 else 0
			@warning_ignore("integer_division")
			"hearse": add = potted_here / 3
			"vampire": add = Run.souls
			"bouncer":
				if total_rails > 0:
					pts += total_rails * 2
					beats.append({"text": "THE BOUNCER  +%d" % (total_rails * 2), "pts": total_rails * 2, "charm": id})
			"breaker": xx = 4.0 if breaking else 1.0
			"watch": xx = 2.0 if strokes < 3 and not breaking else 1.0
			"kick": xx = 2.0 if kicked else 1.0
			"dice": xx = 2.0 if rng.randf() < 1.0 / 3.0 else 1.0
			"purist": xx = 1.75 if objs.size() == 1 and tricks == 0 and not breaking else 1.0
			"flirt": xx = 2.5 if sim.eight_touched and not breaking else 1.0
			"contract": xx = 2.0
			"organ": xx = 1.0 + 0.25 * organ
		if add > 0:
			mult += add
			beats.append({"text": "%s  +%d MULT" % [name, add], "mult": add, "charm": id})
		if xx != 1.0:
			x *= xx
			beats.append({"text": "%s  x%s" % [name, String.num(xx, 2)], "x": xx, "charm": id})
	if Run.cue == "bone":
		x *= 1.5
		beats.append({"text": "THE FEMUR  x1.5", "x": 1.5})
	if Run.cue == "sledge" and breaking:
		x *= 1.5
		beats.append({"text": "BIG BERTHA  x1.5", "x": 1.5})
	if double_active:
		x *= 3.0
		beats.append({"text": "DOUBLE OR NOTHING  x3", "x": 3.0})
	out.pts = int(pts)
	out.mult = mult * x
	out.gained = int(roundf(pts * mult * x))
	score += out.gained
	Run.stats.best_shot = maxi(Run.stats.best_shot, out.gained)
	Run.stats.best_mult = maxi(Run.stats.best_mult, int(out.mult))
	Save.s.best_shot = maxi(Save.s.best_shot, out.gained)


# --- Bosses ---------------------------------------------------------------------------------

func _prepare_boss() -> void:
	match boss:
		"shark":
			_close_pockets(2)
		"widow":
			sim.things.assign(sim.things.filter(func(t): return t.t != "web"))
			for i in 3:
				sim.things.append({"t": "web", "p": Vector2(rng.randf_range(-9, 9), rng.randf_range(-4.2, 4.2)), "r": rng.randf_range(1.1, 1.6)})
		"drunk":
			sim.tilt = Vector2.from_angle(rng.randf_range(0, TAU)) * 2.1
		"scratch":
			var f := float(score) / debt
			var p := 0 if f < 0.3 else (1 if f < 0.7 else 2)
			boss_phase = maxi(boss_phase, p)
			_close_pockets(1 if boss_phase == 0 else 2)
			if boss_phase >= 1:
				var e := sim.eight()
				for i in 30:
					var q := Vector2(rng.randf_range(-10, 10), rng.randf_range(-4.8, 4.8))
					if sim.is_free(q, e):
						e.pos = q
						break
			if boss_phase == 2:
				sim.tilt = Vector2.from_angle(rng.randf_range(0, TAU)) * 1.7


func _close_pockets(n: int) -> void:
	sim.closed = [false, false, false, false, false, false]
	var idx := [0, 1, 2, 3, 4, 5]
	for i in n:
		sim.closed[idx.pop_at(rng.randi_range(0, idx.size() - 1))] = true


func payout() -> Dictionary:
	var p := {"base": Run.door_cash(door), "strokes": 0, "over": 0}
	if phase == Phase.WON:
		p.strokes = mini(strokes, 6)
		p.over = clampi(int(4.0 * (float(score) / debt - 1.0)), 0, 5)
	else:
		p.base = 0
	return p
