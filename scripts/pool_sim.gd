class_name PoolSim
extends RefCounted
## Billiards physics on a plane. Knows nothing about rendering, score or rules,
## so it can run headless, be cloned for shot prediction, and be tested on its own.
## Sim (x, y) maps to world (x, 0, z).

const R := 0.36
const MU_SLIDE := 19.0      # sliding deceleration, units/s^2
const MU_ROLL := 2.6        # rolling deceleration
const DRAG := 0.09          # speed-proportional loss, keeps breaks from lasting forever
const BALL_E := 0.95
const RAIL_E := 0.76
const MAX_SPEED := 62.0
const STEP_DIST := 0.13
const GRAVITY := 124.0      # 9.81 m/s^2 at this scale (a ball is 57 mm across)
const CREEP := 0.6          # slower than this and a ball is only drifting
const RAIL_H := 0.42        # how high a ball must be to clear a cushion

class Ball extends RefCounted:
	var id := 0
	var num := 0            # 0 = cue ball, 8 = the eight
	var kind := "plain"
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var w := Vector3.ZERO
	var mass := 1.0
	var active := true
	var z := 0.0            # height above the cloth; only a jumping cue ball leaves it
	var vz := 0.0
	var basis := Basis()
	var burning := false
	var stirred := false    # has moved since the break
	var spent := false      # one-shot powers (bomb, twin) already used on this table
	var deck_index := -1    # which slot of the player's rack this came from
	# per-shot tracking
	var rails := 0
	var bumps := 0
	var portals := 0
	var hit_by_cue := false
	var start := Vector2.ZERO
	var portal_cd := 0.0
	var peak_hit := 0.0

	func copy() -> Ball:
		var b := Ball.new()
		b.id = id; b.num = num; b.kind = kind; b.pos = pos; b.vel = vel; b.w = w
		b.mass = mass; b.active = active; b.basis = basis; b.burning = burning
		b.spent = spent; b.deck_index = deck_index; b.start = start
		b.rails = rails; b.bumps = bumps; b.portals = portals
		b.z = z; b.vz = vz
		b.stirred = stirred
		b.hit_by_cue = hit_by_cue; b.portal_cd = portal_cd; b.peak_hit = peak_hit
		return b

class Seg extends RefCounted:
	var a: Vector2
	var b: Vector2
	var n: Vector2
	var jaw := false
	func _init(p: Vector2, q: Vector2, normal: Vector2, is_jaw := false) -> void:
		a = p; b = q; n = normal; jaw = is_jaw

var hx := 12.0
var hy := 6.0
var balls: Array[Ball] = []
var segs: Array[Seg] = []
var pockets: Array[Vector2] = []
var pocket_r: Array[float] = []
var closed: Array[bool] = []
var pocket_scale := 1.0
var tight: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]     # each pocket on its own (the Tailor stitches them up)
var rail_e := RAIL_E

# Obstacles: {t: bumper|pillar|stone|ice|tar|web|portal|mill|well, p: Vector2, r: float, ...}
var things: Array[Dictionary] = []
var tilt := Vector2.ZERO

var events: Array[Dictionary] = []
var pots: Array[Dictionary] = []
var time := 0.0
var moving := false
var first_contact := -1
var cue_rails_before := 0
var eight_touched := false
var cue_i := 0              # which of `balls` is the cue ball this shot; the Twins have two
var masse_k := 1.0          # how hard a raised cue bends the ball
var masse := 0.0            # strength of the curve put on this shot
var bend := 0.0             # how far the cue ball strayed from its line before contact
var hopped := false         # the cue ball cleared something in the air before contact
var off_table := false
var _dir0 := Vector2.RIGHT
var next_hit_explodes := false
var siren := false
var static_charm := false
var zaps := 0
var creep := 0.0            # how long nothing has moved faster than a drift
var quiet := false          # prediction clones skip event bookkeeping
var _next_id := 0
var _pending: Array[Ball] = []


func setup(half_x: float, half_y: float, p_scale := 1.0) -> void:
	hx = half_x
	hy = half_y
	pocket_scale = p_scale
	build_rails()


