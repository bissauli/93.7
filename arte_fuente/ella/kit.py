"""Herramientas para armar a Ella. Metros, Z arriba, mira a -Y (vista frontal de Blender), +X es su izquierda."""
import math, random
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def activate(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.hide_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def coords(data):
    a = np.empty(len(data) * 3, np.float32)
    data.foreach_get("co", a)
    return a.reshape(-1, 3).astype(float)


def write(data, co):
    data.foreach_set("co", np.asarray(co, np.float32).ravel())


def layers(o):
    return [b.data for b in o.data.shape_keys.key_blocks] if o.data.shape_keys else [o.data.vertices]


def remap(o, fn):
    """Pasa todos los puntos (y todas las shape keys) por `fn`."""
    done = [fn(coords(d)) for d in layers(o)]
    for d, co in zip(layers(o), done):
        write(d, co)
    write(o.data.vertices, done[0])
    o.data.update()


def bake_transform(o):
    m = np.array(o.matrix_world)
    remap(o, lambda p: p @ m[:3, :3].T + m[:3, 3])
    if o.matrix_world.determinant() < 0:
        o.data.flip_normals()
    o.parent = None
    o.matrix_world = Matrix.Identity(4)


def keep_shapes(o, table):
    """`table`: nombre nuevo -> [(shape original, peso), ...]. Las demas se van."""
    blocks = o.data.shape_keys.key_blocks
    base = coords(blocks[0].data)
    made = {n: sum(((coords(blocks[old].data) - base) * w for old, w in recipe), np.zeros_like(base)) for n, recipe in table.items()}
    rest = base + made.pop("REST", 0)
    o.shape_key_clear()
    write(o.data.vertices, rest)
    o.shape_key_add(name="Basis")
    for n, delta in made.items():
        write(o.shape_key_add(name=n, from_mix=False).data, rest + delta)


def islands(o):
    """Caras unidas en la malla y en el UV: [(caras, (u0, v0, u1, v1))], con V desde arriba."""
    me = o.data
    uv = me.uv_layers.active.data
    parent = {}

    def find(a):
        parent.setdefault(a, a)
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for p in me.polygons:
        first = find(p.vertices[0])
        for i in p.loop_indices:
            v = me.loops[i].vertex_index
            c, t = me.vertices[v].co, uv[i].uv
            parent[find((round(c.x, 5), round(c.y, 5), round(c.z, 5), round(t.x, 4), round(t.y, 4)))] = find(first)
            parent[find(v)] = find(first)
    groups = {}
    for p in me.polygons:
        groups.setdefault(find(p.vertices[0]), []).append(p.index)
    out = []
    for faces in groups.values():
        t = np.array([uv[i].uv[:] for f in faces for i in me.polygons[f].loop_indices])
        out.append((faces, (t[:, 0].min(), 1 - t[:, 1].max(), t[:, 0].max(), 1 - t[:, 1].min())))
    return out


def delete_faces(o, faces):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in set(faces)], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()


def copy(o, name):
    twin = o.copy()
    twin.data = o.data.copy()
    twin.name = twin.data.name = name
    bpy.context.collection.objects.link(twin)
    return twin


def weights(o, v):
    return {o.vertex_groups[g.group].name: g.weight for g in o.data.vertices[v].groups if g.weight > 0.004}


def merge_groups(o, mapping):
    """Pasa el peso de unos huesos a otros y borra los grupos vacios."""
    for old, new in mapping.items():
        src = o.vertex_groups.get(old)
        if not src:
            continue
        dst = o.vertex_groups.get(new) or o.vertex_groups.new(name=new)
        for v in o.data.vertices:
            for g in v.groups:
                if g.group == src.index and g.weight > 0:
                    dst.add([v.index], g.weight, "ADD")
                    break
        o.vertex_groups.remove(src)


def limit(o, count=4):
    """Hasta cuatro huesos por punto, que sumen 1."""
    for v in o.data.vertices:
        gs = sorted(((g.weight, g.group) for g in v.groups), reverse=True)
        for _, i in gs[count:]:
            o.vertex_groups[i].remove([v.index])
        total = sum(w for w, _ in gs[:count])
        if total > 0:
            for w, i in gs[:count]:
                o.vertex_groups[i].add([v.index], w / total, "REPLACE")


