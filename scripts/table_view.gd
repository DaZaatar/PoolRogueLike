class_name TableView
extends Node2D
## Flat, printed presentation of a PoolSim: the table from above, balls, cue, guides and effects.
## Draws in sheet coordinates (1920 x 1080). One table unit is `s` pixels.

const KIND_IDS := {"plain": 0, "gold": 1, "iron": 2, "frost": 3, "rubber": 4, "lode": 5, "ember": 6, "bomb": 7,
	"twin": 8, "ghost": 9, "glass": 10, "echo": 11, "blood": 12, "dash": 13, "shade": 14}
const CENTER := Vector2(1130, 444)
const HALF := Vector2(13.3, 7.3)      # table size in units, wood included, for a full-size table

class Pen extends Node2D:
	## A layer whose drawing is a callback on the view.
	var f: Callable
	func _init(cb: Callable) -> void:
		f = cb
	func _draw() -> void:
		f.call(self)

var sim: PoolSim
var act := 0
var s := 58.0
var shake := 0.0
var heat := 0
var cue_visible := false
var _table: Pen
var _things: Pen
var _shadows: Pen
var _guide: Pen
var _balls: Node2D
var _gates: Pen
var _cue: Pen
var _fx: Pen
var _nodes := {}
var _g: Array = []
var _bits: Array = []
var _rings: Array = []
var _gate_h: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var called := -1                      # pocket named for the 8
var lot := -1                         # id of the ball up for auction
var clock := -1.0                     # seconds left on this shot, or below 0 for no clock
var clock_full := 20.0
var lamp := 0.0                       # how far the lamp reaches; 0 when the lights are on
var _lamp_box: Control
var _lamp: Pen
var _bumped := {}
var _awake := false
var _c := {}                          # how to draw the cue


func _ready() -> void:
	_table = _pen(_draw_table)
	_things = _pen(_draw_things)
	_shadows = _pen(_draw_shadows)
	_guide = _pen(_draw_guide)
	_balls = Node2D.new()
	add_child(_balls)
	_lamp_box = Control.new()
	_lamp_box.clip_contents = true
	_lamp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lamp_box)
	_lamp = Pen.new(_draw_lamp)
	_lamp_box.add_child(_lamp)
	_gates = _pen(_draw_gates)
	_cue = _pen(_draw_cue)
	_fx = _pen(_draw_fx)


func _pen(f: Callable) -> Pen:
	var p := Pen.new(f)
	add_child(p)
	return p


func build(state: PoolSim, act_i: int) -> void:
	sim = state
	act = act_i
	s = 58.0 * minf(HALF.x / (sim.hx + 1.3), HALF.y / (sim.hy + 1.3))
	for id in _nodes:
		_nodes[id].queue_free()
	_nodes.clear()
	_bits.clear()
	_rings.clear()
	_awake = false
	lot = -1
	clock = -1.0
	lamp = 0.0
	_lamp_box.visible = false
	_lamp_box.position = at(Vector2(-sim.hx, -sim.hy))
	_lamp_box.size = Vector2(sim.hx, sim.hy) * 2 * s
	_lamp.position = -_lamp_box.position
	for i in 6:
		_gate_h[i] = 1.0 if sim.closed[i] else 0.0
	guide_clear()
	hide_cue()
	_table.queue_redraw()
	rebuild_things()
	sync()


func at(p: Vector2) -> Vector2:
	return CENTER + p * s


func mouse_on_table(mp: Vector2) -> Vector2:
	return (mp - (get_parent() as CanvasItem).get_global_transform().origin - CENTER) / s


func to_screen(p: Vector2) -> Vector2:
	return at(p)


# --- The table ---------------------------------------------------------------------------------

