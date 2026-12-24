"""Character portraits, rendered with Blender (pip install bpy). Everyone in Hell has a billiard ball for a head.
usage: python tools/make_portraits.py [name ...]"""
import bpy, math, os, sys
from mathutils import Vector
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets/portraits")

def lin(h): return [(((int(h[i:i+2], 16) / 255) + .055) / 1.055) ** 2.4 for i in (0, 2, 4)] + [1]
def mat(col, rough=.35, metal=0., coat=0., emit=0., sheen=0.):
    m = bpy.data.materials.new("m"); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = lin(col); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal; b.inputs["Coat Weight"].default_value = coat
    b.inputs["Sheen Weight"].default_value = sheen
    if emit: b.inputs["Emission Color"].default_value = lin(col); b.inputs["Emission Strength"].default_value = emit
    return m
def fin(o, m, smooth=True, parent=None):
    o.data.materials.clear(); o.data.materials.append(m)
    if smooth and o.type == "MESH":
        for p in o.data.polygons: p.use_smooth = True
    if parent: o.parent = parent
    return o
def sph(p, r, m, s=(1, 1, 1), rot=(0, 0, 0), par=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=r, location=p, rotation=rot); o = bpy.context.object; o.scale = s; return fin(o, m, parent=par)
def cone(p, r1, r2, d, m, rot=(0, 0, 0), s=(1, 1, 1), par=None, v=48, bev=0.):
    bpy.ops.mesh.primitive_cone_add(vertices=v, radius1=r1, radius2=r2, depth=d, location=p, rotation=rot); o = bpy.context.object; o.scale = s
    if bev:
        b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = 4; b.limit_method = "ANGLE"
    fin(o, m, parent=par)
    o.modifiers.new("n", "WEIGHTED_NORMAL"); return o
def box(p, s, m, rot=(0, 0, 0), bev=.03, par=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=rot); o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = 4
    return fin(o, m, parent=par)
def torus(p, R, r, m, rot=(0, 0, 0), s=(1, 1, 1), par=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=64, location=p, rotation=rot); o = bpy.context.object; o.scale = s; return fin(o, m, parent=par)
def tube(pts, r, m, radii=None, par=None):
    c = bpy.data.curves.new("c", "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = 6; c.use_fill_caps = True; c.resolution_u = 16
    s = c.splines.new("BEZIER"); s.bezier_points.add(len(pts) - 1)
    for i, (b, p) in enumerate(zip(s.bezier_points, pts)):
        b.co = p; b.handle_left_type = b.handle_right_type = "AUTO"; b.radius = radii[i] if radii else 1
    o = bpy.data.objects.new("c", c); bpy.context.collection.objects.link(o); c.materials.append(m)
    if par: o.parent = par
    return o
def on(az, el, r=1.):   # point on the head; az to viewer's right, el up, degrees. Front is -Y
    a, e = math.radians(az), math.radians(el); return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * r
def arc(pts, r=1.01): return [on(a, e, r) for a, e in pts]
def patch(ang, m, el=0, az=0, r=1.006):
    c = on(az, el); bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=64, radius=r); o = bpy.context.object
    o.rotation_euler = c.to_track_quat("Z", "Y").to_euler(); import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); lim = math.cos(math.radians(ang)) * r
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < lim], context="VERTS"); bm.to_mesh(o.data); bm.free(); return fin(o, m)
def band(lim, m, r=1.004):
    import bmesh; bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=128, radius=r); o = bpy.context.object
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if abs(v.co.z) < lim], context="VERTS"); bm.to_mesh(o.data); bm.free(); return fin(o, m)
def digits(t, size, m, el, az=0, r=1.012):
    c = bpy.data.curves.new("t", "FONT"); c.body = t; c.size = size; c.align_x = "CENTER"; c.align_y = "CENTER"; c.offset = .012
    o = bpy.data.objects.new("t", c); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
    import bmesh; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=3)
    f = on(az, el).normalized(); right = Vector((0, 0, 1)).cross(-f).normalized() * -1; right = Vector((math.cos(math.radians(az)), math.sin(math.radians(az)), 0)); up = right.cross(-f) * 1
    if up.z < 0: up = -up
    for v in bm.verts:
        d = f + right * v.co.x + up * v.co.y; v.co = d.normalized() * r
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(o); return fin(o, m, False)
def eyes(white="fff8e8", iris="1a1210", gap=21, el=6, r=.2, look=(0, 0), lids=None, lid_ang=0., only=None, emit=0., pr=.09):
    W = mat(white, .12, coat=1, emit=emit); I = mat(iris, .1, coat=1)
    for s in (-1, 1):
        if only and s != only: continue
        c = on(s * gap, el, .93); sph(c, r, W)
        d = (on(s * gap * .55 + look[0], el + look[1])).normalized(); sph(c + d * (r - pr * .62), pr, I)
        if lids:
            import bmesh; bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, radius=r * 1.07, location=c); o = bpy.context.object
            bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < .02], context="VERTS"); bm.to_mesh(o.data); bm.free()
            o.rotation_euler = (math.radians(lids), math.radians(s * lid_ang), 0); fin(o, bpy.context.scene["headmat_ref"]); o.modifiers.new("s", "SOLIDIFY").thickness = .02
