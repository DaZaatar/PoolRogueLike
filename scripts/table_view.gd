class_name TableView
extends Node3D
## 3D presentation of a PoolSim: builds the table, mirrors the balls, draws guides and effects.

const KIND_IDS := {"plain": 0, "gold": 1, "iron": 2, "frost": 3, "rubber": 4, "lode": 5, "ember": 6, "bomb": 7,
	"twin": 8, "ghost": 9, "glass": 10, "echo": 11, "blood": 12}
const ACT_LOOK := [
	{"felt": Color("1c6b4c"), "wood": Color("7a3f1f"), "lamp": Color("ffd9a0"), "a": Color("ff7a3a"), "b": Color("2f8f86"), "floor": Color("6b4a38")},
	{"felt": Color("8a1f38"), "wood": Color("4a2418"), "lamp": Color("ffcf9a"), "a": Color("ff3f66"), "b": Color("6a4ad0"), "floor": Color("5a3442")},
	{"felt": Color("3a2a5c"), "wood": Color("2a1a1c"), "lamp": Color("ffc08a"), "a": Color("ff3a10"), "b": Color("ff6a20"), "floor": Color("4a2620")},
]

var sim: PoolSim
var cam: Camera3D
var env: Environment
var table: Node3D
var ball_nodes := {}
var shadow_nodes := {}
var thing_nodes: Array = []
var gate_nodes: Array = []
var cue_stick: Node3D
var guide: MeshInstance3D
var guide_mesh := ImmediateMesh.new()
var halo: MeshInstance3D
var lamp: SpotLight3D
var omni_a: OmniLight3D
var omni_b: OmniLight3D
var floor_mat: ShaderMaterial
var embers: CPUParticles3D
var flame: CPUParticles3D
var look := {}
var shake := 0.0
var orbit := false
var orbit_t := 0.0
var _tilt_vis := Vector2.ZERO
var _cam_kick := Vector2.ZERO
var _sphere: SphereMesh
var _shader: Shader
var _shader_a: Shader
var _zone: Shader
var _tex := []


func _ready() -> void:
	_sphere = SphereMesh.new()
	_sphere.radius = PoolSim.R
	_sphere.height = PoolSim.R * 2
	_sphere.radial_segments = 40
	_sphere.rings = 20
	_shader = load("res://shaders/ball.gdshader")
	_shader_a = Shader.new()
	_shader_a.code = _shader.code.replace("//ALPHA", "ALPHA")
	_zone = load("res://shaders/zone.gdshader")
	for i in 16:
		_tex.append(load("res://assets/textures/ball_%d.png" % i))
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a0608")
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/textures/room.png")
	pm.energy_multiplier = 1.6
	sky.sky_material = pm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6a4a4a")
	env.ambient_light_energy = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.fov = 30
	cam.near = 1.0
	cam.far = 160
	add_child(cam)
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0, 21, 1.5)
	lamp.rotation_degrees = Vector3(-90, 0, 0)
	lamp.spot_range = 46
	lamp.spot_angle = 50
	lamp.spot_angle_attenuation = 1.2
	lamp.spot_attenuation = 0.35
	lamp.light_energy = 3.2
	lamp.light_size = 0.4
	lamp.shadow_enabled = true
	lamp.shadow_blur = 1.6
	lamp.shadow_bias = 0.08
	add_child(lamp)
	omni_a = OmniLight3D.new()
	omni_a.position = Vector3(-19, 5, -8)
	omni_a.omni_range = 26
	omni_a.light_energy = 3.0
	add_child(omni_a)
	omni_b = OmniLight3D.new()
	omni_b.position = Vector3(19, 5, 8)
	omni_b.omni_range = 26
	omni_b.light_energy = 2.4
	add_child(omni_b)
	var fl := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(130, 90)
	fl.mesh = pl
	fl.position.y = -8.5
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = Shader.new()
	floor_mat.shader.code = (load("res://shaders/wood.gdshader") as Shader).code.replace("render_mode shadows_disabled;", "")
	floor_mat.set_shader_parameter("tex", load("res://assets/textures/floor.png"))
	floor_mat.set_shader_parameter("gloss", 0.45)
	fl.material_override = floor_mat
	add_child(fl)
	embers = _particles(70, 9.0, Color("ff7a2a"), 0.05)
	embers.one_shot = false
	embers.explosiveness = 0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(24, 1, 14)
	embers.position.y = -6
	embers.gravity = Vector3(0, 0.7, 0)
	embers.initial_velocity_max = 0.8
	embers.initial_velocity_min = 0.2
	embers.spread = 60
	embers.damping_max = 0
	embers.damping_min = 0
	embers.preprocess = 9
	add_child(embers)
	resize()
	get_viewport().size_changed.connect(resize)