def add_chain(rig, names, points, parent):
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    before = rig.data.edit_bones[parent]
    for i, name in enumerate(names):
        b = rig.data.edit_bones.new(name)
        b.head, b.tail = points[i], points[i + 1]
        b.parent, b.use_connect = before, False
        before = b
    bpy.ops.object.mode_set(mode="OBJECT")


def curve(points, steps):
    """Linea suave por los puntos (Catmull-Rom). Los puntos pueden tener cualquier cantidad de numeros."""
    p = [np.array(q, float) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    line = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for k in range(steps):
            t = k / steps
            line.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return line + [p[-2]]


def resample(line, n):
    """`n` + 1 puntos a distancias iguales sobre la linea (mide con las tres primeras coordenadas)."""
    q = np.array(line)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))])
    at = np.linspace(0, d[-1], n + 1)
    return np.stack([np.interp(at, d, q[:, i]) for i in range(q.shape[1])], 1), d[-1]


def arm_x(x):
    """Brazo mas corto y hombro mas angosto que los del cuerpo base (medido sobre las laminas de cuerpo entero)."""
    x = np.asarray(x, float)
    inner = x * (1 - 0.07 * np.clip((x - 0.04) / 0.065, 0, 1))
    return np.where(x <= 0.105, inner, 0.105 * 0.93 + (x - 0.105) * 0.92)