def brows(m, gap=22, el=21, tilt=8, r=.05, length=11):
    for s in (-1, 1): tube(arc([(s * (gap - length), el - tilt), (s * gap, el + 2), (s * (gap + length), el + tilt * .4)], 1.07), r, m, [.7, 1.2, .5])
def suit(col, shirt="efe6d2", lap=None, tie=None, bow=None, rough=.7, wide=1.):
    M = mat(col, rough, sheen=.4); L = mat(lap or col, .4, sheen=.2); S = mat(shirt, .7)
    sph((0, .15, -2.35), 1.25, M, (1.5 * wide, .85, 1.))
    for s in (-1, 1): sph((s * 1.35 * wide, .15, -2.15), .62, M, (1.1, .95, .85))
    cone((0, 0, -1.12), .5, .42, .5, S, bev=.04)
    import bmesh
    me = bpy.data.meshes.new("v"); bm = bmesh.new()   # shirt front
    grid = [[bm.verts.new((x * (1 - t) * .62, 0, -1.2 - t * 1.4)) for x in [i / 6 - 1 for i in range(13)]] for t in [j / 14 for j in range(15)]]
    for a, b in zip(grid, grid[1:]):
        for i in range(12):
            try: bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
            except ValueError: pass
    def fy(x, z):
        q = 1 - (x / (1.25 * 1.5 * wide)) ** 2 - ((z + 2.35) / 1.25) ** 2
        return .15 - .85 * 1.25 * math.sqrt(max(q, 0.02))
    for v in bm.verts: v.co.y = fy(v.co.x, v.co.z) - .03
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("v", me); bpy.context.collection.objects.link(o); fin(o, S)
    for s in (-1, 1):   # lapels
        pts = [(.50, -1.2), (.62, -1.5), (.36, -2.0), (.05, -2.6)]
        tube([(s * x, fy(x, z) - .06, z) for x, z in pts], .11, L, [.7, 1.5, 1.1, .4])
        box((s * .24, -.52, -1.13), (.36, .06, .24), S, (.3, s * .5, s * -.25), .02)
    if tie:
        T = mat(tie, .35, sheen=.5); sph((0, -.66, -1.27), .13, T, (1, .7, .9))
        tube([(0, fy(0, z) - .1, z) for z in (-1.35, -1.7, -2.3)], .15, T, [.6, 1, 1.5])
    if bow:
        T = mat(bow, .35, sheen=.5); sph((0, -.68, -1.22), .1, T)
        for s in (-1, 1): cone((s * .25, -.66, -1.22), .22, .06, .36, T, (0, s * -math.pi / 2, 0), (1, .5, 1), bev=.04)
def head(col, rough=.12):
    m = mat(col, rough, coat=1); bpy.context.scene["headmat_ref"] = m; sph((0, 0, 0), 1, m); return m
def tophat(col, ribbon, h=1.1, tilt=(0, 0, 0), p=(0, 0, .82), brim=1.12, top=.74):
    M = mat(col, .45, sheen=.6); R = mat(ribbon, .4)
    bpy.ops.object.empty_add(location=p, rotation=tilt); e = bpy.context.object
    cone((0, 0, 0), brim, brim, .07, M, par=e, bev=.03); cone((0, 0, h / 2), .66, top, h, M, par=e, bev=.05); cone((0, 0, .15), .69, .70, .2, R, par=e); return e

