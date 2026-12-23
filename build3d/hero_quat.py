import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix

Q = "/workspace/rawi-3d/quat/"
OUT_DIR = Q + "outfit/"
BASE_DIR = Q + "base/"
HAIR_DIR = Q + "base/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/"
EXPORT = "/workspace/rawi-3d/hero_quat.glb"
SHOTDIR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/hq"

# ---------- helpers ----------

def drop(obj):
    bpy.data.objects.remove(obj, do_unlink=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def deselect_all():
    for o in bpy.data.objects:
        o.select_set(False)


def join_into(objs, target):
    deselect_all()
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.join()
    return target


def mesh_from_pydata(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def new_mat(name, rgb, metallic=0.0, rough=0.6):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    return m


def weight_to(ob, bone, w=1.0):
    vg = ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
    vg.add(list(range(len(ob.data.vertices))), w, 'REPLACE')


# ---------- build ----------
clear_scene()
bpy.ops.import_scene.gltf(filepath=OUT_DIR + "Male_Ranger.gltf")
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o.name.startswith("Icosphere"):
        drop(o)
ranger_meshes = [o for o in bpy.data.objects if o.type == 'MESH']
print("RANGER MESHES", [o.name for o in ranger_meshes])
main = max(ranger_meshes, key=lambda o: len(o.data.vertices))

# base character: head only
bpy.ops.import_scene.gltf(filepath=BASE_DIR + "Superhero_Male_FullBody.gltf")
base_arm = [o for o in bpy.data.objects if o.type == 'ARMATURE' and o is not arm][0]
body = bpy.data.objects.get("SuperHero_Male")
eyes = bpy.data.objects.get("Eyes")
brows = bpy.data.objects.get("Eyebrows")

# trim the base body to the head
gi_head = body.vertex_groups["Head"].index
gi_neck = body.vertex_groups["neck_01"].index
bm = bmesh.new()
bm.from_mesh(body.data)
dl = bm.verts.layers.deform.verify()
kill = []
for v in bm.verts:
    wh = v[dl].get(gi_head, 0.0)
    wn = v[dl].get(gi_neck, 0.0)
    keep = wh > 0.35 or (wn > 0.5 and v.co.z > 1.50)
    if not keep:
        kill.append(v)
bmesh.ops.delete(bm, geom=kill, context='VERTS')
bm.to_mesh(body.data)
bm.free()
print("HEAD VERTS", len(body.data.vertices))

# optional anime head transplant
if "--anime" in sys.argv:
    for o in (body, eyes, brows):
        if o:
            drop(o)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath="/workspace/rawi-3d/hero_none.glb")
    new_objs = [o for o in bpy.data.objects if o not in before]
    a_meshes = [o for o in new_objs if o.type == 'MESH']
    a_arms = [o for o in new_objs if o.type == 'ARMATURE']
    keep_meshes = []
    for m in a_meshes:
        idxs = [g.index for g in m.vertex_groups if 'Head' in g.name or 'Neck' in g.name]
        if not idxs:
            drop(m)
            continue
        bm = bmesh.new()
        bm.from_mesh(m.data)
        dl = bm.verts.layers.deform.verify()
        kill = []
        for v in bm.verts:
            w = sum(v[dl].get(i, 0.0) for i in idxs)
            if w < 0.5:
                kill.append(v)
        bmesh.ops.delete(bm, geom=kill, context='VERTS')
        bm.to_mesh(m.data)
        bm.free()
        if len(m.data.vertices) == 0:
            drop(m)
            continue
        keep_meshes.append(m)
    print("ANIME HEAD PARTS", [m.name for m in keep_meshes])
    # bake world transform, drop the armature modifier, join
    for m in keep_meshes:
        mw = m.matrix_world.copy()
        m.modifiers.clear()
        m.parent = None
        m.matrix_world = mw
    for a in a_arms:
        drop(a)
    ahead = join_into(keep_meshes[1:] + [keep_meshes[0]], keep_meshes[0]) if len(keep_meshes) > 1 else keep_meshes[0]
    ahead.name = "AnimeHead"
    # measure and fit to the ranger head
    xs = [(ahead.matrix_world @ v.co) for v in ahead.data.vertices]
    minv = Vector((min(p.x for p in xs), min(p.y for p in xs), min(p.z for p in xs)))
    maxv = Vector((max(p.x for p in xs), max(p.y for p in xs), max(p.z for p in xs)))
    h = maxv.z - minv.z
    scale = 0.255 / h
    center = (minv + maxv) * 0.5
    target = Vector((0.0, 0.02, 1.655))
    print("ANIME HEAD bbox h=%.3f scale=%.3f center=%s" % (h, scale, center))
    ahead.scale = (scale, scale, scale)
    ahead.location = (0, 0, 0)
    bpy.context.view_layer.update()
    for v in ahead.data.vertices:
        v.co = (v.co - center) * scale + target
    # single rigid weight to the ranger head bone
    for g in list(ahead.vertex_groups):
        ahead.vertex_groups.remove(g)
    vg = ahead.vertex_groups.new(name="Head")
    vg.add(list(range(len(ahead.data.vertices))), 1.0, 'REPLACE')
    print("ANIME HEAD verts", len(ahead.data.vertices))

# (no hair: the hood covers the head)

# join everything into the main ranger mesh
parts = [o for o in bpy.data.objects if o.type == 'MESH' and o is not main]
joined = join_into(parts + [main], main)
joined.name = "HeroBody"
# point the armature modifier at the ranger armature
for md in joined.modifiers:
    if md.type == 'ARMATURE':
        md.object = arm

# remove leftover armatures other than the ranger one
for o in list(bpy.data.objects):
    if o.type == 'ARMATURE' and o is not arm:
        drop(o)

# ---------- scarf ----------
# collar ring around the neck + a long tail down the back (+Y is the back)
cols = 6
rows = 22
verts = []
faces = []
import math as _m
# collar: a wrapped band around the neck (torus primitive)
bpy.ops.mesh.primitive_torus_add(major_radius=0.088, minor_radius=0.026,
                                major_segments=18, minor_segments=7,
                                location=(0.0, 0.030, 1.478))
collar = bpy.context.object
collar.name = "ScarfCollar"
collar.scale = (1.0, 0.95, 0.62)
collar.rotation_euler = (0.20, 0.0, 0.0)
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

# tail: hangs from the left shoulder down the back
tail_top = Vector((0.12, 0.13, 1.47))
tail_bot = Vector((0.10, 0.24, 0.60))
w = 0.13
tverts = []
for r in range(rows):
    t = r / (rows - 1.0)
    c = tail_top.lerp(tail_bot, t)
    # gentle S curve away from the back
    c.y += 0.045 * math.sin(t * math.pi)
    c.x += 0.02 * math.sin(t * 3.0)
    width = w * (1.0 - 0.25 * t)
    for s in (-1, 1):
        tverts.append((c.x + s * width * 0.5, c.y + s * 0.012, c.z))
off = 0
for r in range(rows - 1):
    a = off + r * 2
    faces.append((a, a + 1, a + 3, a + 2))
verts.extend(tverts)

scarf = mesh_from_pydata("Scarf", verts, faces)
sm = new_mat("ScarfCloth", (0.34, 0.05, 0.055), 0.0, 0.85)
scarf.data.materials.append(sm)
scarf.vertex_groups.new(name="neck_01")
scarf.vertex_groups.new(name="spine_03")
for v in scarf.data.vertices:
    t = min(1.0, max(0.0, (1.44 - v.co.z) / 0.30))
    scarf.vertex_groups["neck_01"].add([v.index], 1.0 - 0.85 * t, 'REPLACE')
    scarf.vertex_groups["spine_03"].add([v.index], 0.85 * t, 'REPLACE')

collar.data.materials.append(sm)
collar.vertex_groups.new(name="neck_01")
collar.vertex_groups.new(name="spine_03")
for v in collar.data.vertices:
    collar.vertex_groups["neck_01"].add([v.index], 1.0, 'REPLACE')

# ---------- cape ----------
# hangs from the shoulders down the back (+Y is the back)
cape_cols = 9
cape_rows = 14
top_z, bot_z = 1.38, 0.42
cape_verts = []
cape_faces = []
front_off = 0.012
for side in (0, 1):
    off = len(cape_verts)
    for r in range(cape_rows):
        t = r / (cape_rows - 1.0)
        z = top_z + (bot_z - top_z) * t
        halfw = 0.185 * (1.0 - 0.10 * t)
        for c in range(cape_cols):
            u = c / (cape_cols - 1.0)
            x = (u - 0.5) * 2.0 * halfw
            # billow: away from the back, more in the middle, more at the bottom
            y = 0.175 + 0.050 * math.sin(t * math.pi) + 0.030 * math.sin(u * math.pi) * (0.3 + t)
            y += 0.014 * math.sin(u * 6.0 * math.pi) * (0.35 + t)
            if side == 1:
                y += front_off
            cape_verts.append((x, y, z))
    for r in range(cape_rows - 1):
        for c in range(cape_cols - 1):
            a = off + r * cape_cols + c
            b = a + 1
            d = a + cape_cols
            e = d + 1
            if side == 0:
                cape_faces.append((a, b, e, d))
            else:
                cape_faces.append((a, d, e, b))
# stitch the edges so it is a closed shell
n_single = cape_rows * cape_cols
for r in range(cape_rows - 1):
    a = r * cape_cols
    b = (r + 1) * cape_cols
    cape_faces.append((a, b, n_single + b, n_single + a))
    a2 = r * cape_cols + cape_cols - 1
    b2 = (r + 1) * cape_cols + cape_cols - 1
    cape_faces.append((a2, n_single + a2, n_single + b2, b2))
for c in range(cape_cols - 1):
    cape_faces.append((c, n_single + c, n_single + c + 1, c + 1))
    a3 = (cape_rows - 1) * cape_cols + c
    cape_faces.append((a3, a3 + 1, n_single + a3 + 1, n_single + a3))

cape = mesh_from_pydata("Cape", cape_verts, cape_faces)
cm = new_mat("CapeCloth", (0.26, 0.035, 0.045), 0.0, 0.88)
cape.data.materials.append(cm)
for name in ("spine_03", "spine_02", "spine_01", "pelvis"):
    cape.vertex_groups.new(name=name)
for v in cape.data.vertices:
    z = v.co.z
    if z > 1.34:
        t = min(1.0, (1.46 - z) / 0.12)
        wgt = {"spine_03": 1 - 0.4 * t, "spine_02": 0.4 * t}
    elif z > 1.16:
        t = (1.34 - z) / 0.18
        wgt = {"spine_02": 1 - t, "spine_01": t}
    elif z > 0.95:
        t = (1.16 - z) / 0.21
        wgt = {"spine_01": 1 - t, "pelvis": t}
    else:
        wgt = {"pelvis": 1.0}
    for k, val in wgt.items():
        cape.vertex_groups[k].add([v.index], val, 'REPLACE')

# ---------- sword ----------
hand = arm.data.bones["hand_r"].head_local.copy()
sw_verts = []
sw_faces = []


def add_box(center, size, faces_list, verts_list, rot=None):
    cx, cy, cz = center
    sx, sy, sz = size
    idx0 = len(verts_list)
    for dx in (-0.5, 0.5):
        for dy in (-0.5, 0.5):
            for dz in (-0.5, 0.5):
                p = Vector((dx * sx, dy * sy, dz * sz))
                verts_list.append((cx + p.x, cy + p.y, cz + p.z))
    # 8 verts order: (dx,dy,dz) with dz fastest
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for a, b, c, d in f:
        faces_list.append((idx0 + a, idx0 + b, idx0 + c, idx0 + d))


# hand at (-0.735, 0.037, 1.425); blade points forward (-Y)
hx, hy, hz = hand.x, hand.y, hand.z
grip_len = 0.17
add_box((hx, hy - 0.01, hz), (0.042, grip_len, 0.042), sw_faces, sw_verts)          # grip
add_box((hx, hy - 0.11, hz), (0.24, 0.032, 0.036), sw_faces, sw_verts)              # crossguard
add_box((hx, hy + 0.09, hz), (0.06, 0.045, 0.06), sw_faces, sw_verts)               # pommel
blade_start = hy - 0.13
blade_len = 0.80
add_box((hx, blade_start - blade_len * 0.5, hz), (0.105, blade_len, 0.024), sw_faces, sw_verts)
# tip
ti = len(sw_verts)
sw_verts += [(hx - 0.0525, blade_start - blade_len, hz - 0.012),
             (hx + 0.0525, blade_start - blade_len, hz - 0.012),
             (hx + 0.0525, blade_start - blade_len, hz + 0.012),
             (hx - 0.0525, blade_start - blade_len, hz + 0.012),
             (hx, blade_start - blade_len - 0.14, hz)]
sw_faces += [(ti + 0, ti + 1, ti + 4), (ti + 1, ti + 2, ti + 4), (ti + 2, ti + 3, ti + 4), (ti + 3, ti + 0, ti + 4)]

SW_SCALE = 0.68
_hand = Vector((hx, hy, hz))
sw_verts = [tuple(_hand + (Vector(v) - _hand) * SW_SCALE) for v in sw_verts]
sword = mesh_from_pydata("Sword", sw_verts, sw_faces)
steel = new_mat("Steel", (0.72, 0.74, 0.78), 1.0, 0.28)
leather = new_mat("Grip", (0.09, 0.055, 0.04), 0.0, 0.7)
sword.data.materials.append(steel)
sword.data.materials.append(leather)
# assign leather to the grip+pommel faces (first 24 faces are grip, guard, pommel)
for i, poly in enumerate(sword.data.polygons):
    poly.material_index = 1 if i < 24 else 0
weight_to(sword, "hand_r", 1.0)

# join scarf + sword into the hero
hero = join_into([scarf, collar, cape, sword, joined], joined)
hero.name = "HeroBody"
for md in hero.modifiers:
    if md.type == 'ARMATURE':
        md.object = arm

print("FINAL verts", len(hero.data.vertices), "mats", [m.name for m in hero.data.materials])

# ---------- export ----------
deselect_all()
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=EXPORT, export_format='GLB', use_selection=True,
                          export_animations=False, export_apply=False)