func build_rails() -> void:
	segs.clear()
	pockets = [Vector2(-hx - 0.28, -hy - 0.28), Vector2(0, -hy - 0.62), Vector2(hx + 0.28, -hy - 0.28),
		Vector2(-hx - 0.28, hy + 0.28), Vector2(0, hy + 0.62), Vector2(hx + 0.28, hy + 0.28)]
	pocket_r = []
	for i in 6:
		pocket_r.append((0.78 if i % 3 == 1 else 0.86) * pocket_scale * tight[i])
	if closed.size() != 6:
		closed = [false, false, false, false, false, false]
	for sy: float in [-1.0, 1.0]:
		var y := hy * sy
		var n := Vector2(0, -sy)
		var row := 0 if sy < 0.0 else 3
		var s := 0.92 * pocket_scale * tight[row + 1]      # side pocket half gap
		for sx: float in [-1.0, 1.0]:
			var g := 1.12 * pocket_scale * tight[row + (0 if sx < 0.0 else 2)]      # corner gap along each rail
			var x0 := s * sx
			var x1 := (hx - g) * sx
			segs.append(Seg.new(Vector2(x0, y), Vector2(x1, y), n))
			segs.append(_jaw(Vector2(x0, y), Vector2(x0 - 0.22 * sx, y + 0.9 * sy), Vector2(-sx, 0)))
			segs.append(_jaw(Vector2(x1, y), Vector2(x1 + 0.72 * sx, y + 0.9 * sy), Vector2(sx, -sy)))
	for sx: float in [-1.0, 1.0]:
		var x := hx * sx
		var col := 0 if sx < 0.0 else 2
		segs.append(Seg.new(Vector2(x, -(hy - 1.12 * pocket_scale * tight[col])), Vector2(x, hy - 1.12 * pocket_scale * tight[col + 3]), Vector2(-sx, 0)))
		for sy: float in [-1.0, 1.0]:
			var g := 1.12 * pocket_scale * tight[col + (0 if sy < 0.0 else 3)]
			segs.append(_jaw(Vector2(x, (hy - g) * sy), Vector2(x + 0.9 * sx, (hy - g + 0.72) * sy), Vector2(-sx, sy)))


func _jaw(a: Vector2, b: Vector2, side: Vector2) -> Seg:
	var n := (b - a).orthogonal().normalized()
	if n.dot(side) < 0.0:
		n = -n
	return Seg.new(a, b, n, true)


func add_ball(num: int, kind: String, pos: Vector2, deck_index := -1) -> Ball:
	var b := Ball.new()
	b.id = _next_id
	_next_id += 1
	b.num = num
	b.kind = kind
	b.pos = pos
	b.deck_index = deck_index
	b.mass = 2.4 if kind == "iron" else 1.0
	balls.append(b)
	return b


func cue() -> Ball:
	return balls[cue_i]


func eight() -> Ball:
	for b in balls:
		if b.num == 8:
			return b
	return null


## Stop the cue ball where it is.
func halt_cue() -> bool:
	var c := cue()
	if not moving or not c.active or c.z > 0.0 or c.vel == Vector2.ZERO:
		return false
	c.vel = Vector2.ZERO
	c.w = Vector3.ZERO
	return true


func object_count() -> int:
	var c := 0
	for b in balls:
		if b.active and b.num != 0 and b.num != 8:
			c += 1
	return c


func clone() -> PoolSim:
	var s := PoolSim.new()
	s.hx = hx; s.hy = hy; s.pocket_scale = pocket_scale; s.rail_e = rail_e
	s.segs = segs; s.pockets = pockets; s.pocket_r = pocket_r
	s.closed = closed.duplicate()
	s.cue_i = cue_i; s.masse_k = masse_k
	s.tilt = tilt; s.siren = siren; s.static_charm = static_charm
	s.next_hit_explodes = next_hit_explodes
	s._next_id = _next_id
	for t in things:
		s.things.append(t.duplicate())
	for b in balls:
		s.balls.append(b.copy())
	s.quiet = true
	return s