func _draw_table(c: Pen) -> void:
	if sim == null:
		return
	var h := Vector2(sim.hx + 1.3, sim.hy + 1.3) * s
	var wood: Color = [Data.RED, Data.INK, Data.RED][act]
	var out := Rect2(CENTER - h, h * 2)
	# the colour block is printed a touch out of register with the black
	_round(c, Rect2(out.position + Vector2(6, 5), out.size), 34, wood)
	_round_line(c, out, 34, Data.INK, 11)
	var felt := Rect2(at(Vector2(-sim.hx, -sim.hy)), Vector2(sim.hx, sim.hy) * 2 * s)
	if act == 1:
		c.draw_rect(felt.grow(9), Data.PAPER)
	c.draw_rect(Rect2(felt.position + Vector2(-3, 4), felt.size), Data.GREEN)
	c.draw_rect(felt, Data.INK, false, 8)
	if act == 2:     # flames licking along the wood
		for side: float in [-1.0, 1.0]:
			var x := -sim.hx + 1.4
			while x < sim.hx - 1.2:
				if absf(x) > 1.3:
					var b := at(Vector2(x, side * (sim.hy + 1.05)))
					c.draw_colored_polygon(PackedVector2Array([b + Vector2(-9, 0), b + Vector2(3, -26 * side), b + Vector2(9, 0)]), Data.INK)
				x += 0.42
	for i in range(1, 8):
		if i == 4:
			continue
		for y: float in [-1.0, 1.0]:
			_diamond(c, at(Vector2(sim.hx * (i - 4) / 4.0, y * (sim.hy + 0.65))))
	for i in [-1, 0, 1]:
		for x: float in [-1.0, 1.0]:
			_diamond(c, at(Vector2(x * (sim.hx + 0.65), sim.hy * i / 2.0)))
	c.draw_dashed_line(at(Vector2(-sim.hx / 2, -sim.hy)) + Vector2(0, 6), at(Vector2(-sim.hx / 2, sim.hy)) - Vector2(0, 6), Data.PAPER, 3, 14)
	for i in 6:
		if act == 1:
			c.draw_circle(at(sim.pockets[i]), sim.pocket_r[i] * s + 7, Data.PAPER, true, -1, true)
		c.draw_circle(at(sim.pockets[i]), sim.pocket_r[i] * s, Data.INK, true, -1, true)


func _diamond(c: CanvasItem, p: Vector2) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(6, 0), p + Vector2(0, 8), p + Vector2(-6, 0)]), Data.PAPER)


