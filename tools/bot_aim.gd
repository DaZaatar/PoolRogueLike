extends RefCounted
## Shared bot brain: returns [direction, power] for the current table.

static func think(tr: Object, err: float) -> Array:
	var sim: Object = tr.sim
	var c: Object = sim.cue()
	if tr.breaking:
		return [(Vector2(sim.hx * 0.45, 0) - c.pos).rotated(randf_range(-0.02, 0.02)), 1.0]
	var best := -1e9
	var bd := Vector2.RIGHT
	var bp := 0.5
	for b in sim.balls:
		if not b.active or b.num == 0 or (b.num == 8) != tr.live():
			continue
		for i in 6:
			if sim.closed[i]:
				continue
			var aim: Vector2 = sim.pockets[i]
			var td: Vector2 = (aim - b.pos).normalized()
			var g: Vector2 = b.pos - td * 0.72
			var d: Vector2 = (g - c.pos).normalized()
			var cut := d.dot(td)
			if cut < 0.2:
				continue
			var h: Dictionary = sim.trace(c.pos, d, c)
			if h.kind != "ball" or h.ball != b:
				continue
			var h2: Dictionary = sim.trace(b.pos, td, b)
			var dist: float = b.pos.distance_to(aim)
			var val: float = cut * 10.0 - dist * 0.5 - g.distance_to(c.pos) * 0.25
			if h2.kind != "pocket":
				val -= 8.0
			if val > best:
				best = val
				bd = d
				if tr.live(): tr.call_pocket(i)      # only does anything under strict rules
				bp = clampf(0.42 + (dist + g.distance_to(c.pos)) * 0.012 / cut, 0.3, 0.9)
	if best < -1e8:
		var b: Object = sim.eight()
		for o in sim.balls:
			if o.active and o.num != 0 and o.num != 8:
				b = o
		bd = b.pos - c.pos
	return [bd.normalized().rotated(randfn(0.0, err)), bp]
