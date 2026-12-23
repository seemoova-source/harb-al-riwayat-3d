import bpy, sys, os, math

argv = sys.argv[sys.argv.index("--") + 1:]
glb = argv[0]
action = argv[1]
frames = [int(x) for x in argv[2].split(",")]
outdir = argv[3]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
meshes = [o for o in bpy.data.objects if o.type == 'MESH']
print("MESHES", [(m.name, len(m.data.vertices), [md.type for md in m.modifiers]) for m in meshes])
if action != "none":
    act = bpy.data.actions.get(action)
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act
    if hasattr(ad, "action_slot") and len(act.slots):
        ad.action_slot = act.slots[0]

for f in frames:
    bpy.context.scene.frame_set(f)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    for m in meshes:
        ev = m.evaluated_get(dg)
        bb = [ev.matrix_world @ __import__("mathutils").Vector(c) for c in ev.bound_box]
        xs = [v.x for v in bb]; ys = [v.y for v in bb]; zs = [v.z for v in bb]
        print("F%d BBOX %s x[%.2f,%.2f] y[%.2f,%.2f] z[%.2f,%.2f]" % (f, m.name, min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)))

bpy.ops.object.light_add(type='SUN', location=(3, -4, 6))
bpy.context.object.data.energy = 4.0
bpy.context.object.rotation_euler = (math.radians(50), 0, math.radians(25))
bpy.ops.object.light_add(type='AREA', location=(-3, -4, 3))
bpy.context.object.data.energy = 400
bpy.context.object.data.size = 6
world = bpy.data.worlds.new("W")
bpy.context.scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.44, 0.5, 1)

cam_data = bpy.data.cameras.new("Cam")
cam_data.type = 'ORTHO'
cam_data.ortho_scale = 2.4
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.scene.collection.objects.link(cam)
cam.location = (0.9, -6.0, 0.95)
cam.rotation_euler = (math.radians(90), 0, 0)
bpy.context.scene.camera = cam

sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 16
sc.cycles.device = 'CPU'
sc.render.resolution_x = 300
sc.render.resolution_y = 500
sc.render.image_settings.file_format = 'PNG'
for f in frames:
    sc.frame_set(f)
    sc.render.filepath = os.path.join(outdir, "f%03d.png" % f)
    bpy.ops.render.render(write_still=True)
    print("FRAME", f)