static func _corner_poly(r: Rect2, rad: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k: Array in [[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI / 2],
			[r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5]]:
		for i in 9:
			o.append(k[0] + Vector2.from_angle(k[1] + PI / 2 * i / 8.0) * rad)
	return o


func _round(c: CanvasItem, r: Rect2, rad: float, col: Color) -> void:
	c.draw_colored_polygon(_corner_poly(r, rad), col)


func _round_line(c: CanvasItem, r: Rect2, rad: float, col: Color, w: float) -> void:
	var p := _corner_poly(r, rad)
	p.append(p[0])
	c.draw_polyline(p, col, w, true)


func rebuild_things() -> void:
	_things.queue_redraw()
	_table.queue_redraw()


func set_lamp(r: float) -> void:
	lamp = r
	_lamp_box.visible = r > 0.0


func _draw_lamp(c: Pen) -> void:
	## Everything on the cloth past the lamplight, as one very thick ring.
	if sim == null or lamp <= 0.0:
		return
	var o := at(sim.cue().pos)
	var r := lamp * s
	const W := 2400.0
	c.draw_arc(o, r + W / 2, 0, TAU, 96, Data.INK, W, false)
	for i in 36:
		var d := Vector2.from_angle(TAU * i / 36.0)
		c.draw_colored_polygon(PackedVector2Array([o + d.rotated(-0.05) * (r + 2), o + d.rotated(0.05) * (r + 2), o + d * (r - (24 if i % 2 else 13))]), Data.INK)


func set_clock(left: float, full: float) -> void:
	clock = left
	clock_full = full
	_things.queue_redraw()


func _draw_clock(c: Pen) -> void:
	var o := at(Vector2.ZERO)
	var r := 2.6 * s
	var col := Data.RED if clock < 5.0 else Data.PAPER
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		c.draw_line(o + d * r * 1.1, o + d * r * (1.24 if i % 3 else 1.32), Color(Data.PAPER, 0.5), 5)
	c.draw_arc(o, r, -PI / 2, -PI / 2 + TAU * clampf(clock / clock_full, 0.0, 1.0), 72, col, 13, true)
	c.draw_string(Ui.font("league"), o + Vector2(-r, 52), str(ceili(clock)), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 150, Color(col, 0.8))


func _blob(p: Vector2, r: float, rough: float, n := 26) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var k := 1.0 + rough * (sin(a * 3 + p.x * 4.0) * 0.5 + sin(a * 7 + p.y * 5.0) * 0.5)
		o.append(at(p) + Vector2.from_angle(a) * r * s * k)
	return o


func _draw_things(c: Pen) -> void:
	if sim == null:
		return
	var P := Data.PAPER
	var K := Data.INK
	if clock >= 0.0:
		_draw_clock(c)
	if sim.tilt.length() > 0.1:       # arrows run downhill
		var d := sim.tilt.normalized()
		for i in range(-2, 3):
			for j in range(-1, 2):
				var p := at(Vector2(i * sim.hx * 0.38, j * sim.hy * 0.58))
				var q := p + d * 26
				c.draw_line(p - d * 26, q, Color(P, 0.55), 6)
				c.draw_colored_polygon(PackedVector2Array([q + d * 20, q + d.orthogonal() * 13, q - d.orthogonal() * 13]), Color(P, 0.55))
	for t in sim.things:
		var o := at(t.p)
		var r: float = t.r * s
		match t.t:
			"ice":
				# pale but see-through, so the aim line still reads across it
				var edge := _blob(t.p, t.r, 0.05)
				c.draw_colored_polygon(edge, Color(P, 0.42))
				edge.append(edge[0])
				c.draw_polyline(edge, P, 5, true)
				for i in 5:
					var y := (i - 2) * r * 0.34
					var x := sqrt(maxf(0.0, r * r * 0.72 - y * y))
					c.draw_line(o + Vector2(-x * 0.7, y + 12), o + Vector2(-x * 0.7 + x * (0.6 + 0.2 * (i % 3)), y - 12), P, 4)
			"tar":
				c.draw_colored_polygon(_blob(t.p, t.r, 0.09), K)
				for k: Vector2 in [Vector2(-0.4, -0.3), Vector2(0.3, 0.1), Vector2(-0.1, 0.45)]:
					c.draw_arc(o + k * r, r * 0.16, PI * 1.05, PI * 1.8, 10, P, 4, true)
			"web":
				for i in 9:
					c.draw_line(o, o + Vector2.from_angle(TAU * i / 9 + t.p.x) * r, P, 3)
				for k in 4:
					var pts := PackedVector2Array()
					for i in 19:
						pts.append(o + Vector2.from_angle(TAU * i / 18.0 + t.p.x) * r * (k + 1) / 4.2 * (1.0 if i % 2 == 0 else 0.86))
					c.draw_polyline(pts, P, 3, true)
			"portal":
				var col: Color = [Data.RED, P][t.c]
				c.draw_circle(o, r, K, true, -1, true)
				for k in 3:
					c.draw_arc(o, r * (0.88 - k * 0.27), k * 1.3, k * 1.3 + 5.2, 28, col, 5, true)
			"well":
				for k in 3:
					var pts := PackedVector2Array()
					for i in 60:
						var a := i / 59.0
						pts.append(o + Vector2.from_angle(TAU * k / 3 + a * 4.4) * r * a)
					c.draw_polyline(pts, Color(K, 0.75), 6, true)
				c.draw_circle(o, 15, K, true, -1, true)
			"bumper":
				var b := 1.0 + 0.3 * float(_bumped.get(t.p, 0.0))
				c.draw_circle(o + Vector2(5, 7), r, K, true, -1, true)
				var star := PackedVector2Array()
				for i in 32:
					star.append(o + Vector2.from_angle(TAU * i / 32) * r * b * (1.0 if i % 2 else 0.84))
				c.draw_colored_polygon(star, K)
				c.draw_circle(o, r * 0.72 * b, Data.RED, true, -1, true)
				c.draw_circle(o, r * 0.36 * b, P, true, -1, true)
			"pillar":
				c.draw_circle(o + Vector2(7, 10), r, K, true, -1, true)
				c.draw_circle(o, r, P, true, -1, true)
				c.draw_circle(o, r - 2, K, false, 5, true)
				for i in 12:
					var d := Vector2.from_angle(TAU * i / 12)
					c.draw_line(o + d * r * 0.62, o + d * r * 0.86, K, 5)
				c.draw_circle(o, r * 0.5, K, false, 4, true)
			"stone":
				var w := r * 1.0
				var sh := func(off: Vector2, g: float) -> PackedVector2Array:
					var q := PackedVector2Array([o + off + Vector2(w + g, r + g), o + off + Vector2(-w - g, r + g)])
					for i in 13:
						q.append(o + off + Vector2(0, -r * 0.35) + Vector2.from_angle(PI + PI * i / 12.0) * (w + g))
					return q
				c.draw_colored_polygon(sh.call(Vector2(5, 7), 4.0), K)
				c.draw_colored_polygon(sh.call(Vector2.ZERO, 4.0), K)
				c.draw_colored_polygon(sh.call(Vector2.ZERO, -1.0), P)
				c.draw_line(o + Vector2(0, -r * 0.95), o + Vector2(0, r * 0.55), K, 5)
				c.draw_line(o + Vector2(-r * 0.45, -r * 0.45), o + Vector2(r * 0.45, -r * 0.45), K, 5)
			"mill":
				var d := Vector2.from_angle(t.ang) * r
				c.draw_line(o - d + Vector2(4, 6), o + d + Vector2(4, 6), K, 30)
				c.draw_line(o - d, o + d, K, 28)
				c.draw_line(o - d * 0.97, o + d * 0.97, P, 18)
				for i in 11:
					var q := o + d * (i - 5) / 5.4
					c.draw_line(q - d.normalized().rotated(0.8) * 9, q + d.normalized().rotated(0.8) * 9, K, 5)
				c.draw_circle(o, 25, K, true, -1, true)
				c.draw_circle(o, 11, Data.RED, true, -1, true)


func set_lot(id: int) -> void:
	lot = id
	_gates.queue_redraw()


func set_called(i: int) -> void:
	called = i
	_gates.queue_redraw()


func _draw_gates(c: Pen) -> void:
	if sim == null:
		return
	if called >= 0:
		var o := at(sim.pockets[called])
		c.draw_circle(o, sim.pocket_r[called] * s + 5, Data.CARD, false, 13, true)
		c.draw_circle(o, 23, Data.CARD, true, -1, true)
		c.draw_string(Ui.font("league"), o + Vector2(-23, 16), "8", HORIZONTAL_ALIGNMENT_CENTER, 46, 42, Data.INK)
	for b in sim.balls:
		if b.id == lot and b.active:
			var p := at(b.pos)
			c.draw_arc(p, PoolSim.R * s + 13, 0, TAU, 40, Data.INK, 14, true)
			c.draw_arc(p, PoolSim.R * s + 13, 0, TAU, 40, Data.CARD, 8, true)
			var up := -1.0 if b.pos.y > -sim.hy + 1.6 else 1.0
			var tag := Rect2(p + Vector2(-34, 62 * up - 22), Vector2(68, 44))
			c.draw_rect(tag.grow(4), Data.INK)
			c.draw_rect(tag, Data.CARD)
			c.draw_string(Ui.font("league"), tag.position + Vector2(0, 37), "X2", HORIZONTAL_ALIGNMENT_CENTER, 68, 40, Data.RED)
	for i in 6:
		if sim.tight[i] < 0.99:      # the Tailor's stitches
			var o := at(sim.pockets[i])
			var r := sim.pocket_r[i] * s + 4
			for k in 10:
				var d := Vector2.from_angle(TAU * k / 10.0)
				c.draw_line(o + d * r, o + d * (r + 13), Data.INK, 9)
				c.draw_line(o + d * (r + 1), o + d * (r + 12), Data.CARD, 4)
	for i in 6:
		var k := _gate_h[i]
		if k < 0.02:
			continue
		var o := at(sim.pockets[i])
		var r := sim.pocket_r[i] * s * k
		c.draw_circle(o, r * 1.08, Data.INK, true, -1, true)
		c.draw_circle(o, r * 0.96, Data.CARD, true, -1, true)
		for a: float in [PI / 4, -PI / 4]:
			var d := Vector2.from_angle(a) * r * 0.62
			c.draw_line(o - d, o + d, Data.RED, 15 * k)


# --- Balls ---------------------------------------------------------------------------------------

func sync(delta := 0.0) -> void:
	if sim == null:
		return
	var seen := {}
	for b in sim.balls:
		seen[b.id] = true
		if not _nodes.has(b.id):
			_nodes[b.id] = Ui.ball(b.num, b.kind, PoolSim.R * s * 2.6)
			_nodes[b.id].set_meta("kind", b.kind)
			_balls.add_child(_nodes[b.id])
		var n: ColorRect = _nodes[b.id]
		if n.get_meta("drop", false):
			if not b.active:
				continue
			n.set_meta("drop", false)
		n.visible = b.active
		if not b.active:
			continue
		n.pivot_offset = n.size / 2
		n.scale = Vector2.ONE * (1.0 + b.z * 0.16)
		n.position = at(b.pos - Vector2(0, b.z)) - n.size / 2
		n.z_index = 1 if b.z > 0.0 else 0
		if not sim.moving:
			# a ball at rest turns its number up, so the table stays readable
			b.basis = b.basis.orthonormalized().slerp(Basis(), clampf(delta * 9.0, 0.0, 1.0)) if delta > 0.0 else Basis()
		var m: ShaderMaterial = n.material
		m.set_shader_parameter("rot", b.basis.orthonormalized().inverse())
		m.set_shader_parameter("burning", 1.0 if b.burning else 0.0)
		m.set_shader_parameter("awake", 1.0 if _awake and b.num == 8 else 0.0)
		if n.get_meta("kind") != b.kind:
			n.set_meta("kind", b.kind)
			m.set_shader_parameter("kind", KIND_IDS[b.kind])
	for id in _nodes.keys():
		if not seen.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
	for i in 6:
		var g := move_toward(_gate_h[i], 1.0 if sim.closed[i] else 0.0, delta * 6.0)
		if g != _gate_h[i]:
			_gate_h[i] = g
			_gates.queue_redraw()
	if sim.moving and sim.things.any(func(t): return t.t == "mill"):
		_things.queue_redraw()
	_shadows.queue_redraw()
	if lamp > 0.0:
		_lamp.queue_redraw()


func _draw_shadows(c: Pen) -> void:
	if sim == null:
		return
	for b in sim.balls:
		if b.active:
			c.draw_circle(at(b.pos) + Vector2(4, 6) * (1.0 + b.z), PoolSim.R * s * (1.04 - minf(b.z, 2.0) * 0.12), Data.INK, true, -1, true)
	var q := sim.cue()
	if heat >= 3 and q.active and sim.moving and q.vel.length() > 3.0:      # a hot cue ball drags a tail
		var d := -q.vel.normalized()
		var o := at(q.pos - Vector2(0, q.z))
		for i in mini(heat, 8):
			var l := (34.0 + heat * 7.0) * randf_range(0.5, 1.1)
			var side := d.orthogonal() * randf_range(-15, 15)
			c.draw_colored_polygon(PackedVector2Array([o + side + d.orthogonal() * 6, o + side - d.orthogonal() * 6, o + side * 0.4 + d * l]), Data.RED if i % 3 else Data.PAPER)


func set_awake(on: bool) -> void:
	_awake = on and sim.eight() != null


func drop_ball(id: int, pocket: int) -> void:
	if not _nodes.has(id):
		return
	var n: ColorRect = _nodes[id]
	n.set_meta("drop", true)
	var tw := create_tween()
	tw.tween_property(n, "position", at(sim.pockets[pocket]) - n.size / 2, 0.08)
	tw.tween_property(n, "scale", Vector2.ONE * 0.2, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): if n.get_meta("drop"): n.visible = false)