def barkeep():
    head("f6eedb"); suit("231c20", tie=None, bow="a3231c"); eyes(look=(0, -2), r=.17, lids=-28); K = mat("3a2415", .5, sheen=.5)
    for s in (-1, 1): tube(arc([(0, -13), (s * 11, -15), (s * 25, -14), (s * 34, -5), (s * 31, 1)], 1.05), .1, K, [1.1, 1.3, .8, .4, .15])
    brows(K, 21, 22, -3, .045); G = mat("d9a441", .2, 1)
    for s in (-1, 1): torus(on(s * 21, 6, 1.1), .25, .018, G, (math.radians(90), 0, math.radians(s * 21)))
    tube(arc([(-8, 7), (0, 10), (8, 7)], 1.13), .017, G); patch(7, mat("c8261f", .2, coat=1), 52)
def shark():
    head("2f62b8"); band(.72, mat("efe6d2", .12, coat=1)); suit("5a6472", tie="151a24", lap="4a5360", wide=1.1)
    B = mat("27508f", .25, coat=.6)
    import bmesh; me = bpy.data.meshes.new("f"); bm = bmesh.new()   # dorsal fin
    prof = [(-.05, -.75), (.12, .1), (.5, .72), (.78, .95), (.7, .4), (.8, -.7)]
    a = [bm.verts.new((-.07, y, z)) for y, z in prof]; b = [bm.verts.new((.07, y, z)) for y, z in prof]
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(6): j = (i + 1) % 6; bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("f", me); bpy.context.collection.objects.link(o); o.location = (0, -.15, 1.25); o.scale = (1.3, 1, .85); o.location = (.12, -.1, 1.12); o.rotation_euler = (0, 0, 1.15); fin(o, B, False)
    md = o.modifiers.new("b", "BEVEL"); md.width = .05; md.segments = 4
    eyes(only=1, look=(-3, -2), r=.19, lids=-20, lid_ang=-14); P = mat("0e0c0e", .4)
    sph(on(-21, 6, .93), .23, P, (1, .8, 1)); tube(arc([(-90, 35), (-45, 20), (-21, 10)], 1.01), .025, P); tube(arc([(-21, 10), (20, 38), (90, 60)], 1.01), .025, P)
    D = mat("1a0a10", .5); T = mat("fffaf0", .15, coat=1)
    tube(arc([(-36, -8), (-20, -20), (0, -24), (20, -20), (38, -6)], .985), .17, D, [.2, .9, 1.1, .9, .2])
    for i in range(-5, 6):
        az = i * 6.2; e = -23.5 + abs(i) ** 1.7 * .75
        for sg in (1, -1):
            c = on(az + (3 if sg < 0 else 0), e + sg * (5.5 if sg > 0 else 4.2), 1.05); cone(c, .062 if sg > 0 else .045, .0, .2, T, (0 if sg < 0 else math.pi, 0, 0), v=24)
def widow():
    head("17141a"); suit("1c141d", "5c1020", lap="35121f", rough=.35, wide=.82); R = mat("d3202b", .2, coat=1, emit=.3)
    for s in (0, math.pi): 
        cone((0, -.93, -.62 + (.09 if s == 0 else -.09)), .09, .0, .17, R, (s, 0, 0))
    E = mat("ff3140", .08, coat=1, emit=1.6)
    for a, e, r in [(13, 4, .15), (31, 9, .1), (20, 21, .075), (39, 22, .055)]:
        for s in (-1, 1): sph(on(s * a, e, .97), r, E); sph(on(s * a - s * 2, e + 1, .97 + r * .95), r * .3, mat("ffffff", .1, emit=1))
    L = mat("b01c34", .25, coat=1); tube(arc([(-11, -20), (-4, -17), (0, -18.5), (4, -17), (11, -20)], 1.01), .045, L, [.3, 1, .8, 1, .3]); tube(arc([(-10, -20.5), (0, -25), (10, -20.5)], 1.01), .05, L, [.3, 1.2, .3])
    H = mat("0f0c10", .4, sheen=.8); bpy.ops.object.empty_add(location=(0.05, .1, .72), rotation=(-.12, .22, 0)); e = bpy.context.object
    cone((0, 0, 0), 1.55, 1.5, .05, H, par=e, bev=.02); cone((0, 0, .25), .72, .6, .5, H, par=e, bev=.08); cone((0, 0, .1), .74, .72, .16, mat("8c1524", .4), par=e)
    sph((.7, -.3, .22), .2, mat("a3182a", .4, sheen=1), par=e)
    K = mat("100d12", .22, coat=1)
    for s in (-1, 1):
        for i, (x, z) in enumerate([(2.15, 1.15), (2.45, .25), (2.4, -.65), (2.05, -1.4)]): tube([(s * .6, .7, -1.5), (s * (x * .72), .6, z + .55), (s * x, .45, z - .75)], .075, K, [1.2, 1, .2])