func resize() -> void:
	var s := get_viewport().get_visible_rect().size
	cam.keep_aspect = Camera3D.KEEP_HEIGHT if s.x / s.y >= 1.77 else Camera3D.KEEP_WIDTH
	cam.fov = 30 if s.x / s.y >= 1.77 else 50.9


# --- Building ---------------------------------------------------------------------------

func build(s: PoolSim, act: int) -> void:
	sim = s
	look = ACT_LOOK[clampi(act, 0, 2)]
	if table:
		table.queue_free()
	ball_nodes.clear()
	shadow_nodes.clear()
	thing_nodes.clear()
	gate_nodes.clear()
	_tilt_vis = Vector2.ZERO
	lamp.light_color = look.lamp
	omni_a.light_color = look.a
	omni_b.light_color = look.b
	floor_mat.set_shader_parameter("color", look.floor)
	embers.emitting = act == 2
	embers.visible = act == 2
	table = Node3D.new()
	add_child(table)
	_build_table()
	guide = MeshInstance3D.new()
	guide.mesh = guide_mesh
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.vertex_color_use_as_albedo = true
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.render_priority = 2
	guide.material_override = gm
	guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	table.add_child(guide)
	halo = _disc(1.5, 5, Data.BRASS)
	halo.position.y = 0.03
	halo.visible = false
	table.add_child(halo)
	_build_cue()
	flame = _particles(26, 0.5, Color("ff7a1f"), 0.16)
	flame.one_shot = false
	flame.explosiveness = 0
	flame.emitting = false
	flame.gravity = Vector3(0, 5, 0)
	flame.initial_velocity_min = 0.2
	flame.initial_velocity_max = 0.8
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 0.3
	table.add_child(flame)
	rebuild_things()
	sync()


