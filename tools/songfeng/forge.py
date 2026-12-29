"""Model kit for Songfeng Terrace. Author in +Y up, +Z facing the viewer.
Blender stores the same axes as (x,-z,y). GLB exports return to the original frame.
Each articulated object has its own origin. UV2 carries a brush index and occlusion.
"""

import sys
from contextlib import contextmanager
from math import cos, sin, pi, tau
from pathlib import Path

import bpy
from mathutils import Matrix, Vector as V

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/jianxian"))
from weave import xyz, rgba, mix, colors as colors, shade, samples, clamp as clamp
from pack import pack

OUT = ROOT / "output/songfeng"
PAINT, GOLD, STONE, TIMBER, TILE, LIGHT, GLASS, COURT, LEAF, SILK, MOSS, GRASS, INK, SCREEN, GLAZE = range(
    15
)
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
ORIGIN = (0, 0, 0)
BOTH = (-1, 1)


def polar(a, r, y=0):
    return V((sin(a) * r, y, cos(a) * r))


def repeat(values, j):
    return values[j] if isinstance(values, list) else values


def varying(value, u, v):
    return value(u, v) if callable(value) else value


class Carving:
    def __init__(self, name, pivot=ORIGIN):
        self.name, self.pivot = name, V(pivot)
        self.vertices, self.faces, self.smooth = [], [], []
        self.dyes, self.textures, self.inks = [], [], []
        self.origin, self.axes = V(ORIGIN), Matrix.Identity(3)

    @contextmanager
    def at(self, position=ORIGIN, yaw=0.0, scale=1.0, rotation=None):
        old = self.origin, self.axes
        self.origin = self.origin + self.axes @ V(position)
        r = rotation if rotation is not None else Matrix.Rotation(yaw, 3, "Y")
        self.axes = self.axes @ r * scale
        try:
            yield self
        finally:
            self.origin, self.axes = old

    def point(self, position, dye, kind=PAINT, uv=(0.0, 0.0), ao=1.0):
        v = self.axes @ V(position) + self.origin - self.pivot
        self.vertices.append((v.x, -v.z, v.y))
        self.dyes.append(rgba(dye))
        self.textures.append(uv)
        # Top-origin glTF V is inverted on export. The engines restore it on import.
        self.inks.append((kind / 16.0, ao))
        return len(self.vertices) - 1

    def face(self, ids, smooth=False, reverse=False):
        self.faces.append(tuple(reversed(ids)) if reverse else tuple(ids))
        self.smooth.append(smooth)

    def panel(self, points, color, kind=PAINT, tex=None, reverse=False):
        ids = [
            self.point(p, repeat(color, k), kind, tex[k] if tex else (0.0, 0.0))
            for k, p in enumerate(points)
        ]
        self.face(ids, False, reverse)

    def stitch(self, row, next_row, loop=True, smooth=True, flip=False):
        for i in range(len(row) if loop else len(row) - 1):
            j = (i + 1) % len(row)
            self.face([row[i], row[j], next_row[j], next_row[i]], smooth, flip)

    def patch(self, w, h, fn, color, kind=PAINT, tex=None, ao=1.0, flip=False, smooth=True, loop=False):
        row = None
        for j in range(h + 1):
            v = j / h
            ids = []
            for i in range(w if loop else w + 1):
                u = i / w
                ids.append(
                    self.point(
                        fn(u, v),
                        varying(color, u, v),
                        kind,
                        tex(u, v) if tex else (u, v),
                        varying(ao, u, v),
                    )
                )
            if row:
                self.stitch(row, ids, loop, smooth, flip)
            row = ids

    def tube(
        self,
        points,
        size,
        color,
        kind=PAINT,
        sides=8,
        axis=None,
        caps=True,
        smooth=True,
        angle=0.0,
        ao=1.0,
        twist=0.0,
    ):
        """Parallel transport each section. Size may be a radius or a width/depth pair."""
        pts = [V(p) for p in points]
        up = None if axis is None else V(axis)
        row = []
        for j, p in enumerate(pts):
            t = j / (len(pts) - 1)
            path = (pts[min(len(pts) - 1, j + 1)] - pts[max(j - 1, 0)]).normalized()
            if up is None or abs(up.dot(path)) > 0.999:
                up = X if abs(path.x) < 0.78 else Z
            right = (up - path * up.dot(path)).normalized()
            down = path.cross(right)
            up = right
            r = repeat(size, j)
            rx, rz = r if isinstance(r, tuple) else (r, r)
            ids = []
            for i in range(sides):
                u = i / sides
                a = angle + tau * u + twist * t
                pos = p + right * (max(0.0001, rx) * cos(a)) + down * (max(0.0001, rz) * sin(a))
                ids.append(
                    self.point(pos, varying(repeat(color, j), u, t), kind, (u, t), varying(ao, u, t))
                )
            if j == 0:
                if caps:
                    self.face(ids, False, True)
            else:
                self.stitch(row, ids, True, smooth)
            row = ids
        if caps:
            self.face(row)

    def branch(self, path, color, kind=PAINT, sides=9, steps=3, **kw):
        seq = samples(path, steps) if steps > 1 else path
        radii = [(p[3], p[4]) if len(p) == 5 else p[3] for p in seq]
        self.tube([p[:3] for p in seq], radii, color, kind, sides, **kw)

    def oval(self, p, size, color, kind=PAINT, sides=14, bands=8, **kw):
        rx, ry, rz = size if isinstance(size, tuple) else (size, size, size)
        with self.at(p):
            # Keep a tiny polar cap for the smooth normal at each extremity.
            seq = [pi * (0.002 + 0.996 * i / bands - 0.5) for i in range(bands + 1)]
            self.tube(
                [(0, ry * sin(a), 0) for a in seq],
                [(rx * cos(a), rz * cos(a)) for a in seq],
                color,
                kind,
                sides,
                axis=X,
                **kw,
            )

    def lathe(self, p, profile, color, kind=PAINT, sides=12, **kw):
        with self.at(p):
            self.tube(
                [(0, h, 0) for h, r in profile], [r for h, r in profile], color, kind, sides, axis=X, **kw
            )

    def ring(self, p, radius, gauge, color, kind=GOLD, count=28, sides=6, start=0.0, end=tau):
        pts = [V(p) + polar(mix(start, end, i / count), radius) for i in range(count + 1)]
        self.tube(pts, gauge, color, kind, sides, axis=Y, caps=end - start < tau - 0.0001)

    def block(self, p, size, color, kind=TIMBER, chamfer=0.012, yaw=0.0, ao=1.0):
        x, y, z = (abs(t) * 0.5 for t in size)
        b = min(x * 0.46, y * 0.46, z * 0.46, chamfer)
        with self.at(p, yaw):
            if b:
                rings = [(-y, b, 0.85), (-y + b, 0, 0.94), (y - b, 0, 1.0), (y, b, 1.035)]
            else:
                rings = [(-y, 0, 0.87), (y, 0, 1.0)]
            row = []
            for k, (h, bevel, lum) in enumerate(rings):
                dx = x - bevel
                dz = z - bevel
                if b:
                    path = [
                        (dx, dz - b),
                        (dx, -dz + b),
                        (dx - b, -dz),
                        (-dx + b, -dz),
                        (-dx, -dz + b),
                        (-dx, dz - b),
                        (-dx + b, dz),
                        (dx - b, dz),
                    ]
                else:
                    path = [(dx, dz), (dx, -dz), (-dx, -dz), (-dx, dz)]
                ids = [self.point((u, h, v), shade(color, lum), kind, (u, v), ao) for u, v in path]
                if k:
                    self.stitch(row, ids, True, False)
                else:
                    self.face(ids, False, True)
                row = ids
            self.face(row)

    def beam(self, a, b, width, color, kind=TIMBER, depth=None):
        a, b = V(a), V(b)
        d = b - a
        with self.at((a + b) / 2, rotation=Y.rotation_difference(d.normalized()).to_matrix()):
            self.block(ORIGIN, (width, d.length, width if depth is None else depth), color, kind, 0)

    def flush(self):
        assert self.vertices, self.name
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.polygons.foreach_set("use_smooth", self.smooth)
        if mesh.validate(verbose=False):
            raise ValueError(f"{self.name} contains malformed faces")
        cols = mesh.color_attributes.new(name="Dye", type="BYTE_COLOR", domain="POINT")
        cols.data.foreach_set("color_srgb", [v for dye in self.dyes for v in dye])
        for channel, source in [("Fabric", self.textures), ("Brush", self.inks)]:
            uv = mesh.uv_layers.new(name=channel)
            uv.data.foreach_set("uv", [v for loop in mesh.loops for v in source[loop.vertex_index]])
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = xyz(self.pivot)
        bpy.context.collection.objects.link(obj)
        mat = bpy.data.materials.get("Songfeng")
        if mat is None:
            mat = bpy.data.materials.new("Songfeng")
            mat.use_nodes = True
            tree = mat.node_tree
            color = tree.nodes.new("ShaderNodeVertexColor")
            color.layer_name = "Dye"
            color.location = (-300, 280)
            tree.links.new(color.outputs["Color"], tree.nodes["Principled BSDF"].inputs["Base Color"])
        obj.data.materials.append(mat)
        return obj


def make(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pieces = build()
    for part in pieces:
        part.flush()
    models = OUT / "models"
    models.mkdir(parents=True, exist_ok=True)
    dest = models / (name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=str(dest),
        export_format="GLB",
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_attributes=False,
        export_vertex_color="MATERIAL",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )
    pack(dest)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / (name + ".blend")), compress=True)
    print("Wrote", name, len(pieces), "objects", dest.stat().st_size, "bytes")