func strike(dir: Vector2, speed: float, spin: Vector2, lift := 0.0) -> void:
	## spin.x: side english (-1..1), spin.y: +1 follow, -1 draw. lift: cue angle in degrees.
	## A raised cue tips sidespin over, so the ball curves; struck near the centre, it jumps instead.
	begin_shot()
	var c := cue()
	dir = dir.normalized()
	_dir0 = dir
	var up := sin(deg_to_rad(clampf(lift, 0.0, 80.0)))
	c.vel = dir * speed
	var roll := speed / R * 1.25 * spin.y
	masse = clampf(spin.x * up * 2.5, -2.5, 2.5) * masse_k
	# rolling forward means w = (vz, *, -vx) / R
	c.w = Vector3(dir.y * roll, -spin.x * speed / R * 0.9, -dir.x * roll) + Vector3(dir.x, 0, dir.y) * masse * speed / R
	if lift > 12.0:
		c.vz = speed * up * 0.63 * clampf(1.0 - absf(spin.x) * 1.8, 0.0, 1.0)


func begin_shot() -> void:
	time = 0.0
	moving = true
	first_contact = -1
	cue_rails_before = 0
	eight_touched = false
	masse = 0.0
	bend = 0.0
	hopped = false
	off_table = false
	zaps = 0
	creep = 0.0
	pots.clear()
	for b in balls:
		b.rails = 0; b.bumps = 0; b.portals = 0
		b.hit_by_cue = false
		b.start = b.pos
		b.portal_cd = 0.0
		b.z = 0.0
		b.vz = 0.0
		b.peak_hit = 0.0


func max_speed() -> float:
	var m := 0.0
	for b in balls:
		if b.active:
			m = maxf(m, b.vel.length_squared() + b.vz * b.vz)
	return sqrt(m)


func advance(dt: float) -> void:
	if not moving:
		return
	var n := clampi(ceili(max_speed() * dt / STEP_DIST), 2, 18)
	var h := dt / n
	for i in n:
		_substep(h)
		if not moving:
			break


func _substep(h: float) -> void:
	time += h
	var any := false
	var live: Array[Ball] = []
	for b in balls:
		if b.active:
			live.append(b)
	var vmax := 0.0
	for b in live:
		if b.z > 0.0 or b.vz > 0.0:
			_fly(b, h)
			any = true
		elif b.vel != Vector2.ZERO or b.w != Vector3.ZERO:
			_move(b, h)
			if b.num == 0 and first_contact < 0 and masse != 0.0 and b.rails + b.portals == 0:
				bend = maxf(bend, absf((b.pos - b.start).cross(_dir0)))
			if b.vel != Vector2.ZERO:
				any = true
				vmax = maxf(vmax, absf(b.vel.x) + absf(b.vel.y))
	# A pull can keep balls circling for ever. Once they all only drift, let the cloth win.
	creep = 0.0 if vmax > CREEP or live.any(func(b): return b.z > 0.0) else creep + h
	for t in things:
		if t.t == "mill":
			var f := clampf(vmax / 4.0, 0.0, 1.0) * clampf(1.0 - (time - 7.0) / 3.0, 0.0, 1.0)
			t.spin = t.w * f
			t.ang = fposmod(t.ang + t.spin * h, TAU)
	# ball-ball
	var cnt := live.size()
	const D2 := 4.0 * R * R
	for i in cnt:
		var a := live[i]
		for j in range(i + 1, cnt):
			var b := live[j]
			var d := b.pos - a.pos
			if d.x > 0.72 or d.x < -0.72 or d.y > 0.72 or d.y < -0.72:
				continue
			var dz := b.z - a.z
			if d.length_squared() + dz * dz < D2:
				if dz == 0.0:
					_collide(a, b, d)
				else:
					_collide_air(a, b, Vector3(d.x, d.y, dz))
	for b in live:
		if b.active and (b.vel != Vector2.ZERO or b.z > 0.0):
			_statics(b, h)
	if not _pending.is_empty():
		balls.append_array(_pending)
		_pending.clear()
		any = true
	moving = any


