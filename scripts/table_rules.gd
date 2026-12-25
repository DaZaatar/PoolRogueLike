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

# what the newer charms keep track of
var low_num := 0           # Loose Tooth: lowest ball when the shot was played
var soft := false          # Steady Hand
var edge := 0              # House Edge: copies paid for this shot
var stops := 0             # Doorstop: misses already forgiven
var last_suit := 0         # Hymn Sheet: 1 solid, 2 stripe
var roped := false         # Velvet Rope
var cinders := 0           # Heat lost since the last score
var cold := false          # Cold Feet
var scratched := false     # Clean Sheet
var leashed := 0           # The Leash: pulls used this shot
# and the newer bosses
var lot := -1              # Auctioneer: id of the ball he's selling
var stolen: Array[Dictionary] = []      # Pickpocket: charms in his coat
var their_turn := false    # Hustler, The One Who Missed: they shoot before you do
var last_shot := {}
var finale := false        # The One Who Missed: only the 8 is left

const PER_SHOT := ["score", "strokes", "heat", "organ", "debt", "breaking", "kitchen", "potted_here", "pardon_used", "boss_phase",
	"stops", "last_suit", "roped", "cinders", "cold", "scratched", "lot", "finale"]
const CLOCK := 20.0
const LAMP := 4.3          # how far you can see from the cue ball
const STONES := 6
const TIGHTEST := 0.55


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
	if Run.has("corkscrew"):
		sim.masse_k = 1.5
	_build_layout(d.layout)
	sim.add_ball(0, "plain", Vector2(-h.x * 0.55, 0))
	if boss == "twins":
		sim.add_ball(0, "dash", Vector2(-h.x * 0.55, -3.0))
	if boss != "" and Run.tries == 0:
		for i in Run.count("key"):
			Run.add_hex(Run.roll_hex(Run.hexes))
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
	return score >= wake()


## What you have to score to wake the 8.
func wake() -> int:
	return ceili(debt * 0.7) if Run.has("early") else debt


func max_power() -> float:
	return PoolSim.MAX_SPEED * float(Data.CUES[Run.cue].power)


func spin_scale() -> float:
	return float(Data.CUES[Run.cue].spin) * (1.5 if Run.has("snakeoil") else 1.0)


func speed_for(power: float) -> float:
	return lerpf(2.5, max_power(), pow(clampf(power, 0, 1), 1.6))


func shot_speed(power: float, lift: float) -> float:
	## A raised cue hits softer: down to 60% at the steepest.
	if Run.has("stilts"):
		return speed_for(power)
	return speed_for(power) * (1.0 - 0.4 * clampf(lift / 80.0, 0.0, 1.0))


func shoot(dir: Vector2, power: float, spin: Vector2, lift := 0.0) -> void:
	_snapshot()
	spun = spin.length() > 0.25
	ball_in_hand = false
	kitchen = false
	phase = Phase.ROLLING
	their_turn = false
	soft = power < 0.5
	leashed = 0
	low_num = 99
	for b in sim.balls:
		if b.active and b.num != 0 and b.num != 8:
			low_num = mini(low_num, b.num)
	edge = mini(Run.count("edge"), maxi(Run.cash, 0))
	Run.cash -= edge
	last_shot = {"p": sim.cue().pos, "d": dir, "v": shot_speed(power, lift), "s": spin * spin_scale(), "l": lift}
	sim.strike(dir, last_shot.v, last_shot.s, lift)


## The Leash: stop the cue ball where it is.
func leash() -> bool:
	if phase != Phase.ROLLING or not can_leash() or not sim.halt_cue():
		return false
	leashed += 1
	return true