# --- Cue -------------------------------------------------------------------------------------------

func show_cue(pos: Vector2, dir: Vector2, back: float, spin := Vector2.ZERO, lift := 0.0) -> void:
	cue_visible = true
	_c = {"p": pos, "d": dir, "back": back, "spin": spin, "lift": lift}
	_cue.queue_redraw()


func hide_cue() -> void:
	if cue_visible:
		cue_visible = false
		_cue.queue_redraw()


func _draw_cue(c: Pen) -> void:
	if not cue_visible:
		return
	var up := deg_to_rad(float(_c.lift))
	var k := cos(up)                    # seen from above, a raised cue looks shorter
	var d: Vector2 = -_c.d
	var side := d.orthogonal()
	var o := at(_c.p) - side * float(_c.spin.x) * 11.0 + d * (PoolSim.R * s + 4.0 + float(_c.back) * s * lerpf(1.0, k, 0.6))
	var cue: Dictionary = Data.CUES[Run.cue]
	var draw := func(off: Vector2, x0: float, x1: float, col: Color, grow := 0.0) -> void:
		var w := func(x: float) -> float: return (4.0 + 9.0 * x / 620.0) * (1.0 + 0.35 * sin(up) * x / 620.0) + grow
		var a := o + off + d * x0 * k
		var b := o + off + d * x1 * k
		c.draw_colored_polygon(PackedVector2Array([a + side * w.call(x0), b + side * w.call(x1), b - side * w.call(x1), a - side * w.call(x0)]), col)
	draw.call(Vector2(5, 8) * (1.0 + 2.5 * sin(up)), 0.0, 620.0, Color(Data.INK, 0.45))
	if lamp > 0.0:      # a black cue in a black room needs an edge
		draw.call(Vector2.ZERO, -4.0, 624.0, Data.PAPER, 6.0)
	draw.call(Vector2.ZERO, -2.0, 622.0, Data.INK, 3.0)
	draw.call(Vector2.ZERO, 0.0, 16.0, Data.PAPER)
	draw.call(Vector2.ZERO, 18.0, 616.0, cue.color)
	draw.call(Vector2.ZERO, 300.0, 312.0, cue.wrap)
	draw.call(Vector2.ZERO, 430.0, 590.0, cue.wrap)