func _fly(b: Ball, h: float) -> void:
	b.vz -= GRAVITY * h
	b.z += b.vz * h
	b.pos += b.vel * h
	if b.portal_cd > 0.0:
		b.portal_cd -= h
	if not quiet:
		var wl := b.w.length()
		if wl > 0.01:
			b.basis = Basis(b.w / wl, wl * h) * b.basis
	if b.num == 0 and first_contact < 0 and not hopped and b.z > 0.25:
		for t in things:
			if t.t in ["ice", "tar", "web"] and b.pos.distance_squared_to(t.p) < t.r * t.r:
				hopped = true
		for o in balls:
			if o != b and o.active and o.pos.distance_squared_to(b.pos) < R * R:
				hopped = true
	if b.z <= 0.0:
		if b.vz < -1.0:
			_event({"t": "land", "p": b.pos, "v": -b.vz, "a": b.id})
		b.z = 0.0
		b.vz = -b.vz * 0.42 if b.vz < -6.0 else 0.0


func _fall_off(b: Ball) -> void:
	## Left the table through the air.
	_event({"t": "off", "p": b.pos, "v": b.vel.length(), "a": b.id})
	b.active = false
	b.vel = Vector2.ZERO
	b.w = Vector3.ZERO
	b.z = 0.0
	b.vz = 0.0
	if b.num == 0:
		off_table = true


func _move(b: Ball, h: float) -> void:
	var v := b.vel
	var spd := v.length()
	var fric := 1.0
	var accel := Vector2.ZERO
	if b.kind == "frost":
		fric = 0.35
	for t in things:
		match t.t:
			"ice":
				if b.pos.distance_squared_to(t.p) < t.r * t.r:
					fric *= 0.12
			"tar", "web":
				if b.pos.distance_squared_to(t.p) < t.r * t.r:
					fric *= 4.0 if t.t == "tar" else 6.0
			"well":
				if spd > 0.0:
					var d: Vector2 = t.p - b.pos
					var l := d.length()
					if l < t.r and l > 0.01:
						accel += d / l * t.g * minf(l / 1.2, 1.0) * (1.0 - l / t.r * 0.6)
	if spd > 0.0:
		accel += tilt
		if b.kind == "lode" or siren:
			var best := 1e9
			var bp := Vector2.ZERO
			for i in pockets.size():
				if not closed[i]:
					var d2 := b.pos.distance_squared_to(pockets[i])
					if d2 < best:
						best = d2
						bp = pockets[i]
			var reach := 5.5 if siren else 3.6
			if best < reach * reach and not (siren and (b.num == 0 or b.num == 8)):
				accel += (bp - b.pos).normalized() * (9.0 if siren else 11.0)
	# Long shots get steadily heavier so nothing rolls forever.
	if time > 9.0:
		fric *= 1.0 + (time - 9.0) * 0.8
	if creep > 0.5:
		accel = Vector2.ZERO
		fric = maxf(fric, 1.0)
	var u := Vector2(v.x + b.w.z * R, v.y - b.w.x * R)
	var ul := u.length()
	var slide := MU_SLIDE * minf(fric, 3.0)
	if ul > 3.5 * slide * h:
		var a := -u / ul * slide
		b.vel += a * h
		b.w.x -= 2.5 / R * a.y * h
		b.w.z += 2.5 / R * a.x * h
		b.vel += accel * h
		b.vel *= 1.0 - DRAG * fric * h
	else:
		var dec := (MU_ROLL + DRAG * spd * 2.0) * fric * h
		v = v + accel * h
		spd = v.length()
		if spd <= dec or (spd < 0.09 and accel.length() < MU_ROLL * fric):
			v = Vector2.ZERO
			b.w.y = 0.0
		else:
			v *= (spd - dec) / spd
		b.vel = v
		b.w.x = v.y / R
		b.w.z = -v.x / R
	b.w.y = move_toward(b.w.y, 0.0, 28.0 * h)
	b.pos += b.vel * h
	if b.portal_cd > 0.0:
		b.portal_cd -= h
	if not quiet:
		var wl := b.w.length()
		if wl > 0.01:
			b.basis = Basis(b.w / wl, wl * h) * b.basis