def drunk():
    head("e07a24"); suit("5b4a34", tie="6d7d3a", lap="4b3c2a", wide=1.05); eyes(look=(9, -7), r=.21, lids=-52, lid_ang=8, white="ffeede")
    sph(on(0, -5, 1.03), .19, mat("d8402e", .3, coat=1)); K = mat("4a2c18", .7, sheen=.6); brows(K, 22, 27, -7, .06)
    tube(arc([(-19, -24), (-8, -21), (4, -27), (18, -20)], 1.0), .035, mat("2a0d08", .5)); 
    for i in range(26): sph(on(-26 + (i * 37 % 53), -33 - (i * 13 % 14), 1.005), .012, K)
    tophat("4b3a2e", "7a2a1c", .62, (.12, -.42, 0), (-.28, .02, .78), 1.08, .62)
    G = mat("2f6a3c", .08, coat=1); bpy.ops.object.empty_add(location=(1.5, -.9, -1.5), rotation=(0, .3, 0)); e = bpy.context.object
    cone((0, 0, 0), .3, .3, .95, G, par=e, bev=.06); cone((0, 0, .6), .28, .1, .3, G, par=e); cone((0, 0, .92), .09, .09, .5, G, par=e); cone((0, 0, 1.2), .07, .08, .14, mat("b98a58", .8), par=e); cone((0, 0, 0), .306, .306, .5, mat("e9dcb8", .7), par=e)
def banker():
    head("4f8f6a"); suit("1d2228", tie="c99a33", lap="12161b", wide=.88); eyes(look=(0, -5), r=.16, lids=-42, lid_ang=-6); K = mat("e9e4da", .5, sheen=.5); brows(K, 21, 21, 6, .035, 12)
    for s in (-1, 1): tube(arc([(s * 1, -14), (s * 12, -12), (s * 24, -17)], 1.03), .045, K, [1.2, 1, .2])
    G = mat("e2ae4a", .15, 1); torus(on(21, 6, 1.09), .25, .03, G, (math.radians(90), 0, math.radians(21))); tube([on(30, -4, 1.12), Vector((.85, -.75, -.7)), Vector((.75, -.95, -1.6))], .013, G)
    tube(arc([(-10, -26), (0, -25), (10, -26)], 1.0), .025, mat("0f1f16", .5)); tophat("14161a", "c99a33", 1.25, (0, 0, 0))
def butcher():
    head("8c1f28"); suit("d9d2c4", "d9d2c4", lap="c4bcae", wide=1.25); eyes(look=(0, -1), r=.17, lids=-25, lid_ang=-24); K = mat("1d0d0c", .6, sheen=.4); brows(K, 20, 17, 9, .085, 12)
    tube(arc([(-20, -26), (-8, -20), (8, -20), (20, -26)], 1.0), .045, mat("2a0608", .5)); 
    for s in (-1, 1): cone(on(s * 11, -17, 1.03), .05, .0, .17, mat("fff6e2", .2, coat=1))
    W = mat("ece6da", .8, sheen=.3); cone((0, .05, .86), .84, .86, .35, W, bev=.06)
    for i in range(7): a = i / 7 * math.tau; sph((math.cos(a) * .5, .05 + math.sin(a) * .5, 1.3), .48, W)
    BL = mat("8e1016", .15, coat=.7)
    for x, z, r in [(-.5, -1.9, .16), (-.2, -2.15, .1), (.65, -1.75, .12), (.4, -2.2, .2), (-.85, -2.1, .09)]: sph((x, -1.0 + abs(x) * .16, z), r, BL, (1, .12, 1.2))
    ST = mat("c9d0d6", .18, 1); bpy.ops.object.empty_add(location=(1.7, -.9, -.6), rotation=(0, .28, -.25)); e = bpy.context.object
    box((0, 0, .35), (.85, .07, 1.05), ST, par=e, bev=.02); box((0, 0, -.65), (.2, .16, 1.0), mat("4a2a18", .5), par=e, bev=.05)