# --- Guides: line() and ring() between guide_begin() and guide_end() --------------------------------

func guide_begin() -> void:
	_g.clear()


func guide_end() -> void:
	_guide.queue_redraw()


func guide_clear() -> void:
	_g.clear()
	_guide.queue_redraw()


func line(a: Vector2, b: Vector2, w: float, col: Color, dash := false) -> void:
	_g.append([0, at(a), at(b), w, col, dash])


func ring(c: Vector2, r: float, w: float, col: Color) -> void:
	_g.append([1, at(c), r * s, w, col])


func path(pts: PackedVector2Array, w: float, col: Color, dash := false) -> void:
	var o := PackedVector2Array()
	for p in pts:
		o.append(at(p))
	_g.append([2, o, w, col, dash])


## Power dial round the cue ball while pulling back.
func dial(c: Vector2, power: float) -> void:
	_g.append([3, at(c), power])


func _draw_guide(c: Pen) -> void:
	for g: Array in _g:
		match g[0]:
			0:
				if g[5]:
					_dashes(c, PackedVector2Array([g[1], g[2]]), g[3], g[4])
				else:
					c.draw_line(g[1], g[2], g[4], g[3], true)
			1: c.draw_arc(g[1], g[2], 0, TAU, 40, g[4], g[3], true)
			2:
				if g[1].size() > 1:
					if g[4]:
						_dashes(c, g[1], g[2], g[3])
					else:
						c.draw_polyline(g[1], g[3], g[2], true)
			3:
				c.draw_arc(g[1], 44, 0, TAU, 48, Data.INK, 15, true)
				c.draw_arc(g[1], 44, -PI / 2, -PI / 2 + TAU * g[2], 48, Data.RED if g[2] > 0.75 else Data.PAPER, 8, true)