func _collide_air(a: Ball, b: Ball, d: Vector3) -> void:
	## One ball is in the air: same impulse, along the true line of centres.
	if (a.kind == "ghost" and b.num != 0) or (b.kind == "ghost" and a.num != 0):
		return
	var flat := Vector2(d.x, d.y)
	var l := d.length()
	var n := d / l
	var va := Vector3(a.vel.x, a.vel.y, a.vz)
	var vb := Vector3(b.vel.x, b.vel.y, b.vz)
	var rel := (va - vb).dot(n)
	# lift the upper ball clear of the overlap
	var top := a if a.z > b.z else b
	top.z += (2.0 * R - l) * absf(n.z)
	if rel <= 0.0:
		return
	var j := (1.0 + BALL_E) * rel / (1.0 / a.mass + 1.0 / b.mass)
	va -= n * j / a.mass
	vb += n * j / b.mass
	for x: Array in [[a, va], [b, vb]]:
		x[0].vel = Vector2(x[1].x, x[1].y)
		x[0].vz = x[1].z if x[0].z > 0.0 else 0.0   # the slate stops a grounded ball going down
	_contact(a, b, flat.normalized() if flat.length() > 0.001 else Vector2.RIGHT, rel)


func _collide(a: Ball, b: Ball, d: Vector2) -> void:
	# Ghosts only feel the cue ball.
	if (a.kind == "ghost" and b.num != 0) or (b.kind == "ghost" and a.num != 0):
		return
	var l := d.length()
	var n := d / l if l > 0.0001 else Vector2.RIGHT
	var pen := 2.0 * R - l
	var im := 1.0 / a.mass + 1.0 / b.mass
	a.pos -= n * pen * (1.0 / a.mass) / im
	b.pos += n * pen * (1.0 / b.mass) / im
	var rel := (a.vel - b.vel).dot(n)
	if rel <= 0.0:
		return
	var e := BALL_E if rel > 0.6 else 0.5
	var j := (1.0 + e) * rel / im
	a.vel -= n * j / a.mass
	b.vel += n * j / b.mass
	_contact(a, b, n, rel)


func _contact(a: Ball, b: Ball, n: Vector2, rel: float) -> void:
	## Everything that happens because two balls touched.
	a.peak_hit = maxf(a.peak_hit, rel)
	b.peak_hit = maxf(b.peak_hit, rel)
	if a.num == 0 or b.num == 0:
		var o := b if a.num == 0 else a
		o.hit_by_cue = true
		if first_contact < 0:
			first_contact = o.id
	if (a.num == 8 or b.num == 8):
		eight_touched = true
	if a.kind == "ember" and b.num != 0 and b.num != 8:
		b.burning = true
	if b.kind == "ember" and a.num != 0 and a.num != 8:
		a.burning = true
	_event({"t": "hit", "p": (a.pos + b.pos) * 0.5, "v": rel, "a": a.id, "b": b.id})
	if next_hit_explodes and rel > 2.0:
		next_hit_explodes = false
		explode((a.pos + b.pos) * 0.5, 24.0, 5.5)
	for x: Ball in [a, b]:
		if x.spent or rel < 3.0:
			continue
		if x.kind == "bomb":
			x.spent = true
			explode(x.pos, 20.0, 4.6)
		elif x.kind == "twin":
			x.spent = true
			var t := x.copy()
			t.id = _next_id
			_next_id += 1
			var side := n.orthogonal()
			t.pos = clamp_inside(x.pos + side * R * 2.02)
			t.vel = x.vel.rotated(0.35) if x.vel != Vector2.ZERO else side * rel * 0.3
			x.vel = x.vel.rotated(-0.35)
			_pending.append(t)
			_event({"t": "twin", "p": x.pos, "v": rel, "a": x.id, "b": t.id})


func explode(p: Vector2, force: float, radius: float) -> void:
	_event({"t": "boom", "p": p, "v": force, "r": radius})
	for b in balls:
		if not b.active:
			continue
		var d := b.pos - p
		var l := d.length()
		if l < radius:
			var dir := d / l if l > 0.05 else Vector2.RIGHT.rotated(b.id)
			b.vel += dir * force * (1.0 - l / radius) / b.mass
	moving = true