def scratch():
    head("0d0b0e", .06); suit("8e1218", "140c10", lap="1a0c10", tie="1a0c10", rough=.45); patch(17, mat("f6eedb", .12, coat=1), 47); digits("8", .42, mat("0d0b0e", .3), 47)
    eyes(white="ffc21f", iris="250404", look=(0, 0), r=.18, lids=-34, lid_ang=-24, emit=2.2, el=4); K = mat("050405", .4, coat=.4); brows(K, 21, 15, 10, .07, 13)
    H = mat("c9bfa4", .35, coat=.4)
    for s in (-1, 1): tube([Vector((s * .62, .05, .72)), Vector((s * 1.12, .05, 1.12)), Vector((s * 1.2, -.05, 1.72)), Vector((s * .82, -.18, 2.15))], .2, H, [1.1, .95, .6, .06])
    D = mat("5a0a0a", .5, emit=.6); tube(arc([(-34, -11), (-18, -22), (0, -25.5), (18, -22), (34, -11)], .99), .105, D, [.15, .9, 1.1, .9, .15]); T = mat("fff3d6", .15, coat=1)
    for i in range(-5, 6):
        az = i * 5.2; e = -24.8 + abs(i) ** 1.75 * .66; box(on(az, e, 1.095), (.088, .05, .15 - abs(i) * .012), T, (math.radians(e), 0, math.radians(az)), .015)
    cone(on(0, -48, 1.12), .17, .0, .62, K, (math.pi - .25, 0, 0), bev=.0); 
    for s in (-1, 1): tube(arc([(s * 2, -8), (s * 14, -6), (s * 25, -10), (s * 32, -4)], 1.04), .04, K, [1.1, 1, .6, .1])

def scene(fn):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    fn()
    def light(p, e, size, col, tgt=(0, 0, -.2), gloss=True):
        d = bpy.data.lights.new("l", "AREA"); d.energy = e; d.size = size; d.color = col; o = bpy.data.objects.new("l", d); sc.collection.objects.link(o); o.visible_glossy = gloss; o.location = p; o.rotation_euler = (Vector(tgt) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    light((-3.2, -4.5, 4.2), 420, 2.2, (1, .86, .66)); light((4.2, -2.5, .5), 110, 3, (.45, .7, .75), gloss=False); light((3.2, 3.2, 2.6), 520, 1.6, (1, .22, .1)); light((-3.6, 3, 1.2), 330, 1.6, (1, .35, .12)); light((0, -4, -3.4), 60, 3, (1, .25, .1), gloss=False)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.05, .03, .035, 1)
    c = bpy.data.cameras.new("c"); c.lens = 66; o = bpy.data.objects.new("c", c); sc.collection.objects.link(o); o.location = (0, -9.4, .1); o.rotation_euler = (Vector((0, 0, .02)) - o.location).to_track_quat("-Z", "Y").to_euler(); sc.camera = o
    r = sc.render; r.engine = "CYCLES"; sc.cycles.samples = int(os.environ.get("SAMPLES", 128)); sc.cycles.use_denoising = True; r.resolution_x = r.resolution_y = int(os.environ.get("RES", 768)); r.film_transparent = True; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .35
    r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"

ALL = dict(barkeep=barkeep, shark=shark, widow=widow, drunk=drunk, banker=banker, butcher=butcher, scratch=scratch)
if __name__ == "__main__":
    for n in sys.argv[1:] or ALL:
        scene(ALL[n]); bpy.context.scene.render.filepath = os.path.join(os.environ.get("OUT", OUT), n + ".png"); bpy.ops.render.render(write_still=True)