static func _dashes(c: CanvasItem, pts: PackedVector2Array, w: float, col: Color) -> void:
	## Dashes that keep their rhythm round a bend.
	const ON := 16.0
	const OFF := 10.0
	var k := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var l := a.distance_to(pts[i])
		if l < 0.01:
			continue
		var d := (pts[i] - a) / l
		var x := 0.0
		while x < l:
			var ph := fmod(k, ON + OFF)
			var n := minf(l - x, (ON if ph < ON else ON + OFF) - ph + 0.01)
			if ph < ON:
				c.draw_line(a + d * x, a + d * (x + n), col, w, true)
			x += n
			k += n


# --- Effects: chips of ink ---------------------------------------------------------------------------

func burst(pos: Vector2, col: Color, n := 24, speed := 7.0, size := 1.0, life := 0.6) -> void:
	for i in n:
		_bits.append({"p": at(pos), "v": Vector2.from_angle(randf() * TAU) * speed * s * randf_range(0.15, 1.0), "c": col if i % 4 else Data.PAPER,
			"z": randf_range(5, 13) * size, "a": randf() * TAU, "l": life * randf_range(0.6, 1.0), "t": 0.0})


func shockwave(pos: Vector2, r: float, col: Color) -> void:
	_rings.append({"p": at(pos), "r": r * s, "c": col, "t": 0.0})


