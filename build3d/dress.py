import bpy, math, sys
from mathutils import Vector, Matrix

SRC = "/tmp/rawi-godot/assets/models/hero_none.glb"
OUT = "/tmp/rawi-godot/assets/models/hero_dressed.glb"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
mesh_obj = [o for o in bpy.data.objects if o.type == 'MESH'][0]

# drop baked actions
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)

bones = arm.data.bones

def bpos(name):
    b = bones.get(name)
    return b.head_local.copy() if b else Vector((0, 0, 0))

hips = bpos("Hips")
spine = bpos("Spine")
chest = bpos("Spine2")
neck = bpos("Neck")
head = bpos("Head")
headtop = bpos("HeadTop_End")
lsh = bpos("LeftShoulder")
rsh = bpos("RightShoulder")
larm = bpos("LeftArm")
rarm = bpos("RightArm")
lfore = bpos("LeftForeArm")
rfore = bpos("RightForeArm")
lhand = bpos("LeftHand")
rhand = bpos("RightHand")
lupleg = bpos("LeftUpLeg")
rupleg = bpos("RightUpLeg")
lknee = bpos("LeftLeg")
rknee = bpos("RightLeg")

print("POS hips", hips, "chest", chest, "head", head, "headtop", headtop, "lhand", lhand, "rhand", rhand)

