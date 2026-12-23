import bpy, sys, os, math
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
char_path = argv[0]
out_path = argv[1]
wanted = argv[2].split(",")
flip = argv[3] if len(argv) > 3 else "none"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=char_path)
char_arms = [o for o in bpy.data.objects if o.type == 'ARMATURE']
tgt = char_arms[0]
char_objs = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath="/tmp/ual/AnimationLibrary_Godot_Standard.gltf")
src = [o for o in bpy.data.objects if o.type == 'ARMATURE' and o is not tgt][0]

MAP = {"DEF-hips": "Hips", "DEF-spine.001": "Spine", "DEF-spine.002": "Spine1",
       "DEF-spine.003": "Spine2", "DEF-neck": "Neck", "DEF-head": "Head"}
for s in ("L", "R"):
    t = "Left" if s == "L" else "Right"
    MAP.update({f"DEF-shoulder.{s}": f"{t}Shoulder", f"DEF-upper_arm.{s}": f"{t}Arm",
                f"DEF-forearm.{s}": f"{t}ForeArm", f"DEF-hand.{s}": f"{t}Hand",
                f"DEF-thigh.{s}": f"{t}UpLeg", f"DEF-shin.{s}": f"{t}Leg",
                f"DEF-foot.{s}": f"{t}Foot", f"DEF-toe.{s}": f"{t}ToeBase"})
    for fng, cap in (("f_index", "Index"), ("f_middle", "Middle"), ("f_ring", "Ring"), ("f_pinky", "Pinky")):
        for i in (1, 2, 3):
            MAP[f"DEF-{fng}.0{i}.{s}"] = f"{t}Hand{cap}{i}"
    for i in (1, 2, 3):
        MAP[f"DEF-thumb.0{i}.{s}"] = f"{t}HandThumb{i}"

src_rest = {n: src.data.bones[n].matrix_local.copy() for n in MAP}
tgt_rest = {v: tgt.data.bones[v].matrix_local.copy() for v in MAP.values()}
scale = tgt_rest["Hips"].translation.z / src_rest["DEF-hips"].translation.z

if flip == "z180":
    F3 = Matrix.Rotation(math.pi, 3, 'Z')
elif flip == "x180":
    F3 = Matrix.Rotation(math.pi, 3, 'X')
else:
    F3 = Matrix.Identity(3)

order = []
def walk(b):
    order.append(b.name)
    for c in b.children:
        walk(c)
for b in tgt.data.bones:
    if b.parent is None:
        walk(b)
tgt_bone_by_name = {b.name: b for b in tgt.data.bones}
if tgt.animation_data is None:
    tgt.animation_data_create()

def set_action(obj, act):
    ad = obj.animation_data or obj.animation_data_create()
    ad.action = act
    if hasattr(ad, "action_slot") and act is not None and len(act.slots):
        ad.action_slot = act.slots[0]

frames_out = {}
for act in list(bpy.data.actions):
    if act.name not in wanted:
        continue
    set_action(src, act)
    fr = act.frame_range
    f0, f1 = int(math.floor(fr[0])), int(math.ceil(fr[1]))
    baked = []
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        bpy.context.view_layer.update()
        poses = {}
        for sname, tname in MAP.items():
            Ms = src.pose.bones[sname].matrix.copy()
            Rs = src_rest[sname]
            Rt = tgt_rest[tname]
            Rs3 = Rs.to_3x3()
            D3 = Ms.to_3x3() @ Rs3.inverted()
            D3 = F3 @ D3 @ F3.inverted()
            M3 = D3 @ Rt.to_3x3()
            t = Rt.translation.copy()
            if tname == "Hips":
                d = Ms.translation - Rs.translation
                t = Rt.translation + Vector((-d.x, d.y, d.z)) * scale
            poses[tname] = Matrix.Translation(t) @ M3.to_4x4()
        # apply in hierarchy order using pose matrices (Blender computes basis)
        for bn in order:
            pb = tgt.pose.bones[bn]
            if bn in poses:
                pb.matrix = poses[bn]
            else:
                pb.matrix_basis = Matrix.Identity(4)
            bpy.context.view_layer.update()
        for bn in order:
            pb = tgt.pose.bones[bn]
            loc, rot, sca = pb.matrix_basis.decompose()
            baked.append((bn, loc.copy(), rot.copy(), sca.copy()))
    frames_out[act.name] = (f0, f1, baked)

src.animation_data.action = None
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)

for name, (f0, f1, baked) in frames_out.items():
    act = bpy.data.actions.new(name)
    tgt.animation_data.action = act
    if hasattr(tgt.animation_data, "action_slot") and len(act.slots) == 0:
        try:
            slot = act.slots.new(id_type='OBJECT', name=tgt.name)
            tgt.animation_data.action_slot = slot
        except Exception as e:
            print("slot warn", e)
    nbones = f1 - f0 + 1
    per_frame = len(baked) // nbones
    idx = 0
    for fi in range(nbones):
        f = f0 + fi
        bpy.context.scene.frame_set(f)
        frame_data = []
        for bi in range(per_frame):
            bn, loc, rot, sca = baked[idx]
            idx += 1
            pb = tgt.pose.bones[bn]
            pb.rotation_mode = 'QUATERNION'
            pb.location = loc
            pb.rotation_quaternion = rot
            pb.scale = sca
            frame_data.append(bn)
        for bn in frame_data:
            pb = tgt.pose.bones[bn]
            pb.keyframe_insert("location", frame=f, group=bn)
            pb.keyframe_insert("rotation_quaternion", frame=f, group=bn)
            pb.keyframe_insert("scale", frame=f, group=bn)
    act.use_fake_user = True
    print("ACTION", name, f0, f1)

for pb in tgt.pose.bones:
    pb.matrix_basis = Matrix.Identity(4)
tgt.animation_data.action = None
for o in list(bpy.data.objects):
    if o not in char_objs:
        bpy.data.objects.remove(o, do_unlink=True)
for o in bpy.data.objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = tgt
bpy.ops.export_scene.gltf(filepath=out_path, export_format='GLB', use_selection=True,
                          export_animations=True, export_animation_mode='ACTIONS',
                          export_bake_animation=False, export_apply=False)
print("EXPORTED", out_path, "flip", flip)
