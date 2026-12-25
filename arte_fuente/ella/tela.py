"""Tela: simulacion con gravedad en la pose de brazos bajos, y vuelta a la pose base del rig."""
import math
import bpy
import numpy as np
from mathutils import Matrix, Vector
from kit import *

# La pose en la que cae la tela: es la que se ve casi siempre en el juego.
DOWN = {"UpperArm_L": ("Y", 1.27), "UpperArm_R": ("Y", -1.27), "LowerArm_L": ("Z", -0.12), "LowerArm_R": ("Z", 0.12)}


def pose(rig, turns):
    """Aplica giros en ejes del mundo; {} vuelve a la pose base."""
    for b in rig.pose.bones:
        b.matrix_basis = Matrix.Identity(4)
    for n, (axis, turn) in turns.items():
        b = rig.pose.bones[n]
        rest = b.bone.matrix_local.to_3x3()
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = (rest.inverted() @ Matrix.Rotation(turn, 3, axis) @ rest).to_quaternion()
    bpy.context.view_layer.update()


def bone_moves(rig):
    return {b.name: np.array(b.matrix @ b.bone.matrix_local.inverted()) for b in rig.pose.bones}


def skin_with(moves, points, bones, back=False):
    """Mueve cada punto con sus huesos (o deshace ese movimiento)."""
    out = []
    for p, w in zip(points, bones):
        total = sum(w.values())
        m = sum(moves[n] * (k / total) for n, k in w.items())
        if back:
            m = np.linalg.inv(m)
        out.append(m[:3, :3] @ np.asarray(p, float) + m[:3, 3])
    return np.array(out)


def drape(points, pattern, faces, pins, body, frames=70, bend=0.02, stretch=9.0, mass=0.10, near=0.0025, quality=10, gravity=1.0):
    """Deja caer la tela. `pattern`: el molde estirado (de donde salen los fruncidos). Devuelve los puntos finales."""
    sc = bpy.context.scene
    me = bpy.data.meshes.new("sim")
    me.from_pydata([tuple(p) for p in points], [], faces)
    o = bpy.data.objects.new("sim", me)
    sc.collection.objects.link(o)
    o.shape_key_add(name="Basis")
    write(o.shape_key_add(name="molde", from_mix=False).data, pattern)
    o.data.shape_keys.key_blocks["molde"].value = 0.0
    o.active_shape_key_index = 0
    group = o.vertex_groups.new(name="fijo")
    for i in pins:
        group.add([i], 1.0, "REPLACE")
    if not any(m.type == "COLLISION" for m in body.modifiers):
        body.modifiers.new("Collision", "COLLISION")
    body.collision.thickness_outer, body.collision.cloth_friction = 0.003, 3.0
    m = o.modifiers.new("Tela", "CLOTH")
    s, c = m.settings, m.collision_settings
    s.effector_weights.gravity = gravity
    s.quality, s.mass, s.air_damping = quality, mass, 2.0
    s.tension_stiffness = s.compression_stiffness = stretch
    s.shear_stiffness, s.bending_stiffness = stretch * 0.4, bend
    s.tension_damping = s.compression_damping = 6.0
    s.shear_damping, s.bending_damping = 4.0, 0.6
    s.vertex_group_mass, s.pin_stiffness, s.rest_shape_key = "fijo", 1.0, o.data.shape_keys.key_blocks["molde"]
    c.use_collision, c.distance_min, c.collision_quality = True, near, 3
    c.use_self_collision, c.self_distance_min = True, 0.0016
    sc.frame_start, sc.frame_end = 1, frames
    m.point_cache.frame_start, m.point_cache.frame_end = 1, frames
    for f in range(1, frames + 1):
        sc.frame_set(f)
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    out = coords(ev.data.vertices)
    sc.frame_set(1)
    bpy.data.objects.remove(o, do_unlink=True)
    return out


def even(rows, rounds, wrap=True, keep=()):
    """Suaviza una malla de filas (filas, columnas, 3). `keep`: filas que no se mueven."""
    p = np.array(rows, float)
    fixed = {k % len(p): p[k].copy() for k in keep}
    for _ in range(rounds):
        side = (np.roll(p, 1, 1) + np.roll(p, -1, 1)) / 2 if wrap else np.concatenate([p[:, :1], (p[:, :-2] + p[:, 2:]) / 2, p[:, -1:]], 1)
        up = np.concatenate([p[:1], (p[:-2] + p[2:]) / 2, p[-1:]], 0)
        p = p * 0.5 + side * 0.25 + up * 0.25
        for k, v in fixed.items():
            p[k] = v
    return p