def make_mat(name, color, rough=0.85, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = False
    bsdf = None
    for n in m.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            bsdf = n
            break
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    if "Metallic" in bsdf.inputs:
        bsdf.inputs["Metallic"].default_value = metal
    return m

CREAM = make_mat("Cloth_Cream", (0.79, 0.70, 0.48, 1))
CLOAK = make_mat("Cloth_Cloak", (0.16, 0.030, 0.022, 1))
LEATHER = make_mat("Leather", (0.10, 0.048, 0.020, 1))
STEEL = make_mat("Steel", (0.45, 0.47, 0.50, 1), rough=0.35, metal=1.0)
SKIN_TONE = make_mat("Wrap", (0.62, 0.50, 0.32, 1))

def tube(name, rings, mat, segs=20, angle_from=0.0, angle_to=math.tau, cap_top=False, cap_bottom=False):
    """rings: list of (z, rx, ry, cx, cy)"""
    verts = []
    faces = []
    closed = abs((angle_to - angle_from) - math.tau) < 1e-6
    n = segs if closed else segs + 1
    for (z, rx, ry, cx, cy) in rings:
        for i in range(n):
            a = angle_from + (angle_to - angle_from) * (i / (segs if closed else segs))
            verts.append((cx + math.cos(a) * rx, cy + math.sin(a) * ry, z))
    per = n
    for r in range(len(rings) - 1):
        for i in range(per if closed else per - 1):
            a0 = r * per + i
            a1 = r * per + (i + 1) % per
            b0 = (r + 1) * per + i
            b1 = (r + 1) * per + (i + 1) % per
            faces.append((a0, b0, b1, a1))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return ob

def box(name, center, size, mat, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center)
    ob = bpy.context.object
    ob.name = name
    ob.scale = size
    if rot:
        ob.rotation_euler = rot
    ob.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return ob

def skin(ob, weights):
    """weights: list of (bone_name, weight) applied to every vertex, or callable(v)->list"""
    mod = ob.modifiers.new("Armature", 'ARMATURE')
    mod.object = arm
    ob.parent = arm
    groups = {}
    for v in ob.data.vertices:
        ws = weights(v) if callable(weights) else weights
        for (bn, w) in ws:
            if bn not in groups:
                groups[bn] = ob.vertex_groups.new(name=bn)
            if w > 0.0:
                groups[bn].add([v.index], w, 'REPLACE')

# ---------------- thawb (long tunic)
robe_rings = [
    (chest.z - 0.02, 0.185, 0.145, 0, 0),
    (hips.z + 0.10, 0.195, 0.150, 0, 0),
    (hips.z - 0.20, 0.225, 0.180, 0, 0),
    (hips.z - 0.45, 0.255, 0.210, 0, 0),
    (0.22, 0.275, 0.230, 0, 0),
    (0.06, 0.285, 0.240, 0, 0),
]
robe = tube("Thawb", robe_rings, CREAM, segs=24)

def robe_weights(v):
    z = v.co.z
    if z > hips.z + 0.02:
        return [("Spine", 0.7), ("Spine1", 0.3)]
    if z > hips.z - 0.25:
        return [("Hips", 1.0)]
    t = min(1.0, (hips.z - 0.25 - z) / 0.6)
    side = "Left" if v.co.x > 0 else "Right"
    return [("Hips", 1.0 - t * 0.75), (side + "UpLeg", t * 0.75)]

skin(robe, robe_weights)

# ---------------- sleeves
def sleeve(side, sh, arm_, fore, hand):
    name = "Sleeve" + side
    rings = []
    d = (fore - arm_).normalized()
    for i, t in enumerate([0.0, 0.35, 0.75, 1.0]):
        p = arm_ + (fore - arm_) * t
        r = 0.072 - 0.012 * t
        rings.append((p.z, r, r, p.x, p.y))
    ob = tube(name, rings, CREAM, segs=12)
    # weight along the arm
    def w(v):
        t = (v.co.z - arm_.z) / max(0.001, (fore.z - arm_.z))
        t = max(0.0, min(1.0, t))
        return [(side + "Arm", 1.0 - t), (side + "ForeArm", t)]
    skin(ob, w)
    return ob

sleeve("Left", lsh, larm, lfore, lhand)
sleeve("Right", rsh, rarm, rfore, rhand)

# ---------------- cloak over the shoulders (open at the front)
cloak_rings = [
    (neck.z - 0.02, 0.150, 0.125, 0, 0),
    (chest.z + 0.06, 0.215, 0.165, 0, 0),
    (chest.z - 0.10, 0.235, 0.185, 0, 0),
]
cloak = tube("Cloak", cloak_rings, CLOAK, segs=24)

def cloak_weights(v):
    z = v.co.z
    if z > chest.z:
        return [("Spine2", 1.0)]
    if z > hips.z:
        return [("Spine1", 0.6), ("Spine2", 0.4)]
    return [("Spine", 0.5), ("Hips", 0.5)]

skin(cloak, cloak_weights)

# ---------------- belt
belt = tube("Belt", [(hips.z + 0.06, 0.20, 0.155, 0, 0), (hips.z - 0.02, 0.205, 0.16, 0, 0)], LEATHER, segs=20)
skin(belt, [("Hips", 1.0)])

# ---------------- head wrap
wrap = tube("HeadWrap", [
    (head.z + 0.02, 0.115, 0.115, head.x, head.y),
    (head.z + 0.09, 0.125, 0.125, head.x, head.y),
    (headtop.z - 0.02, 0.09, 0.09, head.x, head.y),
], SKIN_TONE, segs=16, cap_top=True)
skin(wrap, [("Head", 1.0)])

# scarf tail from the neck over the left shoulder
scarf = box("ScarfTail", Vector((lsh.x * 0.7, neck.y + 0.02, chest.z - 0.15)), Vector((0.10, 0.03, 0.34)), CLOAK,
            rot=(math.radians(6), 0, math.radians(4)))
skin(scarf, [("Spine2", 0.7), ("Spine1", 0.3)])

# ---------------- sword in the right hand
blade = box("SwordBlade", Vector((0, 0, -0.45)), Vector((0.05, 0.014, 0.72)), STEEL)
guard = box("SwordGuard", Vector((0, 0, -0.06)), Vector((0.19, 0.035, 0.035)), LEATHER)
grip = box("SwordGrip", Vector((0, 0, 0.06)), Vector((0.038, 0.038, 0.18)), LEATHER)
pommel = box("SwordPommel", Vector((0, 0, 0.17)), Vector((0.055, 0.055, 0.045)), STEEL)

# join sword parts
bpy.ops.object.select_all(action='DESELECT')
for o in (blade, guard, grip, pommel):
    o.select_set(True)
bpy.context.view_layer.objects.active = blade
bpy.ops.object.join()
sword = bpy.context.object
sword.name = "Sword"
# place it in the right hand, blade pointing down
sword.rotation_euler = (math.radians(90), math.radians(0), math.radians(0))
sword.location = Vector((rhand.x, rhand.y, rhand.z - 0.10))
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
skin(sword, [("RightHand", 1.0)])

# ---------------- export
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True,
                          export_animations=False, export_apply=False)
print("EXPORTED", OUT)