class Maker:
    """Junta formas simples, cada una atada a sus huesos, en un solo objeto."""

    def __init__(self, name):
        self.mesh = bpy.data.meshes.new(name)
        self.o = bpy.data.objects.new(name, self.mesh)
        bpy.context.collection.objects.link(self.o)
        self.bm = bmesh.new()
        self.layer = self.bm.verts.layers.deform.verify()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.dark = self.bm.verts.layers.float.new("pliegue")      # Sombra dibujada en el fondo de los pliegues.
        self.bare = self.bm.verts.layers.float.new("sin_linea")     # 1: el contorno no se dibuja (reves, dobladillos, fondo de tablas).
        self.pieces = []
        self.slots, self.facing = {}, []                              # `facing`: hacia donde mira cada punto para la luz.

    def slot(self, mat):
        if mat not in self.slots:
            self.slots[mat] = len(self.mesh.materials)
            self.mesh.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
        return self.slots[mat]

    def pull(self, v, bones):
        for name, w in bones.items():
            if w > 0.004:
                g = self.o.vertex_groups.get(name) or self.o.vertex_groups.new(name=name)
                v[self.layer][g.index] = w

    def grid(self, rows, mat, bone, uv=None, wrap=False, cap=(False, False), soft=True, flip=False, dark=None, bare=None):
        """Malla de filas de puntos. `uv(i, k)` con k hasta el ancho inclusive. `bone`: nombre, dict o funcion(punto, i, k)."""
        s = self.slot(mat)
        n = len(rows[0])
        vs = [[self.bm.verts.new(Vector(p)) for p in row] for row in rows]
        for i, row in enumerate(vs):
            for k, v in enumerate(row):
                b = bone(v.co, i, k) if callable(bone) else bone
                self.pull(v, b if isinstance(b, dict) else {b: 1.0})
                if dark is not None:
                    v[self.dark] = float(dark[i][k])
                if bare is not None:
                    v[self.bare] = float(bare[i][k]) if hasattr(bare, "__len__") else bare
        for i in range(len(rows) - 1):
            for k in range(n if wrap else n - 1):
                a = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
                pts = [vs[r][c % n] for r, c in a]
                if flip:
                    a, pts = a[::-1], pts[::-1]
                f = self.bm.faces.new(pts)
                f.smooth, f.material_index = soft, s
                if uv:
                    for loop, (r, c) in zip(f.loops, a):
                        loop[self.uv].uv = uv(r, c)
        for on, row, i, back in ((cap[0], vs[0], 0, True), (cap[1], vs[-1], len(rows) - 1, False)):
            if on:
                f = self.bm.faces.new(row[::-1] if back != flip else row)
                f.smooth, f.material_index = soft, s
                if uv:
                    for loop in f.loops:
                        loop[self.uv].uv = uv(i, row.index(loop.vert))
        return vs

    def light(self, vs, normals):
        for row, ns in zip(vs, normals):
            self.facing += [(v, n) for v, n in zip(row, ns)]
        self.pieces.append({v for row in vs for v in row})

    def ball(self, radius, at, mat, bone, segments=16, turn=None, uv=(0.5, 0.5), shape=None):
        r = radius if isinstance(radius, tuple) else (radius,) * 3
        m = Matrix.Translation(at) @ (turn.to_4x4() if turn else Matrix.Identity(4)) @ Matrix.Diagonal((*r, 1))
        verts = bmesh.ops.create_uvsphere(self.bm, u_segments=segments, v_segments=segments // 2, radius=1.0)["verts"]
        s = self.slot(mat)
        for v in verts:
            if shape:
                v.co = shape(v.co.copy())
            v.co = m @ v.co
            b = bone(v.co) if callable(bone) else bone
            self.pull(v, b if isinstance(b, dict) else {b: 1.0})
        for f in {f for v in verts for f in v.link_faces}:
            f.smooth, f.material_index = True, s
            for loop in f.loops:
                loop[self.uv].uv = uv
        return verts

    def tube(self, points, radii, mat, bone, segments=8, flat=1.0, closed=False, uv=(0.5, 0.5), up=(0, -1, 0)):
        pts = [Vector(p[:3]) for p in points]
        n = len(pts)
        rows = []
        for i, p in enumerate(pts):
            a = pts[i - 1] if i or closed else p
            b = pts[(i + 1) % n] if i < n - 1 or closed else p
            along = (b - a).normalized()
            u = Vector(up(i) if callable(up) else up)
            side = along.cross(u).normalized()
            u = side.cross(along).normalized()
            r = radii if isinstance(radii, (int, float)) else radii[i]
            rows.append([p + (side * math.cos(t) + u * math.sin(t) * flat) * r for t in [k * math.tau / segments for k in range(segments)]])
        if closed:
            rows.append(rows[0])
        self.grid(rows, mat, bone, lambda i, k: uv, True, (not closed, not closed))

    def done(self, weld=0.0, recalc=True):
        if weld:
            bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=weld)
        if recalc:
            bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.verts.index_update()
        wanted = {v.index: Vector(n) for v, n in self.facing}
        self.bm.normal_update()
        for piece in self.pieces:                                     # La pieza entera mira hacia donde dice su luz: nunca cara por cara.
            faces = [f for f in {f for v in piece if v.is_valid for f in v.link_faces} if all(v in piece for v in f.verts)]
            if sum(f.calc_area() * sum(wanted[v.index].dot(f.normal) for v in f.verts) for f in faces) < 0:
                for f in faces:
                    f.normal_flip()
        self.bm.to_mesh(self.mesh)
        self.bm.free()
        if wanted:
            self.mesh.normals_split_custom_set_from_vertices([wanted.get(v.index, v.normal) for v in self.mesh.vertices])
        return self.o


def tree_of(objects, test=None):
    points, faces = [], []
    for o in objects:
        start = len(points)
        points += [v.co.copy() for v in o.data.vertices]
        faces += [[v + start for v in p.vertices] for p in o.data.polygons if test is None or test(p.center)]
    return BVHTree.FromPolygons(points, faces)


class Pull:
    """Pesos del punto mas cercano del cuerpo."""

    def __init__(self, o, test=None):
        self.at = [(v.co.copy(), weights(o, v.index)) for v in o.data.vertices if test is None or test(v.co)]
        self.near = KDTree(len(self.at))
        for i, (p, _) in enumerate(self.at):
            self.near.insert(p, i)
        self.near.balance()

    def __call__(self, p, count=4):
        out = {}
        for _, i, d in self.near.find_n(p, count):
            for n, w in self.at[i][1].items():
                out[n] = out.get(n, 0) + w / (d + 0.008)
        best = sorted(out.items(), key=lambda e: -e[1])[:4]
        t = sum(w for _, w in best)
        return {n: w / t for n, w in best}