func can_leash() -> bool:
	return leashed < Run.count("leash")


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
	prev = {"balls": sim.balls.map(func(b): return b.copy()), "hand": ball_in_hand, "pockets": pockets_used.duplicate(),
		"souls": Run.souls, "cash": Run.cash, "cue_i": sim.cue_i, "tight": sim.tight.duplicate(), "stolen": stolen.duplicate(true),
		"charms": Run.charms.duplicate(true), "closed": sim.closed.duplicate(), "tilt": sim.tilt,
		"things": sim.things.duplicate(true), "rack": Run.rack.duplicate(true)}
	for k: String in PER_SHOT:
		prev[k] = get(k)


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
	for k: String in PER_SHOT:
		set(k, prev[k])
	ball_in_hand = prev.hand
	sim.cue_i = prev.cue_i
	sim.tight.assign(prev.tight)
	sim.build_rails()
	stolen.assign(prev.stolen)
	their_turn = false
	called = -1
	sim.static_charm = Run.has("wire") and not breaking
	pockets_used = prev.pockets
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
		"soul_lost": false, "balls": 0, "refund": 0, "was_live": live(), "off": sim.off_table, "rerack": false, "chopped": -1, "phase_up": false,
		"stolen": "", "returned": "", "finale": false}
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
		scratched = true
		for c in Run.charms:
			if c.id == "cat":
				c.n += 1
			elif c.id == "clean":
				c.n = 0

	var missed := not free and objs.is_empty() and not eight_down
	if missed and stops < Run.count("doorstop"):
		stops += 1
		out.notes.append("DOORSTOP: FREE MISS")
	elif not free:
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
	var before := heat
	if pot_ok:
		heat += 1 + Run.count("hothand")
		organ += 1
		if objs.size() >= 2 and not free:
			out.refund = 1 + Run.count("barrel")
			strokes += out.refund
	elif not free or foul:
		cold = true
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
	if not pot_ok and (not free or foul):
		cinders += maxi(0, before - heat)
	if foul:
		strokes -= 1

	if boss == "banker" and not free:
		debt += int(ceilf(base_debt * 0.05)) if not out.was_live else 0
	if boss == "tailor":
		for p in objs:
			sim.tight[p.pocket] = maxf(TIGHTEST, sim.tight[p.pocket] * 0.8)
		if missed:
			var worst := sim.tight.find(sim.tight.min())
			sim.tight[worst] = minf(1.0, sim.tight[worst] / 0.8)
		sim.build_rails()
	elif boss == "undertaker":
		for p in objs:
			_bury(p.ball.start)
	elif boss == "pickpocket":
		if missed and not Run.charms.is_empty():
			stolen.append(Run.charms.pop_back())
			out.stolen = stolen[-1].id
		elif objs.size() >= 2 and not foul and not stolen.is_empty():
			out.returned = stolen[-1].id
			Run.charms.append(stolen.pop_back())
	if boss == "butcher" and missed:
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
			var showy: bool = sim.hopped or sim.bend > CURVE_MIN or sim.cue_rails_before > 0 \
				or sim.pots.any(func(p): return p.ball.num == 8 and p.rails > 0)
			if showy and Run.has("exit"):
				Run.cash += 6 * Run.count("exit")
				out.notes.append("GRAND EXIT: +$%d" % (6 * Run.count("exit")))
		elif breaking:
			out.eight = "golden"
			Run.cash += 8
			_respot_eight()
		elif live() and not foul:
			out.eight = "wrong" if called >= 0 else "uncalled"      # fluked in: no harm, but it doesn't count
			if called >= 0:
				_lose_soul(out)
			_respot_eight()
		elif live():
			out.eight = "spoiled"
			_respot_eight()
		else:
			out.eight = "early"
			_lose_soul(out)
			_respot_eight()

	if not out.was_live and live() and phase != Phase.WON:
		strokes = maxi(strokes, 4)
	for b in sim.balls:
		b.stirred = b.stirred or (not breaking and b.pos.distance_squared_to(b.start) > 0.0001)
	var c0 := sim.cue()
	roped = c0.active and (absf(c0.pos.x) > sim.hx - PoolSim.R - 0.12 or absf(c0.pos.y) > sim.hy - PoolSim.R - 0.12)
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
			_out_of_strokes(out)
		else:
			phase = Phase.AIM
			if boss == "twins":
				sim.cue_i = 1 - sim.cue_i
			_respot_cues()
			if sim.object_count() == 0 and not live():
				_rerack()
				out.rerack = true
			for b in sim.balls:
				b.rails = 0
			var bp := boss_phase
			_prepare_boss()
			out.phase_up = boss_phase > bp
			if boss == "you" and live():
				out.finale = not finale
				_finale()
			elif boss == "you" and not free:
				their_turn = true
			elif boss == "hustler" and missed and not live():
				their_turn = true
	else:
		Run.stats.tables += 1
	if phase != Phase.AIM:
		_leave_table()
	Run.changed.emit()
	return out


