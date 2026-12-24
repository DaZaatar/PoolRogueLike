"""Embossed charm medallions and hex seals, rendered with Blender from the flat icons.
usage: python tools/make_medallions.py [id ...]"""
import bpy, os, re, sys, math
import numpy as np
from PIL import Image, ImageFilter
from mathutils import Vector
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(f"{ROOT}/scripts/data.gd").read()
def block(n): return re.search(r"const %s := \{(.*?)\n\}" % n, src, re.S)[1]
items = []
for m in re.finditer(r'"(\w+)": \{"name".*?"icon": "([^"]+)", "r": (\d)', block("CHARMS")): items.append(("charm_" + m[1], m[2], int(m[3])))
for m in re.finditer(r'"(\w+)": \{"name".*?"icon": "([^"]+)"', block("HEXES")): items.append(("hex_" + m[1], m[2], 0))
RES = int(os.environ.get("RES", 256))
LOOK = {1: ((.80, .38, .20), (.030, .075, .055)), 2: ((.80, .84, .90), (.022, .045, .11)), 3: ((1., .70, .22), (.16, .012, .02)), 0: ((.62, .42, .95), (.045, .012, .085))}
def lin(c): return (*c, 1)
def height(icon, seal):
    n = 512; a = Image.open(f"{ROOT}/assets/icons/{icon}.png").convert("RGBA").split()[3].resize((300, 300), Image.LANCZOS)
    im = Image.new("L", (n, n)); im.paste(a, (106, 106)); mask = np.asarray(im, float) / 255
    soft = np.asarray(im.filter(ImageFilter.GaussianBlur(3)), float) / 255
    y, x = np.mgrid[0:n, 0:n]; r = np.hypot(x - 255.5, y - 255.5) / 256; th = np.arctan2(y - 255.5, x - 255.5)
    st = lambda lo, hi, v: np.clip((v - lo) / (hi - lo), 0, 1)
    ring = st(.80, .83, r) * (1 - st(.95, .98, r)); bead = st(.70, .715, r) * (1 - st(.735, .75, r)) * (.5 + .5 * np.cos(th * 48)) 
    h = np.maximum.reduce([soft * .8, ring, bead * .6]); m = np.maximum.reduce([mask, st(.79, .81, r), bead > .3])
    return h, m
def img(name, a):
    n = a.shape[0]; i = bpy.data.images.new(name, n, n, float_buffer=True); i.colorspace_settings.name = "Non-Color"
    px = np.ones((n, n, 4), "f"); px[..., :3] = a[::-1, :, None]; i.pixels.foreach_set(px.ravel()); i.update(); return i
want = sys.argv[1:]
for name, icon, r in items:
    if want and name not in want: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; h, m = height(icon, r == 0)
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=300, y_subdivisions=300, size=2); o = bpy.context.object; me = o.data
    co = np.zeros(len(me.vertices) * 3, "f"); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    # square grid -> disc, so the silhouette is clean
    x, y = co[:, 0].copy(), co[:, 1].copy(); co[:, 0] = x * np.sqrt(1 - y * y / 2); co[:, 1] = y * np.sqrt(1 - x * x / 2)
    ix = ((co[:, 0] + 1) * 255.5).clip(0, 511).astype(int); iy = ((1 - co[:, 1]) * 255.5).clip(0, 511).astype(int); rad = np.hypot(co[:, 0], co[:, 1])
    co[:, 2] = h[iy, ix] * .085 - np.clip(rad - .985, 0, 1) * 6; me.vertices.foreach_set("co", co.ravel())
    uv = me.uv_layers.active.data; vi = np.zeros(len(me.loops), "i"); me.loops.foreach_get("vertex_index", vi); uv.foreach_set("uv", ((co[vi, :2] + 1) / 2).astype("f").ravel())
    for p in me.polygons: p.use_smooth = True
    me.update(); mt = bpy.data.materials.new("m"); mt.use_nodes = True; nt = mt.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = img("mask", m); mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
    met, en = LOOK[r]; mx.inputs[6].default_value = lin(en); mx.inputs[7].default_value = lin(met); nt.links.new(t.outputs[0], mx.inputs[0]); nt.links.new(mx.outputs[2], b.inputs["Base Color"]); nt.links.new(t.outputs[0], b.inputs["Metallic"])
    b.inputs["Roughness"].default_value = .26; b.inputs["Coat Weight"].default_value = .12; me.materials.append(mt); o.rotation_euler = (-.10, .10, 0)
    def light(p, e, s, c):
        d = bpy.data.lights.new("l", "AREA"); d.energy = e; d.size = s; d.color = c; q = bpy.data.objects.new("l", d); sc.collection.objects.link(q); q.location = p; q.rotation_euler = (-Vector(p)).to_track_quat("-Z", "Y").to_euler()
    light((-2.2, 2.6, 2.4), 95, 1.6, (1, .93, .82)); light((2.8, -1.2, 1.8), 40, 2, (1, .5, .3)); light((-1.5, 3.5, 5), 60, 1.4, (1, .95, .9))
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.10, .07, .075, 1)
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = 2.08; q = bpy.data.objects.new("c", c); sc.collection.objects.link(q); q.location = (0, 0, 5); sc.camera = q
    R = sc.render; R.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.use_denoising = True; R.resolution_x = R.resolution_y = RES; R.film_transparent = True; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .5
    R.image_settings.file_format = "PNG"; R.image_settings.color_mode = "RGBA"; R.filepath = f"{ROOT}/assets/icons/{name}.png"; bpy.ops.render.render(write_still=True)