func bump_thing(p: Vector2) -> void:
	_bumped[p] = 1.0


func _process(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * maxf(1.4, shake * 4.0))
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 14.0 if shake > 0.0 and Save.s.shake else Vector2.ZERO
	for p in _bumped.keys():
		_bumped[p] = move_toward(_bumped[p], 0.0, delta * 5.0)
		if _bumped[p] == 0.0:
			_bumped.erase(p)
		_things.queue_redraw()
	if _bits.is_empty() and _rings.is_empty():
		return
	for b: Dictionary in _bits:
		b.t += delta
		b.v *= exp(-delta * 3.2)
		b.p += b.v * delta
	for r: Dictionary in _rings:
		r.t += delta / 0.4
	_bits = _bits.filter(func(b): return b.t < b.l)
	_rings = _rings.filter(func(r): return r.t < 1.0)
	_fx.queue_redraw()


func _draw_fx(c: Pen) -> void:
	for r: Dictionary in _rings:
		var e := 1.0 - pow(1.0 - float(r.t), 3)
		var pts := PackedVector2Array()
		for i in 37:
			pts.append(r.p + Vector2.from_angle(TAU * i / 36.0) * r.r * e * (1.0 if i % 2 else 0.86))
		c.draw_polyline(pts, r.c, 14.0 * (1.0 - r.t) + 1.0)
	for b: Dictionary in _bits:
		var z: float = b.z * (1.0 - pow(b.t / b.l, 3))
		if z < 0.6:
			continue
		var d := Vector2.from_angle(b.a + b.t * 6.0) * z
		c.draw_colored_polygon(PackedVector2Array([b.p + d, b.p + d.orthogonal() * 0.55, b.p - d * 0.7, b.p - d.orthogonal() * 0.45]), b.c)
