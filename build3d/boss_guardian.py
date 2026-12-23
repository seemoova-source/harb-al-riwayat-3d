import bpy, bmesh, math, os, sys
from mathutils import Vector

Q = "/workspace/rawi-3d/quat/"
ORC = "/tmp/races/Orc_Male.glb"
OUT_DIR = Q + "outfit/"
EXPORT = "/workspace/rawi-3d/boss_guardian.glb"
SHOTDIR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/bg"

KEEP = [
    "Male_Ranger_Acc_Pauldron",
    "Male_Ranger_Body",
    "Male_Ranger_Body_Belts",
    "Male_Ranger_Feet_Boots",
    "Male_Ranger_Feet_KneePads",
    "Male_Ranger_Arms_Bracer",
    "Male_Ranger_Legs",
]

def drop(o):
    bpy.data.objects.remove(o, do_unlink=True)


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


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ORC)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
orc_meshes = [o for o in bpy.data.objects if o.type == 'MESH']
print("ORC", [o.name for o in orc_meshes])
main = max(orc_meshes, key=lambda o: len(o.data.vertices))

before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=OUT_DIR + "Male_Ranger.gltf")
new = [o for o in bpy.data.objects if o not in before]
armor = []
for o in new:
    if o.type == 'MESH':
        if o.name in KEEP:
            armor.append(o)
        else:
            drop(o)
    elif o.type == 'ARMATURE':
        drop(o)
print("ARMOR", [o.name for o in armor])

joined = join_into(armor + [main], main)
joined.name = "BossGuardian"
for md in joined.modifiers:
    if md.type == 'ARMATURE':
        md.object = arm

# darken the armour so it reads as a stone guardian, keep the orc skin as is
for m in joined.data.materials:
    if m is None:
        continue
    if not m.name.startswith("MI_Orc") and not m.name.startswith("MI_Eyes") and not m.name.startswith("MI_FantasyHair"):
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        if bsdf:
            base = bsdf.inputs["Base Color"]
            if base.is_linked:
                src = base.links[0].from_socket
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = 'RGBA'
                mix.blend_type = 'MULTIPLY'
                mix.inputs["Factor"].default_value = 1.0
                mix.inputs[7].default_value = (0.34, 0.35, 0.40, 1.0)
                nt.links.new(src, mix.inputs[6])
                nt.links.new(mix.outputs[2], base)
            if "Metallic" in bsdf.inputs:
                bsdf.inputs["Metallic"].default_value = 0.30
            if "Roughness" in bsdf.inputs:
                bsdf.inputs["Roughness"].default_value = 0.66

print("FINAL verts", len(joined.data.vertices), "mats", [m.name for m in joined.data.materials])

deselect_all()
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=EXPORT, export_format='GLB', use_selection=True,
                          export_animations=False, export_apply=False)
print("EXPORTED", EXPORT, os.path.getsize(EXPORT))

# ---- render check ----
os.makedirs(SHOTDIR, exist_ok=True)
bpy.ops.object.light_add(type='SUN', location=(2.5, -3.5, 4.5))
sun = bpy.context.object
sun.data.energy = 3.2
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
world = bpy.data.worlds.new("W")
bpy.context.scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.40, 0.43, 0.50, 1)
cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 70
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.scene.collection.objects.link(cam)
bpy.context.scene.camera = cam
target = Vector((0.0, 0.0, 0.95))
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 16
sc.cycles.device = 'CPU'
sc.render.resolution_x = 460
sc.render.resolution_y = 700
sc.render.image_settings.file_format = 'PNG'
for name, deg in (("front", 0.0), ("q34", 35.0)):
    a = math.radians(deg)
    cam.location = (math.sin(a) * 4.4, -math.cos(a) * 4.4, 1.05)
    d = target - cam.location
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(SHOTDIR, "boss_%s.png" % name)
    bpy.ops.render.render(write_still=True)
    print("SHOT", name)