print("EXPORTED", EXPORT, os.path.getsize(EXPORT))

# ---------- render ----------
os.makedirs(SHOTDIR, exist_ok=True)
bpy.ops.object.light_add(type='SUN', location=(2.5, -3.5, 4.5))
sun = bpy.context.object
sun.data.energy = 4.0
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
bpy.ops.object.light_add(type='AREA', location=(-2.5, -3.0, 2.2))
fill = bpy.context.object
fill.data.energy = 300
fill.data.size = 4
world = bpy.data.worlds.new("W")
bpy.context.scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.40, 0.43, 0.50, 1)

cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 70
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.scene.collection.objects.link(cam)
bpy.context.scene.camera = cam
target = Vector((0.0, 0.0, 0.92))

sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 18
sc.cycles.device = 'CPU'
sc.render.resolution_x = 460
sc.render.resolution_y = 700
sc.render.image_settings.file_format = 'PNG'

views = {"front": 0.0, "side": 90.0, "back": 180.0, "q34": 35.0}
for name, deg in views.items():
    a = math.radians(deg)
    dist = 4.6
    cam.location = (math.sin(a) * dist, -math.cos(a) * dist, 1.05)
    direction = target - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(SHOTDIR, "hero_%s.png" % name)
    bpy.ops.render.render(write_still=True)
    print("SHOT", name)

# close-up on the head and shoulders
sc.render.resolution_x = 640
sc.render.resolution_y = 640
for name, deg in (("close", 30.0), ("closefront", 5.0)):
    a = math.radians(deg)
    cam.location = (math.sin(a) * 1.5, -math.cos(a) * 1.5, 1.66)
    direction = Vector((0.0, 0.02, 1.52)) - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(SHOTDIR, "hero_%s.png" % name)
    bpy.ops.render.render(write_still=True)
    print("SHOT", name)