func _lose_soul(out: Dictionary) -> void:
	if Run.lose_soul():
		out.soul_lost = true
	else:
		out.notes.append("BURNT OFFERING: SOUL SPARED")


func _out_of_strokes(out: Dictionary) -> void:
	strokes = 0
	if out.eight != "wrong":      # that shot has already cost one
		_lose_soul(out)
	phase = Phase.ESCAPED if live() and Run.souls > 0 and not boss in ["scratch", "you"] else Phase.LOST     # no slipping past the last ones


## The table is settled, one way or another.
func _leave_table() -> void:
	while not stolen.is_empty():
		Run.charms.append(stolen.pop_back())
	if phase == Phase.WON:
		Run.bonus_strokes += mini(strokes, 3 * Run.count("leftovers"))
	if phase != Phase.LOST and not scratched:
		for c in Run.charms:
			if c.id == "clean":
				c.n += 1


## The Clockmaker's bell. Returns {soul_lost, notes} like a shot does.
func time_up() -> Dictionary:
	var out := {"soul_lost": false, "notes": [], "eight": ""}
	strokes -= 1
	if strokes <= 0:
		_out_of_strokes(out)
		_leave_table()
	Run.changed.emit()
	return out


func _respot_cues() -> void:
	for b in sim.balls:
		if b.num != 0 or b.active:
			continue
		b.active = true
		b.vel = Vector2.ZERO
		b.w = Vector3.ZERO
		b.pos = sim.find_free(Vector2(-sim.hx * 0.55, 0), b)
		if b == sim.cue():
			ball_in_hand = true
			kitchen = Run.strict


# --- Their turn: the Hustler and The One Who Missed ----------------------------------------

## They play their shot. Step `sim` until it stops, then call finish_theirs().
func their_go() -> Dictionary:
	their_turn = false
	phase = Phase.ROLLING
	var a := {}
	if boss == "you":
		var g := sim.add_ball(0, "shade", sim.find_free(last_shot.p))
		sim.cue_i = sim.balls.find(g)
		a = last_shot
	else:
		a = _her_aim()
	sim.static_charm = false
	return a


func strike_theirs(a: Dictionary) -> void:
	ball_in_hand = false
	kitchen = false
	sim.strike(a.d, a.v, a.s, a.l)


func finish_theirs() -> Dictionary:
	## {balls: [num], added, scratch, rerack}
	var out := {"balls": [], "added": 0, "scratch": false, "rerack": false}
	if boss == "you":
		sim.balls.remove_at(sim.cue_i)
		sim.cue_i = 0
	for p in sim.pots:
		if p.ball.num == 8:
			_respot_eight()
		elif p.ball.num != 0:
			out.balls.append(p.ball.num)
			out.added += ceili(base_debt * (10 + p.ball.num) / 250.0)
	debt += out.added
	out.scratch = not sim.cue().active
	_respot_cues()
	if sim.object_count() == 0:
		_rerack()
		out.rerack = true
	for b in sim.balls:
		b.stirred = b.stirred or b.pos.distance_squared_to(b.start) > 0.0001
		b.rails = 0
	sim.static_charm = Run.has("wire")
	phase = Phase.AIM
	Run.changed.emit()
	return out


func _her_aim() -> Dictionary:
	## Ruby takes the easiest pot on the table, and her hands aren't quite perfect. With nothing on, she rolls up to a ball.
	var c := sim.cue()
	var best := -INF
	var out := {"d": Vector2.RIGHT, "v": 9.0, "s": Vector2.ZERO, "l": 0.0}
	for b in sim.balls:
		if not b.active or b.num == 0 or b.num == 8:
			continue
		if best == -INF:
			out.d = (b.pos - c.pos).normalized()
		for i in 6:
			var td := (sim.pockets[i] - b.pos).normalized()
			var g := b.pos - td * PoolSim.R * 2.0
			var d := (g - c.pos).normalized()
			var cut := d.dot(td)
			if cut < 0.3:
				continue
			var h := sim.trace(c.pos, d, c)
			if h.kind != "ball" or h.ball != b or sim.trace(b.pos, td, b).kind != "pocket":
				continue
			var far := b.pos.distance_to(sim.pockets[i]) + g.distance_to(c.pos)
			var val := cut * 10.0 - far * 0.4
			if val > best:
				best = val
				out.d = d
				out.v = speed_for(clampf(0.42 + far * 0.012 / cut, 0.3, 0.9))
	out.d = out.d.rotated(rng.randfn(0.0, 0.009))
	return out