func _bounce(b: Ball, n: Vector2, e: float, surf := Vector2.ZERO) -> float:
	var rv := b.vel - surf
	var vn := rv.dot(n)
	if vn >= 0.0:
		return 0.0
	b.vel -= n * vn * (1.0 + e)
	# English: friction between cushion and the spinning ball.
	var t := n.orthogonal()
	var rc := -n * R
	var ut := (rv + Vector2(b.w.y * rc.y, -b.w.y * rc.x)).dot(t)
	var lim := 0.22 * (1.0 + e) * -vn
	var jt := clampf(-ut * 2.0 / 7.0, -lim, lim)
	b.vel += t * jt
	var imp := t * jt
	b.w.y += (rc.y * imp.x - rc.x * imp.y) * 2.5 / (R * R)
	# The nose of the cushion scrubs most of the roll off.
	var vx := b.vel / R
	b.w.x = lerpf(b.w.x, vx.y, 0.7)
	b.w.z = lerpf(b.w.z, -vx.x, 0.7)
	return -vn


func _statics(b: Ball, _h: float) -> void:
	if b.z > 0.0:
		var out := Vector2(absf(b.pos.x) - hx, absf(b.pos.y) - hy)
		if maxf(out.x, out.y) > 1.6:
			_fall_off(b)
			return
		if b.z >= RAIL_H:
			_obstacles(b)
			return
		if maxf(out.x, out.y) > 0.35:
			for i in pockets.size():
				if not closed[i] and b.pos.distance_to(pockets[i]) < pocket_r[i]:
					_pot(b, i)
					return
			_fall_off(b)
			return
	# pockets
	for i in pockets.size():
		var d := b.pos - pockets[i]
		if closed[i]:
			var rr := 0.95 * pocket_scale + R
			if d.length_squared() < rr * rr:
				var n := d.normalized()
				b.pos = pockets[i] + n * rr
				var sp := _bounce(b, n, 0.7)
				if sp > 0.0:
					_event({"t": "gate", "p": b.pos, "v": sp, "a": b.id})
			continue
		if d.length_squared() < pocket_r[i] * pocket_r[i]:
			_pot(b, i)
			return
	if absf(b.pos.x) > hx + 1.6 or absf(b.pos.y) > hy + 1.7:
		_pot(b, _nearest_open(b.pos))
		return
	# cushions; only worth testing near the edge
	if absf(b.pos.x) > hx - R or absf(b.pos.y) > hy - R:
		for s in segs:
			var ab := s.b - s.a
			var t := clampf((b.pos - s.a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var q := s.a + ab * t
			var d := b.pos - q
			var side := d.dot(s.n)
			var n := s.n
			var dist := side
			if t <= 0.0 or t >= 1.0:
				dist = d.length()
				if dist >= R or dist < 0.0001:
					continue
				n = d / dist
			elif side >= R or side < -0.9:
				continue
			b.pos += n * (R - dist)
			var sp := _bounce(b, n, rail_e)
			if sp > 0.4:
				if not s.jaw:
					b.rails += 1
					if b.num == 0 and first_contact < 0:
						cue_rails_before += 1
				_event({"t": "rail", "p": b.pos, "v": sp, "a": b.id})
	_obstacles(b)


func _obstacles(b: Ball) -> void:
	for th in things:
		match th.t:
			"bumper", "pillar", "stone":
				var d: Vector2 = b.pos - th.p
				var rr: float = th.r + R
				if d.length_squared() < rr * rr:
					var n := d.normalized()
					b.pos = th.p + n * rr
					var sp := _bounce(b, n, 0.8)
					if sp > 0.0:
						if th.t == "bumper" and sp > 1.0:
							var out := b.vel.dot(n)
							b.vel += n * (maxf(out, 15.0) - out)
							b.bumps += 1
						if b.num == 0 and first_contact < 0 and sp > 0.4:
							cue_rails_before += 1
						_event({"t": "bumper" if th.t == "bumper" else "pillar", "p": th.p + n * th.r, "v": sp, "a": b.id, "at": th.p})
			"portal":
				if b.z < 0.2 and b.portal_cd <= 0.0 and b.pos.distance_squared_to(th.p) < th.r * th.r:
					_event({"t": "portal", "p": th.p, "v": 1.0, "a": b.id})
					b.pos = th.to
					b.portal_cd = 0.6
					b.portals += 1
					_event({"t": "portal", "p": th.to, "v": 1.0, "a": b.id})
			"mill":
				var ax := Vector2.from_angle(th.ang)
				var rel: Vector2 = b.pos - th.p
				var along := clampf(rel.dot(ax), -th.r, th.r)
				var d := rel - ax * along
				var rr := 0.2 + R
				if d.length_squared() < rr * rr:
					var n := d.normalized() if d.length_squared() > 0.0001 else ax.orthogonal()
					b.pos += n * (rr - d.length())
					var sv: Vector2 = (ax * along).orthogonal() * -th.get("spin", 0.0)
					var sp := _bounce(b, n, 0.7, sv)
					if sp > 0.6:
						_event({"t": "pillar", "p": b.pos, "v": sp, "a": b.id, "at": th.p})
	# A mill arm can also catch a resting ball: handled because resting balls near it are woken here.
	for th in things:
		if th.t == "mill" and th.get("spin", 0.0) > 0.01:
			_mill_sweep(th)


func _mill_sweep(th: Dictionary) -> void:
	var ax := Vector2.from_angle(th.ang)
	for b in balls:
		if not b.active or b.vel != Vector2.ZERO:
			continue
		var rel: Vector2 = b.pos - th.p
		var along := clampf(rel.dot(ax), -th.r, th.r)
		var d := rel - ax * along
		if d.length_squared() < 0.56 * 0.56:
			var n := d.normalized() if d.length_squared() > 0.0001 else ax.orthogonal()
			b.vel = n * absf(th.spin * along) * 1.1 + n * 0.3


func _nearest_open(p: Vector2) -> int:
	var best := 0
	var bd := 1e9
	for i in pockets.size():
		if closed[i]:
			continue
		var d := p.distance_squared_to(pockets[i])
		if d < bd:
			bd = d
			best = i
	return best


func _pot(b: Ball, i: int) -> void:
	var speed := b.vel.length()
	b.active = false
	b.z = 0.0
	b.vz = 0.0
	pots.append({"ball": b, "pocket": i, "rails": b.rails, "bumps": b.bumps, "portals": b.portals,
		"combo": not b.hit_by_cue and b.num != 0, "dist": b.start.distance_to(pockets[i]), "t": time})
	b.vel = Vector2.ZERO
	b.w = Vector3.ZERO
	_event({"t": "pot", "p": pockets[i], "v": speed, "a": b.id, "pocket": i})
	if static_charm and zaps < 2 and b.num != 0 and b.num != 8:
		zaps += 1
		_zap(pockets[i])


func _zap(from: Vector2) -> void:
	## Live Wire charm: jolt the nearest ball toward its nearest open pocket.
	var best: Ball = null
	var bd := 1e9
	for b in balls:
		if b.active and b.num != 0 and b.num != 8:
			var d := b.pos.distance_squared_to(from)
			if d < bd:
				bd = d
				best = b
	if best:
		var p := pockets[_nearest_open(best.pos)]
		best.vel += (p - best.pos).normalized() * 11.0
		_event({"t": "zap", "p": from, "to": best.pos, "v": 11.0, "a": best.id})


func _event(e: Dictionary) -> void:
	if not quiet:
		e["time"] = time
		events.append(e)


func clamp_inside(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, -hx + R, hx - R), clampf(p.y, -hy + R, hy - R))


func is_free(p: Vector2, ignore: Ball = null) -> bool:
	if absf(p.x) > hx - R - 0.01 or absf(p.y) > hy - R - 0.01:
		return false
	for b in balls:
		if b != ignore and b.active and b.pos.distance_squared_to(p) < 4.02 * R * R:
			return false
	for t in things:
		if t.t in ["bumper", "pillar", "stone", "portal"] and t.p.distance_to(p) < t.r + R + 0.02:
			return false
		if t.t == "mill" and t.p.distance_to(p) < t.r + R + 0.25:
			return false
	return true


func find_free(p: Vector2, ignore: Ball = null) -> Vector2:
	p = clamp_inside(p)
	if is_free(p, ignore):
		return p
	for ring in range(1, 40):
		for k in 16:
			var q := p + Vector2.from_angle(TAU * k / 16.0) * ring * 0.3
			if is_free(q, ignore):
				return q
	return p


# --- Aim prediction -----------------------------------------------------------

func _ray_circle(o: Vector2, d: Vector2, c: Vector2, r: float) -> float:
	var m := o - c
	var b := m.dot(d)
	var cc := m.length_squared() - r * r
	if cc > 0.0 and b > 0.0:
		return INF
	var disc := b * b - cc
	if disc < 0.0:
		return INF
	var t := -b - sqrt(disc)
	return t if t >= 0.0 else INF


func probe(dir: Vector2, speed: float, spin: Vector2, lift: float, reach: float) -> Dictionary:
	## Follows only the cue ball through the real physics until it touches a ball.
	## Returns {pts, zs, ball (or null), n, pocket (-1 if none), off}
	var s := clone()
	var c := s.cue()
	s.balls.assign([c])
	s.cue_i = 0
	s.strike(dir, speed, spin, lift)
	var out := {"pts": [c.pos], "zs": [0.0], "ball": null, "n": Vector2.ZERO, "pocket": -1, "off": false}
	var gone := 0.0
	var last := c.pos
	for i in 420:
		s.advance(1.0 / 240.0)
		if not c.active:
			out.off = s.off_table
			if not s.pots.is_empty():
				out.pocket = s.pots[0].pocket
				out.pts.append(pockets[out.pocket])
				out.zs.append(0.0)
			break
		for b in balls:
			if b.id == c.id or not b.active:
				continue
			var d := b.pos - c.pos
			if d.length_squared() + c.z * c.z < 4.0 * R * R:
				# step back to the moment of contact
				var v := c.vel.normalized()
				if c.z == 0.0 and v != Vector2.ZERO:
					var t := _ray_circle(c.pos - v * 1.2, v, b.pos, 2.0 * R)
					if t < 1.3:
						c.pos += v * (t - 1.2)
				out.ball = b
				out.n = (b.pos - c.pos).normalized()
				break
		if out.ball or c.pos.distance_squared_to(out.pts[-1]) > 0.02:
			gone += c.pos.distance_to(last)
			last = c.pos
			out.pts.append(c.pos)
			out.zs.append(c.z)
		if out.ball or not s.moving or gone > reach:
			break
	return out


func trace(o: Vector2, d: Vector2, ignore: Ball) -> Dictionary:
	## Sweeps a ball-sized circle. Returns {t, kind: ball|rail|pocket|none, ball, n}
	var best := {"t": 60.0, "kind": "none"}
	for b in balls:
		if b == ignore or not b.active:
			continue
		var t := _ray_circle(o, d, b.pos, 2.0 * R)
		if t < best.t:
			best = {"t": t, "kind": "ball", "ball": b, "n": (o + d * t - b.pos).normalized()}
	for i in pockets.size():
		var t := _ray_circle(o, d, pockets[i], pocket_r[i] if not closed[i] else 0.95 * pocket_scale + R)
		if t < best.t:
			if closed[i]:
				best = {"t": t, "kind": "rail", "n": (o + d * t - pockets[i]).normalized()}
			else:
				best = {"t": t, "kind": "pocket", "pocket": i}
	for s in segs:
		var dn := d.dot(s.n)
		if dn < -0.0001:
			var t := (R - (o - s.a).dot(s.n)) / dn
			if t >= -0.001 and t < best.t:
				var q := o + d * t
				var ab := s.b - s.a
				var k := (q - s.a).dot(ab) / ab.length_squared()
				if k >= 0.0 and k <= 1.0:
					best = {"t": maxf(t, 0.0), "kind": "rail", "n": s.n}
		var te := _ray_circle(o, d, s.a, R)
		if te < best.t:
			best = {"t": te, "kind": "rail", "n": (o + d * te - s.a).normalized()}
	for th in things:
		if th.t in ["bumper", "pillar", "stone"]:
			var t := _ray_circle(o, d, th.p, th.r + R)
			if t < best.t:
				best = {"t": t, "kind": "rail", "n": (o + d * t - th.p).normalized()}
		elif th.t == "portal":
			var t := _ray_circle(o, d, th.p, th.r)
			if t < best.t:
				best = {"t": t, "kind": "portal", "to": th.to}
	return best