def finer(rows, wrap=True):
    """Duplica filas y columnas con curvas suaves: pliegues grandes y limpios, sin arrugas chicas."""
    p = np.array(rows, float)

    def mid(q, axis, loop):
        a, d = (np.roll(q, 1, axis), np.roll(q, -2, axis))
        b, c = q, np.roll(q, -1, axis)
        m = (9 * (b + c) - a - d) / 16
        if not loop:
            m = np.moveaxis(m, axis, 0)
            e = np.moveaxis((b + c) / 2, axis, 0)
            m[0], m[-2] = e[0], e[-2]
            m = np.moveaxis(m, 0, axis)
        n = q.shape[axis]
        out = np.empty([s * 2 if i == axis else s for i, s in enumerate(q.shape)])
        out[tuple(slice(0, None, 2) if i == axis else slice(None) for i in range(3))] = q
        out[tuple(slice(1, None, 2) if i == axis else slice(None) for i in range(3))] = m
        return out if loop else np.take(out, range(2 * n - 1), axis)
    return mid(mid(p, 1, wrap), 0, False)


def valleys(rows, wrap=True, rounds=10, lo=0.0008, hi=0.0020, outward=None, across=False):
    """0 en lo alto de la tela y 1 en el fondo de los pliegues: ahi va la sombra dibujada. `across`: solo pliegues verticales."""
    p = np.array(rows, float)
    if across:
        soft = p
        for _ in range(rounds):
            soft = soft * 0.5 + (np.roll(soft, 1, 1) + np.roll(soft, -1, 1)) * 0.25
    else:
        soft = even(p, rounds, wrap)
    du = np.roll(p, -1, 1) - np.roll(p, 1, 1) if wrap else np.gradient(p, axis=1)
    dv = np.gradient(p, axis=0)
    n = np.cross(du, dv)
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    if outward is not None:
        n *= np.sign((n * (p - outward)).sum())                        # Un solo sentido por pieza: un pliegue doblado no invierte la luz.
    depth = -((p - soft) * n).sum(2)
    t = np.clip((depth - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def facing(rows, wrap=True, outward=(0, 0, 0), groups=None):
    """Normal de cada punto de la malla. `groups`: columnas del mismo panel; la normal no cruza de un panel a otro."""
    p = np.array(rows, float)
    if groups is None:
        du = np.roll(p, -1, 1) - np.roll(p, 1, 1) if wrap else np.gradient(p, axis=1)
    else:
        g = np.array(groups)
        n = len(g)
        nxt = np.array([(k + 1) % n if g[(k + 1) % n] == g[k] else k for k in range(n)])
        prv = np.array([(k - 1) % n if g[(k - 1) % n] == g[k] else k for k in range(n)])
        du = p[:, nxt] - p[:, prv]
    m = np.cross(du, np.gradient(p, axis=0))
    m /= np.maximum(np.linalg.norm(m, axis=2, keepdims=True), 1e-9)
    return m * np.sign((m * (p - np.asarray(outward))).sum())           # Un solo sentido por pieza, tambien dentro de los pliegues.


def hull_radius(angles, radii):
    """Contorno convexo de una seccion: la tela puentea los huecos del cuerpo en vez de copiarlos."""
    pts = sorted({(round(math.sin(a) * r, 6), round(-math.cos(a) * r, 6)) for a, r in zip(angles, radii)})

    def half(seq):
        h = []
        for p in seq:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(p)
        return h[:-1]
    ring = half(pts) + half(pts[::-1])
    out = []
    for a in angles:
        d = (math.sin(a), -math.cos(a))
        best = 0.0
        for (x0, y0), (x1, y1) in zip(ring, ring[1:] + ring[:1]):
            ex, ey = x1 - x0, y1 - y0
            det = d[0] * ey - d[1] * ex
            if abs(det) < 1e-12:
                continue
            t = (x0 * ey - y0 * ex) / det
            s = (x0 * d[1] - y0 * d[0]) / det
            if t > 0 and -1e-6 <= s <= 1 + 1e-6:
                best = max(best, t)
        out.append(best)
    return np.array(out)