func _bury(p: Vector2) -> void:
	## A headstone where the ball stood, but never plugging a pocket.
	for k in sim.pockets:
		if p.distance_to(k) < 1.9:
			p = k + (Vector2.ZERO - k).normalized() * 1.9
	sim.things.append({"t": "stone", "p": sim.find_free(p), "r": 0.34})
	if sim.things.size() > STONES:
		sim.things.pop_front()


func _finale() -> void:
	## Everything goes but the 8: a foot from the pocket, straight in.
	finale = true
	for b in sim.balls:
		if b.num != 0 and b.num != 8:
			b.active = false
	var d := Vector2(1, -1).normalized()
	for q: Array in [[sim.eight(), 2.9], [sim.cue(), 7.6]]:
		q[0].active = true
		q[0].pos = sim.pockets[2] - d * q[1]
		q[0].vel = Vector2.ZERO
		q[0].w = Vector3.ZERO
	ball_in_hand = false
	kitchen = false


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
			if b.num == low_num: bp += 25 * ids.count("tooth")
			for id in ids:
				if id == "corner" and not side: bp += 10
				elif id == "stripes" and b.num > 8: bp += 12
			var sale := 1.0
			if boss == "auctioneer" and not breaking:
				sale = 2.0 if b.id == lot else 0.5
				bp = ceilf(bp * sale)
			pts += bp
			if sale == 2.0:
				beats.append({"text": "SOLD! x2", "pts": 0, "pos": pos})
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
			for k in ids.count("flower") if not breaking and not b.stirred else 0:
				x *= 1.5
				beats.append({"text": "WALLFLOWER  x1.5", "x": 1.5, "charm": "flower"})
			if b.kind == "glass":
				x *= 2
				beats.append({"text": "GLASS  x2", "x": 2.0, "pos": pos})
			elif b.kind == "blood":
				x *= 3
				beats.append({"text": "BLOOD  x3", "x": 3.0, "pos": pos})
		var suit := 1 if b.num < 8 else 2
		if last_suit == 3 - suit:
			for k in ids.count("hymn"):
				mult += 3
				beats.append({"text": "HYMN SHEET  +3 MULT", "mult": 3, "charm": "hymn"})
		last_suit = suit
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
			var jm := JUMP_MULT + 4 * ids.count("stilts")
			mult += jm
			tricks += 1
			beats.append({"text": "JUMP  +%d MULT" % jm, "mult": jm})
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
			"steady": add = 2 if soft and not breaking else 0
			"rope": add = 4 if roped else 0
			"coat": add = Run.coat_mult()
			"goods": add = Run.goods_mult()
			"skeleton": add = Run.skeleton_mult()
			"cinders":
				if cinders > 0:
					pts += cinders * 15
					beats.append({"text": "CINDERS  +%d" % (cinders * 15), "pts": cinders * 15, "charm": id})
			"domino": xx = 2.0 if not breaking and objs.any(func(p): return p.combo) else 1.0
			"corkscrew": xx = 2.0 if not breaking and sim.first_contact >= 0 and sim.bend > CURVE_MIN else 1.0
			"feet": xx = 2.0 if cold else 1.0
			"clean": xx = Run.clean_x()
			"edge":
				if edge > 0:
					edge -= 1
					xx = 2.5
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
	cinders = 0
	cold = false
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
		"auctioneer":
			lot = -1
			var up := sim.balls.filter(func(b): return b.active and b.num != 0 and b.num != 8)
			if not breaking and not up.is_empty():
				lot = up[rng.randi_range(0, up.size() - 1)].id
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
		if Run.cash < 0:
			p.base -= 1
		p.over = clampi(int(4.0 * (float(score) / debt - 1.0)), 0, 5)
	if phase != Phase.WON or score < debt:      # Early Grave: you left without settling up
		p = {"base": 0, "strokes": 0, "over": 0}
	return p
