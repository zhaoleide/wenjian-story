"""Small surface tools for the sword immortal. Author in Three's X/right, Y/up, Z/front space."""

from collections import defaultdict
from functools import lru_cache
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector as V

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'output' / 'jianxian'
GOLD = 0xCC9852
LIGHT = 0xF6DB9B
TEAL = 0x11616A
INK = 0x102D3A
SKIN = 0xF8D1C8
PAPER = 0xFFF8E8
RUBY = 0xCA2526
GEM = 0x238E81
SIDES = ((-1, 'R'), (1, 'L'))


def xyz(p):
    return V((p[0], -p[2], p[1]))


def rest_point(bone, p):
    # Keep the face, its expression keys, the ornaments and the chain pivots
    # in the same frame. Scale around the neck joint, never on an animated bone.
    if bone.startswith(('Head', 'Tress', 'Pendant', 'Ribbon', 'Ponytail')):
        scale = 0.917
        return p[0] * scale, 1.938 + (p[1] - 1.938) * scale, 0.009 + (p[2] - 0.009) * scale
    return p


def clamp(t):
    return min(1, max(0, t))


def mix(a, b, t):
    return a + (b - a) * t


def curve(points, t):
    # Catmull–Rom with clamped end tangents, including radii in the last columns.
    end = len(points) - 1
    pos = clamp(t) * end
    i = min(int(pos), end - 1)
    u = pos - i
    a, b, c, d = (points[j] for j in (max(0, i - 1), i, i + 1, min(end, i + 2)))
    return tuple(
        q + 0.5 * u * ((r - p) + u * (2 * p - 5 * q + 4 * r - s + u * (3 * (q - r) + s - p)))
        for p, q, r, s in zip(a, b, c, d)
    )


def samples(rows, steps):
    n = (len(rows) - 1) * steps
    return [curve(rows, k / n) for k in range(n + 1)]


def weight(a, b, f):
    if a == b or f <= 0:
        return a
    if f >= 1:
        return b
    return {a: 1 - f, b: f}


def chain(t, *stops):
    for (u, a), (v, b) in zip(stops, stops[1:]):
        if t <= v:
            return weight(a, b, (t - u) / (v - u))
    return stops[-1][1]


def colors(a, b, t):
    f = clamp(t)
    return sum(round(mix((a >> k) & 255, (b >> k) & 255, f)) << k for k in (0, 8, 16))


def shade(c, k):
    return sum(min(255, max(0, round(((c >> i) & 255) * k))) << i for i in (0, 8, 16))