func _wood(color: Color, split := Vector2(1000, 1000)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wood.gdshader")
	m.set_shader_parameter("tex", load("res://assets/textures/wood.png"))
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("split", split)
	return m


func _std(color: Color, rough := 0.4, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


func _round_rect(h: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in 4:
		for k in 9:
			pts.append(c[i] * (h - Vector2(r, r)) + Vector2.from_angle(PI / 2 * (i + k / 8.0)) * r)
	return pts


func _slab(poly: PackedVector2Array, y0: float, y1: float, mat: Material) -> CSGPolygon3D:
	## Extrudes a polygon in the XZ plane between two heights.
	var c := CSGPolygon3D.new()
	c.polygon = poly
	c.depth = y1 - y0
	c.rotation_degrees.x = 90
	c.position.y = y0
	c.material = mat
	return c


func _build_table() -> void:
	var hx := sim.hx
	var hy := sim.hy
	var felt := ShaderMaterial.new()
	felt.shader = load("res://shaders/felt.gdshader")
	felt.set_shader_parameter("tex", load("res://assets/textures/felt.png"))
	felt.set_shader_parameter("color", look.felt)
	var felt2: ShaderMaterial = felt.duplicate()
	felt2.set_shader_parameter("color", (look.felt as Color).darkened(0.12))
	var hole := _std(Color("0a0708"), 0.9)
	var wood := _wood(look.wood, Vector2(hx, hy))
	var bed := CSGCombiner3D.new()
	var o := 0.82
	bed.add_child(_slab(_round_rect(Vector2(hx + 1.6, hy + 1.6), 0.4), -0.9, 0.0, felt))
	var rim := CSGCombiner3D.new()
	rim.add_child(_slab(_round_rect(Vector2(hx + 2.55, hy + 2.55), 1.3), -1.9, 0.62, wood))
	var inner := CSGBox3D.new()
	inner.size = Vector3((hx + o) * 2, 6, (hy + o) * 2)
	inner.operation = CSGShape3D.OPERATION_SUBTRACTION
	inner.material = wood
	rim.add_child(inner)
	for i in 6:
		for comb: CSGCombiner3D in [bed, rim]:
			var cy := CSGCylinder3D.new()
			cy.radius = sim.pocket_r[i] + (0.0 if comb == bed else 0.1)
			cy.height = 8
			cy.sides = 36
			cy.operation = CSGShape3D.OPERATION_SUBTRACTION
			cy.material = hole
			cy.position = Vector3(sim.pockets[i].x, 0, sim.pockets[i].y)
			comb.add_child(cy)
	table.add_child(bed)
	table.add_child(rim)
	var bottom := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(hx * 2 + 4.4, 1.6, hy * 2 + 4.4)
	bottom.mesh = bm
	bottom.position.y = -2.4
	bottom.material_override = hole
	table.add_child(bottom)
	# cushions
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var main := sim.segs.filter(func(x): return not x.jaw)
	for s: PoolSim.Seg in main:
		var ends := []
		for p: Vector2 in [s.a, s.b]:
			for j in sim.segs:
				if j.jaw and j.a.distance_to(p) < 0.01:
					ends.append(j.b)
		var back := -s.n * o
		var a2: Vector2 = s.a + (ends[0] - s.a) * (o / 0.9)
		var b2: Vector2 = s.b + (ends[1] - s.b) * (o / 0.9)
		a2 = Vector2(a2.x, s.a.y + back.y) if absf(s.n.y) > 0.5 else Vector2(s.a.x + back.x, a2.y)
		b2 = Vector2(b2.x, s.b.y + back.y) if absf(s.n.y) > 0.5 else Vector2(s.b.x + back.x, b2.y)
		var hi := 0.58
		var n := 0.50
		_quad(st, _v(s.a, n), _v(s.b, n), _v(b2, hi), _v(a2, hi), Vector3.UP)
		_quad(st, _v(s.a, n), _v(s.b, n), _v(s.b - s.n * 0.12, 0.0), _v(s.a - s.n * 0.12, 0.0), Vector3(s.n.x, 0, s.n.y))
		_quad(st, _v(s.a, n), _v(a2, hi), _v(a2, 0), _v(s.a, 0), _v(s.a - s.b, 0))
		_quad(st, _v(s.b, n), _v(b2, hi), _v(b2, 0), _v(s.b, 0), _v(s.b - s.a, 0))
	var cm := MeshInstance3D.new()
	cm.mesh = st.commit()
	cm.material_override = felt2
	table.add_child(cm)
	# pocket collars and rail sights
	var brass := _std(Color("d59b3c"), 0.25, 0.95)
	for i in 6:
		var p := sim.pockets[i]
		var mid := p.angle() if i % 3 != 1 else (PI / 2 * signf(p.y))
		if i % 3 != 1:
			mid = Vector2(signf(p.x), signf(p.y)).angle()
		var arc := MeshInstance3D.new()
		arc.mesh = _arc_tube(sim.pocket_r[i] + 0.12, 0.11, mid, PI * (1.32 if i % 3 != 1 else 0.98))
		arc.material_override = brass
		arc.position = Vector3(p.x, 0.62, p.y)
		table.add_child(arc)
	var sight := CylinderMesh.new()
	sight.top_radius = 0.09
	sight.bottom_radius = 0.09
	sight.height = 0.03
	sight.radial_segments = 4
	var pearl := _std(Color("f3e6cb"), 0.2, 0.1, 0.12)
	for sy: float in [-1.0, 1.0]:
		for k in [-3, -2, -1, 1, 2, 3]:
			_sight(sight, pearl, Vector2(hx * k / 4.0, (hy + 1.7) * sy))
		for k in [-1, 0, 1]:
			_sight(sight, pearl, Vector2((hx + 1.7) * sy, hy * k / 2.0))
	# head string and foot spot
	var chalk := StandardMaterial3D.new()
	chalk.albedo_color = Color(1, 1, 1, 0.10)
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for d: Array in [[Vector3(0.04, 0.01, hy * 2), Vector3(-hx * 0.5, 0.004, 0)], [Vector3(0.16, 0.01, 0.16), Vector3(hx * 0.45, 0.004, 0)]]:
		var l := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = d[0]
		l.mesh = b
		l.position = d[1]
		l.material_override = chalk
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		table.add_child(l)
	# gates for closed pockets
	for i in 6:
		var g := Node3D.new()
		var disc := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = sim.pocket_r[i] * 1.02
		c.bottom_radius = c.top_radius * 1.05
		c.height = 0.22
		disc.mesh = c
		disc.material_override = _std(Color("2a2024"), 0.35, 0.9)
		g.add_child(disc)
		for a in 2:
			var bar := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(c.top_radius * 1.5, 0.08, 0.16)
			bar.mesh = bx
			bar.position.y = 0.14
			bar.rotation.y = PI / 4 + a * PI / 2
			bar.material_override = _std(Color("ff3a24"), 0.4, 0.0, 1.6)
			g.add_child(bar)
		g.position = Vector3(sim.pockets[i].x, 0.45, sim.pockets[i].y)
		g.visible = false
		g.scale = Vector3.ONE * 0.01
		table.add_child(g)
		gate_nodes.append(g)


func _sight(m: Mesh, mat: Material, p: Vector2) -> void:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = Vector3(p.x, 0.63, p.y)
	table.add_child(n)


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	var flip := n.dot(out) < 0.0
	if flip:
		n = -n
	st.set_normal(n)
	# Godot winds clockwise when seen from the front.
	var tri := [a, b, c, a, c, d] if flip else [a, c, b, a, d, c]
	for p: Vector3 in tri:
		st.set_normal(n)
		st.add_vertex(p)


func _arc_tube(radius: float, r: float, mid: float, span: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var m := 10
	for i in n + 1:
		var a := mid - span / 2 + span * i / n
		var d := Vector3(cos(a), 0, sin(a))
		for k in m + 1:
			var t := TAU * k / m
			var nn := d * cos(t) + Vector3.UP * sin(t)
			st.set_normal(nn)
			st.add_vertex(d * radius + nn * r)
	for i in n:
		for k in m:
			var q := i * (m + 1) + k
			for x: int in [q, q + m + 1, q + 1, q + 1, q + m + 1, q + m + 2]:
				st.add_index(x)
	return st.commit()


func _disc(r: float, mode: int, tint := Color.WHITE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(r, r) * 2
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = _zone
	s.set_shader_parameter("mode", mode)
	s.set_shader_parameter("tint", tint)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func rebuild_things() -> void:
	for n in thing_nodes:
		n.queue_free()
	thing_nodes.clear()
	for t in sim.things:
		var n: Node3D
		match t.t:
			"ice", "tar", "web":
				n = _disc(t.r * 1.08, {"ice": 0, "tar": 1, "web": 2}[t.t])
				n.material_override.set_shader_parameter("seed", t.p.x * 3.7 + t.p.y)
				n.position = Vector3(t.p.x, 0.012, t.p.y)
			"portal":
				n = _disc(t.r * 1.15, 3, [Data.TEAL, Color("ff8a3a")][t.c])
				n.position = Vector3(t.p.x, 0.016, t.p.y)
			"well":
				n = _disc(t.r, 4, Data.VIOLET)
				n.position = Vector3(t.p.x, 0.012, t.p.y)
			"bumper":
				n = Node3D.new()
				_cyl(n, t.r * 0.8, t.r * 0.95, 0.5, 0.25, _std(Color("f3e6cb"), 0.3))
				_cyl(n, t.r, t.r, 0.12, 0.50, _std(Color("ff3f2a"), 0.3, 0.0, 1.4))
				_cyl(n, t.r * 0.55, t.r * 0.82, 0.14, 0.62, _std(Data.BRASS, 0.25, 0.9))
				n.position = Vector3(t.p.x, 0, t.p.y)
			"pillar":
				n = Node3D.new()
				var stone := _std(Color("8a7f7c"), 0.85)
				_cyl(n, t.r * 0.8, t.r * 0.8, 1.3, 0.65, stone)
				_cyl(n, t.r, t.r, 0.18, 0.09, stone)
				_cyl(n, t.r, t.r * 0.85, 0.2, 1.35, stone)
				n.position = Vector3(t.p.x, 0, t.p.y)
			"mill":
				n = Node3D.new()
				var bar := MeshInstance3D.new()
				var c := CapsuleMesh.new()
				c.radius = 0.2
				c.height = t.r * 2 + 0.4
				bar.mesh = c
				bar.rotation.z = PI / 2
				bar.position.y = 0.36
				bar.material_override = _std(Color("4a4a52"), 0.35, 0.9)
				n.add_child(bar)
				_cyl(n, 0.34, 0.4, 0.75, 0.38, _std(Color("d59b3c"), 0.3, 0.9))
				n.position = Vector3(t.p.x, 0, t.p.y)
		table.add_child(n)
		thing_nodes.append(n)


func _cyl(p: Node3D, top: float, bot: float, h: float, y: float, m: Material) -> void:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bot
	c.height = h
	c.radial_segments = 32
	n.mesh = c
	n.material_override = m
	n.position.y = y
	p.add_child(n)


func _build_cue() -> void:
	cue_stick = Node3D.new()
	var d: Dictionary = Data.CUES[Run.cue]
	var parts := [[0.075, 0.085, 0.12, _std(Color("3a78b0"), 0.9)], [0.085, 0.09, 0.25, _std(Color("f3e6cb"), 0.3)],
		[0.09, 0.15, 7.0, _wood(Color(d.color).lightened(0.25))], [0.15, 0.156, 0.15, _std(Data.BRASS, 0.25, 0.95)],
		[0.156, 0.19, 3.0, _std(d.wrap, 0.7)], [0.19, 0.195, 0.12, _std(Data.BRASS, 0.25, 0.95)], [0.195, 0.21, 2.2, _wood(d.color)], [0.21, 0.17, 0.2, _std(Color("151010"), 0.8)]]
	var z := 0.0
	for p: Array in parts:
		var n := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = p[0]
		c.bottom_radius = p[1]
		c.height = p[2]
		c.radial_segments = 20
		n.mesh = c
		n.material_override = p[3]
		n.rotation.x = -PI / 2
		n.position.z = z + p[2] / 2.0
		z += p[2]
		cue_stick.add_child(n)
	cue_stick.visible = false
	table.add_child(cue_stick)


func show_cue(pos: Vector2, dir: Vector2, back: float, spin := Vector2.ZERO) -> void:
	cue_stick.visible = true
	var d := Vector3(dir.x, 0, dir.y)
	var side := Vector3(-dir.y, 0, dir.x)
	var up := deg_to_rad(5.0)
	var axis := (-d * cos(up) + Vector3.UP * sin(up)).normalized()
	var tip := Vector3(pos.x, PoolSim.R, pos.y) + side * spin.x * 0.2 + Vector3.UP * spin.y * 0.16 + axis * (PoolSim.R + 0.08 + back)
	cue_stick.transform = Transform3D(Basis.looking_at(-axis, Vector3.UP), tip)


# --- Per-frame ----------------------------------------------------------------------------

func sync(delta := 0.0) -> void:
	if sim == null:
		return
	for b in sim.balls:
		if not ball_nodes.has(b.id):
			_make_ball(b)
		var n: MeshInstance3D = ball_nodes[b.id]
		if b.active:
			if n.get_meta("gone", false):
				n.set_meta("gone", false)
				n.scale = Vector3.ONE
			n.visible = true
			n.position = Vector3(b.pos.x, PoolSim.R, b.pos.y)
			n.basis = b.basis.orthonormalized()
			shadow_nodes[b.id].visible = true
			shadow_nodes[b.id].position = Vector3(b.pos.x, 0.02, b.pos.y)
			var k: int = KIND_IDS[b.kind]
			if n.get_meta("kind") != k:
				_ball_mat(n, b)
			n.material_override.set_shader_parameter("burning", 1.0 if b.burning else 0.0)
		elif not n.get_meta("gone", false):
			n.visible = false
			shadow_nodes[b.id].visible = false
	for id in ball_nodes.keys():
		if not sim.balls.any(func(b): return b.id == id):
			ball_nodes[id].queue_free()
			shadow_nodes[id].queue_free()
			ball_nodes.erase(id)
			shadow_nodes.erase(id)
	for i in sim.things.size():
		var t := sim.things[i]
		if i < thing_nodes.size() and t.t == "mill":
			thing_nodes[i].rotation.y = -t.ang
	var e := sim.eight()
	if e:
		halo.position.x = e.pos.x
		halo.position.z = e.pos.y
	for i in 6:
		var g: Node3D = gate_nodes[i]
		var tgt := 1.0 if sim.closed[i] else 0.01
		var s := move_toward(g.scale.x, tgt, delta * 5.0)
		g.scale = Vector3.ONE * s
		g.visible = s > 0.02
	_tilt_vis = _tilt_vis.lerp(sim.tilt, clampf(delta * 3.0, 0, 1))
	table.rotation = Vector3(_tilt_vis.y * 0.016, 0, -_tilt_vis.x * 0.016)
	var c := sim.cue()
	flame.position = Vector3(c.pos.x, 0.4, c.pos.y)


func _make_ball(b: PoolSim.Ball) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _sphere
	_ball_mat(n, b)
	table.add_child(n)
	ball_nodes[b.id] = n
	var s := _disc(PoolSim.R * 1.55, 6)
	table.add_child(s)
	shadow_nodes[b.id] = s


func _ball_mat(n: MeshInstance3D, b: PoolSim.Ball) -> void:
	var k: int = KIND_IDS[b.kind]
	var m := ShaderMaterial.new()
	m.shader = _shader_a if b.kind in ["ghost", "glass"] else _shader
	m.set_shader_parameter("tex", _tex[b.num])
	m.set_shader_parameter("kind", k)
	n.material_override = m
	n.set_meta("kind", k)


func set_awake(on: bool) -> void:
	halo.visible = on and sim.eight().active
	var e := sim.eight()
	if ball_nodes.has(e.id):
		ball_nodes[e.id].material_override.set_shader_parameter("awake", 1.0 if on else 0.0)


func drop_ball(id: int, pocket: int) -> void:
	if not ball_nodes.has(id):
		return
	var n: MeshInstance3D = ball_nodes[id]
	n.set_meta("gone", true)
	shadow_nodes[id].visible = false
	var p := sim.pockets[pocket]
	var tw := create_tween()
	tw.tween_property(n, "position", Vector3(p.x, 0.0, p.y), 0.09)
	tw.tween_property(n, "position", Vector3(p.x, -1.5, p.y), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): if n.get_meta("gone"): n.visible = false)


func _process(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * maxf(1.4, shake * 4.0))
	if orbit:
		guide_clear()
		if cue_stick:
			cue_stick.visible = false
		orbit_t += delta * 0.06
		var r := 23.0
		cam.position = Vector3(sin(orbit_t) * r, 9.5 + sin(orbit_t * 1.7) * 2.0, cos(orbit_t) * r)
		cam.look_at(Vector3(cos(orbit_t) * -5.0, -1, sin(orbit_t) * 5.0))
	else:
		var t := Vector3(0, -0.4, 0.35)
		var d := 48.0
		var pitch := deg_to_rad(69)
		cam.position = t + Vector3(0, sin(pitch), cos(pitch)) * d
		cam.look_at(t)
		if Save.s.shake and shake > 0.0:
			cam.position += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * shake * 0.35
			cam.rotation.z += randf_range(-1, 1) * shake * 0.004


func mouse_on_table(mp: Vector2) -> Vector2:
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	var inv := table.global_transform.affine_inverse()
	o = inv * o
	d = inv.basis * d
	var t := (PoolSim.R - o.y) / d.y
	var p := o + d * t
	return Vector2(p.x, p.z)


func to_screen(p: Vector2, y := 0.6) -> Vector2:
	return cam.unproject_position(table.global_transform * Vector3(p.x, y, p.y))


# --- Guides ---------------------------------------------------------------------------------

func guide_begin() -> void:
	guide_mesh.clear_surfaces()
	guide_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# ImmediateMesh refuses empty surfaces
	for i in 3:
		guide_mesh.surface_set_color(Color.TRANSPARENT)
		guide_mesh.surface_add_vertex(Vector3(0, -5, 0))


func guide_end() -> void:
	guide_mesh.surface_end()


func guide_clear() -> void:
	guide_mesh.clear_surfaces()


func line(a: Vector2, b: Vector2, w: float, ca: Color, cb: Color, dash := 0.0, y := 0.05) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.001:
		return
	d /= l
	var n := d.orthogonal() * w * 0.5
	var step := dash if dash > 0.0 else l
	var x := 0.0
	while x < l:
		var e := minf(l, x + step * (0.55 if dash > 0.0 else 1.0))
		var p := a + d * x
		var q := a + d * e
		var c0 := ca.lerp(cb, x / l)
		var c1 := ca.lerp(cb, e / l)
		for v: Array in [[p + n, c0], [q + n, c1], [q - n, c1], [p + n, c0], [q - n, c1], [p - n, c0]]:
			guide_mesh.surface_set_color(v[1])
			guide_mesh.surface_add_vertex(Vector3(v[0].x, y, v[0].y))
		x += step


func ring(c: Vector2, r: float, w: float, col: Color, y := 0.05) -> void:
	var prev := c + Vector2(r, 0)
	for i in range(1, 33):
		var p := c + Vector2.from_angle(TAU * i / 32.0) * r
		line(prev, p, w, col, col, 0.0, y)
		prev = p


# --- Effects ----------------------------------------------------------------------------------

func _particles(n: int, life: float, col: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(size, size) * 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g
	m.albedo_texture = gt
	q.material = m
	p.mesh = q
	p.color = col
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 0.4, 0.2, 0))
	p.color_ramp = ramp
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.direction = Vector3.UP
	p.spread = 75
	p.gravity = Vector3(0, -14, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func burst(pos: Vector2, col: Color, n := 24, speed := 7.0, size := 0.11, life := 0.7) -> void:
	var p := _particles(n, life, col, size)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.position = Vector3(pos.x, 0.5, pos.y)
	table.add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)


func shockwave(pos: Vector2, r: float, col: Color) -> void:
	var d := _disc(1.0, 5, col)
	d.position = Vector3(pos.x, 0.3, pos.y)
	d.scale = Vector3.ONE * 0.3
	table.add_child(d)
	var tw := create_tween().set_parallel()
	tw.tween_property(d, "scale", Vector3.ONE * r * 1.5, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float): d.material_override.set_shader_parameter("power", v), 1.6, 0.0, 0.45)
	tw.chain().tween_callback(d.queue_free)


func bump_thing(at: Vector2) -> void:
	for i in sim.things.size():
		if sim.things[i].p == at and sim.things[i].t == "bumper":
			var n: Node3D = thing_nodes[i]
			n.scale = Vector3(1.25, 1.1, 1.25)
			create_tween().tween_property(n, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
