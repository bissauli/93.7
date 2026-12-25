"""Renderiza el .blend.  blender -b x.blend --python ver.py -- <prefijo> <vista:angulo[:shape=valor,...]> ...
vistas: cara, torso, cuerpo, manos, pies"""
import bpy, sys, math
from mathutils import Vector
A = sys.argv[sys.argv.index("--") + 1:]
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
sc.eevee.taa_render_samples = 8
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("fondo"); w.use_nodes = True; sc.world = w
w.node_tree.nodes["Background"].inputs[0].default_value = (0.50, 0.52, 0.56, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.0
sc.render.film_transparent = True
sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sc.collection.objects.link(sun); sun.data.energy = 3.0; sun.data.use_shadow = False
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
VIEW = {"cara": ((0, -0.03, 1.268), 0.34, (900, 900)), "gesto": ((0, -0.03, 1.232), 0.195, (900, 700)), "ojos": ((0, -0.03, 1.30), 0.17, (1200, 700)), "torso": ((0, 0, 1.18), 0.72, (900, 900)), "cuerpo": ((0, 0, 0.77), 1.66, (900, 1350)), "ancho": ((0, 0, 0.77), 1.66, (1350, 1350)),
        "mano_r": ((-0.57, 0, 1.10), 0.26, (800, 800)), "pies": ((0, -0.03, 0.10), 0.36, (900, 600)), "pecho": ((0, -0.03, 1.07), 0.36, (1000, 900)), "falda": ((0, 0, 0.55), 0.95, (900, 900)), "conejo": ((-0.30, 0, 0.42), 0.56, (900, 900)), "hombro": ((0.10, -0.03, 1.08), 0.22, (900, 900)), "manga": ((0.17, -0.02, 1.0), 0.40, (900, 900)), "puno": ((0.27, 0, 0.83), 0.22, (900, 900)), "nuca": ((0, 0.03, 1.25), 0.20, (900, 900)), "escote": ((0, -0.08, 1.085), 0.13, (900, 900)), "tabla": ((0.17, 0.02, 0.52), 0.28, (900, 900))}
CURL = {"Index": (0.95, 1.20, 0.75), "Middle": (1.02, 1.25, 0.75), "Ring": (1.08, 1.25, 0.75), "Little": (1.12, 1.20, 0.75)}
POSE = {"UpperArm_L": ("Y", 1.33), "UpperArm_R": ("Y", -1.06), "LowerArm_L": ("Z", -0.16), "LowerArm_R": ("Z", 0.10), "conejo_1": ("Y", -0.38), "ThumbProximal_R": ("Z", -0.34, "X", 0.10), "ThumbIntermediate_R": ("Z", -0.30, "Y", -0.10), "ThumbDistal_R": ("Z", -0.45, "Y", -0.15)}
for f, turns in CURL.items():
    for part, t in zip(("Proximal", "Intermediate", "Distal"), turns):
        POSE[f + part + "_R"] = ("Y", -t)
        POSE[f + part + "_L"] = ("Y", 0.16 + 0.05 * "IndexMiddleRingLittle".index(f) / 10)
TESTS = {
    "paso": {"UpperLeg_L": ("X", -0.55), "LowerLeg_L": ("X", 0.30), "UpperLeg_R": ("X", 0.35), "LowerLeg_R": ("X", 0.45), "Foot_R": ("X", 0.35), "Toe_R": ("X", -0.4), "Spine": ("Z", 0.10), "UpperArm_L": ("Y", 1.27, "X", 0.35),
             "falda_1_1": ("X", -0.42), "falda_2_1": ("X", -0.25), "falda_8_1": ("X", -0.18), "falda_4_1": ("X", 0.10), "falda_5_1": ("X", 0.30), "falda_6_1": ("X", 0.22)},
    "brazo": {"UpperArm_L": ("Y", -0.75), "LowerArm_L": ("Y", -1.1), "Head": ("Z", 0.5, "X", 0.15), "Neck": ("Z", 0.25), "Chest": ("Z", 0.15)},
    "timida": {"Head": ("X", 0.22, "Y", 0.10), "Neck": ("X", 0.08), "UpperArm_L": ("Y", 1.30, "X", -0.55), "LowerArm_L": ("X", -0.6, "Z", -1.5)},
}
import os
POSE.update(TESTS.get(os.environ.get("POSE", ""), {}))
rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
if rig and not (rig.animation_data and rig.animation_data.action):
    from mathutils import Matrix
    for n, turns in POSE.items():
        b = rig.pose.bones.get(n)
        if not b:
            print("line sin hueso", n); continue
        rest = b.bone.matrix_local.to_3x3()
        spin = Matrix.Identity(3)
        for axis, turn in zip(turns[::2], turns[1::2]):
            spin = Matrix.Rotation(turn, 3, axis) @ spin
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = (rest.inverted() @ spin @ rest).to_quaternion()
    bpy.context.view_layer.update()
for v in A[1:]:
    name, ang, *keys = v.split(":")
    at, size, res = VIEW[name]
    pitch = 0.0
    if "/" in ang:
        ang, pitch = ang.split("/")
    a, p = math.radians(float(ang)), math.radians(float(pitch))
    d = Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p)))
    cam.data.type = "PERSP"; cam.data.lens = 85; dist = size * 85 / 36
    cam.location = Vector(at) + d * dist; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); cam.data.clip_start = 0.01
    s = Vector((math.sin(a - 0.75), -math.cos(a - 0.75), 0.85)); sun.rotation_euler = (-s).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res
    for o in bpy.data.objects:
        if o.type == "MESH" and o.data.shape_keys:
            for k in o.data.shape_keys.key_blocks: k.value = 0
            for e in (keys[0].split(",") if keys else []):
                n, x = e.split("=")
                if n in o.data.shape_keys.key_blocks: o.data.shape_keys.key_blocks[n].value = float(x)
    sc.render.filepath = "%s_%s_%s%s.png" % (A[0], name, ang, ("_" + keys[0].replace("=", "").replace(",", "")) if keys else "")
    bpy.ops.render.render(write_still=True)