@lru_cache(maxsize=16384)
def rgba(c):
    # Blender's color_srgb input expects gamma-encoded components.
    return ((c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, 1)


# Swatches are inset by a few threads to avoid bleeding neighbouring colours
# when the GPU chooses a smaller mipmap in the overhead view.
SWATCHES = {
    'Crane': (9, 9, 617, 616),
    'Porcelain': (638, 10, 1242, 616),
    'JadeSilk': (10, 640, 616, 1243),
    'Floral': (637, 635, 1246, 761),
    'Belt': (635, 776, 1248, 892),
    'SilkTie': (637, 914, 1244, 1054),
    'Trim': (637, 1086, 1245, 1239),
}
TEXTURES = {
    'Face': 'face.jpg',
    'Eyes': 'face.jpg',
    'Ear': 'face.jpg',
    'Hairline': 'face.jpg',
    'JadeDrop': 'face.jpg',
    'Collar': 'face.jpg',
    'Locks': 'comb.jpg',
    'Wisps': 'fibres.png',
    **{k: 'brocade.jpg' for k in SWATCHES},
}


def swatch(name, u, v):
    if name not in SWATCHES:
        return u, 1 - v
    x, y, w, h = SWATCHES[name]
    return (mix(x, w, u) / 1254, 1 - mix(y, h, v) / 1254)


def finish(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    tree = mat.node_tree
    bsdf = tree.nodes.get('Principled BSDF')
    metal = name in ('Ornaments', 'Jian', 'Trim')
    bsdf.inputs['Roughness'].default_value = {
        'Eyes': 0.185,
        'Lashes': 0.7,
        'Face': 0.57,
        'Ear': 0.65,
        'Locks': 0.644,
        'Wisps': 0.66,
        'Jian': 0.245,
        'Belt': 0.54,
        'Trim': 0.414,
        'Ornaments': 0.32,
        'Porcelain': 0.67,
        'Crane': 0.51,
    }.get(name, 0.62)
    bsdf.inputs['Metallic'].default_value = (0.42 if name == 'Trim' else 0.59) if metal else 0.0
    if name in TEXTURES:
        tex = tree.nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(str(OUTPUT / TEXTURES[name]), check_existing=True)
        if not tex.image.packed_file:
            tex.image.pack()
        if name == 'Wisps':
            cut = tree.nodes.new('ShaderNodeMath')
            cut.operation = 'GREATER_THAN'
            cut.inputs[1].default_value = 0.369
            cut.location = (-260, -115)
            tree.links.new(tex.outputs['Alpha'], cut.inputs[0])
            tree.links.new(cut.outputs[0], bsdf.inputs['Alpha'])
    else:
        tex = tree.nodes.new('ShaderNodeVertexColor')
        tex.layer_name = 'Paint'
    tex.location = (-550, 200)
    tree.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return mat


class Surface:
    def __init__(self, name):
        self.name = name
        self.coords = []
        self.shapes = {}
        self.faces = []
        self.colors = []
        self.uvs = []
        self.groups = defaultdict(lambda: defaultdict(list))

    def vert(self, pos, c, bind, uv=None):
        i = len(self.coords)
        root = bind if isinstance(bind, str) else next(iter(bind))
        self.coords.append(xyz(rest_point(root, pos)))
        self.colors.append(rgba(c))
        self.uvs.append(uv)
        if isinstance(bind, str):
            bind = {bind: 1.0}
        assert len(bind) <= 4 and abs(sum(bind.values()) - 1) < 1e-5
        for name, w in bind.items():
            if w > 0:
                self.groups[name][round(w, 6)].append(i)
        return i

    def grid(self, u, v, vertex, closed=False, flip=False):
        prev = []
        n = u if closed else u + 1
        for j in range(v + 1):
            row = []
            for i in range(n):
                a, b = i / u, j / v
                data = vertex(a, b)
                if len(data) == 3 and self.name in TEXTURES:
                    data = (*data, swatch(self.name, 1 - abs(2 * a - 1) if closed else a, b))
                row.append(self.vert(*data))
            if prev:
                for i in range(u):
                    k = (i + 1) % n
                    quad = (prev[i], prev[k], row[k], row[i])
                    self.faces.append(quad[::-1] if flip else quad)
            prev = row

    def bead(self, center, dims, color, bind, n=10, m=6, tilt=0):
        def point(u, v):
            a, b = u * tau, (v - 0.5) * pi * 0.998
            x, y, z = dims[0] * cos(b) * sin(a), dims[1] * sin(b), dims[2] * cos(b) * cos(a)
            return (
                (center[0] + x * cos(tilt) - y * sin(tilt), center[1] + y * cos(tilt) + x * sin(tilt), center[2] + z),
                shade(color, 0.91 + 0.1 * v),
                bind,
            )

        self.grid(n, m, point, True)

    def loft(self, rows, color, bind, n=20, ripples=0):
        # Rows are (height, X radius, Z radius, center X, center Z).
        def point(u, v):
            i = round(v * (len(rows) - 1))
            y, x, z, dx, dz = rows[i]
            k = 1 + ripples * sin(9 * tau * u + 2 * v)
            c = color(u, v) if callable(color) else color
            b = bind(y) if callable(bind) else bind
            return ((dx + k * x * sin(tau * u), y, dz + k * z * cos(tau * u)), c, b)

        self.grid(n, len(rows) - 1, point, True, rows[0][0] > rows[-1][0])

    def strand(self, path, color, bind, n=6, steps=1, depth=1, width_axis=(1, 0, 0)):
        # Parallel transported cross sections keep locks and silk ties from flipping.
        rows = samples(path, steps) if steps > 1 else path
        axes = []
        side = V(width_axis)
        for i in range(len(rows)):
            p, q = rows[max(0, i - 1)], rows[min(i + 1, len(rows) - 1)]
            direction = (V(q[:3]) - V(p[:3])).normalized()
            if abs(side.dot(direction)) > 0.998:
                side = V((0, 1, 0)) if abs(direction.y) < 0.95 else V((0, 0, 1))
            normal = side.cross(direction).normalized()
            side = direction.cross(normal).normalized()
            axes.append((side, normal))

        def point(u, v):
            i = round(v * (len(rows) - 1))
            width = max(0.00007, rows[i][3])
            side, normal = axes[i]
            p = V(rows[i][:3]) + (side * sin(tau * u) + normal * (depth * cos(tau * u))) * width
            c = color(u, v) if callable(color) else color
            b = bind(v) if callable(bind) else bind
            return (p, c, b)

        self.grid(n, len(rows) - 1, point, True)

    def line(self, path, radius, color, bind, n=5, steps=1):
        self.strand([(*p, radius) for p in path], color, bind, n, steps)

    def emit(self, armature):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.coords, [], self.faces)
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = armature
        if self.shapes:
            obj.shape_key_add(name='Basis')
            for label, points in self.shapes.items():
                assert len(points) == len(self.coords)
                shape = obj.shape_key_add(name=label)
                for entry, point in zip(shape.data, points):
                    entry.co = xyz(rest_point('Head', point))
        obj.modifiers.new('Deform', 'ARMATURE').object = armature
        for name, groups in self.groups.items():
            assert name in armature.data.bones, name
            group = obj.vertex_groups.new(name=name)
            for w, ids in groups.items():
                group.add(ids, w, 'REPLACE')
        assert all((uv is not None) == (self.name in TEXTURES) for uv in self.uvs), self.name
        if self.uvs[0] is not None:
            uv = mesh.uv_layers.new(name='Silk')
            for p in mesh.loops:
                uv.data[p.index].uv = self.uvs[p.vertex_index]
        else:
            attr = mesh.color_attributes.new(name='Paint', type='BYTE_COLOR', domain='POINT')
            for vertex, color in zip(attr.data, self.colors):
                vertex.color_srgb = color
        for poly in mesh.polygons:
            poly.use_smooth = True
        mesh.materials.append(finish(self.name))
        return obj


class Workshop(dict):
    def __missing__(self, name):
        self[name] = Surface(name)
        return self[name]
