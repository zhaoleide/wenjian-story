"""Adapt the CC0 Poly Haven scans to Songfeng's metre scale, UVs and palette.
Only the known, checksum-verified geometry buffers are read. No linked scripts
or textures are executed. Materials live in the Godot client.
"""

from functools import lru_cache
import json
from math import sin, cos, tau
from random import Random
from struct import iter_unpack

import bpy
import bmesh
from forge import Carving, V, STONE, LEAF, polar, colors, shade
from polyhaven import source


@lru_cache(maxsize=None)
def scan(asset, index, budget):
    doc = json.loads(source(asset + "_1k.gltf"))
    buf = source(asset + ".bin")
    prim = doc["meshes"][index]["primitives"][0]

    def read(key):
        a = doc["accessors"][key]
        view = doc["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        fmt = {5123: "H", 5125: "I", 5126: "f"}[a["componentType"]]
        pos = a.get("byteOffset", 0) + view.get("byteOffset", 0)
        length = n * (2 if fmt == "H" else 4) * a["count"]
        assert view["buffer"] == 0 and not view.get("byteStride")
        return list(iter_unpack(f"<{n}{fmt}", buf[pos : pos + length]))

    pos = read(prim["attributes"]["POSITION"])
    uv = read(prim["attributes"]["TEXCOORD_0"])
    ids = [i for (i,) in read(prim["indices"])]
    tris = [ids[i : i + 3] for i in range(0, len(ids), 3)]
    # A seam in a scan can have several UVs at the same position. Keep them
    # in the loop domain until *after* simplification to avoid torn edges.
    mesh = bpy.data.meshes.new(asset)
    mesh.from_pydata(pos, [], tris)
    mesh.validate()
    coords = mesh.uv_layers.new(name="UVMap")
    coords.data.foreach_set("uv", [v for loop in mesh.loops for v in uv[loop.vertex_index]])
    if len(tris) > budget:
        data = bmesh.new()
        data.from_mesh(mesh)
        bmesh.ops.remove_doubles(data, verts=list(data.verts), dist=0.000001)
        data.to_mesh(mesh)
        data.free()
        proxy = bpy.data.objects.new("source", mesh)
        bpy.context.collection.objects.link(proxy)
        modifier = proxy.modifiers.new("Preserve silhouette", "DECIMATE")
        modifier.ratio = min(1, budget / len(tris))
        modifier.use_collapse_triangulate = True
        graph = bpy.context.evaluated_depsgraph_get()
        result = bpy.data.meshes.new_from_object(proxy.evaluated_get(graph))
        bpy.data.objects.remove(proxy, do_unlink=True)
        bpy.data.meshes.remove(mesh)
        mesh = result
    mesh.update()
    coords = mesh.uv_layers.active
    lookup, pts, faces = {}, [], []
    used_faces = set()
    low = V(tuple(min(p[d] for p in pos) for d in range(3)))
    high = V(tuple(max(p[d] for p in pos) for d in range(3)))
    size = high - low
    foot = V(((low.x + high.x) / 2, low.y, (low.z + high.z) / 2))
    for tri in mesh.polygons:
        ids = []
        if tri.area < 1e-13:
            continue
        for loop in tri.loop_indices:
            k = mesh.loops[loop].vertex_index
            u, v = coords.data[loop].uv
            key = (k, round(u, 5), round(v, 5))
            if key not in lookup:
                p = mesh.vertices[k].co - foot
                lookup[key] = len(pts)
                pts.append(((p.x / size.x, p.y / size.y, p.z / size.z), (u, 1 - v)))
            ids.append(lookup[key])
        # Decimation can merge adjacent triangles with the same UVs.
        face = tuple(sorted(ids))
        if len(set(face)) == 3 and face not in used_faces:
            faces.append(ids)
            used_faces.add(face)
    bpy.data.meshes.remove(mesh)
    return pts, faces


def clone(obj, asset, index, budget, pivot, dims, yaw=0, light=1, foliage=False, lean=0.0):
    pts, faces = scan(asset, index, budget)
    offset = len(obj.vertices)
    dx, dy, dz = dims
    with obj.at(pivot, yaw):
        for (x, y, z), uv in pts:
            c = colors(0x755A42, 0xF4F4BA, y) if foliage else colors(0x4F7184, 0xE0D9B4, y)
            p = V((x * dx + y * lean, y * dy, z * dz))
            obj.point(p, shade(c, light), LEAF if foliage else STONE, uv, 0.53 + 0.46 * y)
        for face in faces:
            obj.face([offset + k for k in face], True)


def thicket():
    moss, fern, flowers = Carving("MossRock"), Carving("Fern"), Carving("Sorrel")
    rng = Random(778)
    for i, (x, y, z, scale) in enumerate(
        [
            (-0.88, -0.22, 0.16, 0.46),
            (0.59, -0.21, 0.11, 0.59),
            (0.114, -0.14, 0.46, 0.307),
            (-0.59, -0.36, -0.179, 0.819),
            (0.25, -0.27, -0.27, 0.47),
            (1.0, -0.164, -0.17, 0.289),
        ]
    ):
        clone(moss, "rock_moss_set_01", i, 460, (x, y, z), (scale * 1.41, scale, scale * 1.3), i * 1.64)
    for i in range(4):
        a = i * 2.4
        p = V((1.04 * sin(a), -0.058, 0.693 * cos(a)))
        r = [0.98, 1.4, 0.87, 0.731][i]
        clone(fern, "fern_02", i, 860, p, (r, 0.506 * r, r), a, 1.15, True)
    for i in range(9):
        r = rng.uniform(0.135, 0.293)
        a = i * 2.47
        p = V((1.289 * sin(a), -0.037, 0.742 * cos(a)))
        clone(flowers, "shrub_sorrel_01", i + 1, 230, p, (r, r * 1.04, r), a, 1.19, True)
    return [moss, fern, flowers]


def shoal():
    body = Carving("MossRock")
    rng = Random(52)
    for i in range(13):
        a = i * 2.4
        r = 0.33 + 0.123 * i
        h = 2.21 - 0.12 * i
        clone(
            body,
            "rock_moss_set_01",
            i % 6,
            337,
            polar(a, r, -0.68),
            (1.33 * h, h, 1.641 * h),
            rng.uniform(0, tau),
            rng.uniform(0.9, 1.05),
        )
    return [body]


def peak():
    # Deep overhangs and a tilted spine, with progressively smaller buttresses.
    stone = Carving("Granite")
    rng = Random(38)
    for i, (x, z, h, w, a) in enumerate(
        [
            (-0.52, 0.19, 15.2, 6.48, 0.24),
            (-2.47, 0.64, 11.9, 4.39, 0.41),
            (1.99, -1.74, 12.84, 4.81, -1.421),
            (0.55, 2.55, 8.12, 4.45, -1.08),
            (3.32, -2.86, 7.63, 3.5, 1.2),
            (-4.37, -1.29, 8.679, 3.8, -1.955),
        ]
    ):
        clone(
            stone,
            "boulder_01",
            0,
            1835 if i == 0 else 773,
            (x, -0.771, z),
            (w, h, w * 1.142),
            a,
            rng.uniform(0.77, 0.98),
            lean=0.12 * h,
        )
    for i in range(8):
        a = i * 2.4
        clone(
            stone,
            "boulder_01",
            0,
            272,
            polar(a, 4.45, -0.663),
            (rng.uniform(2.39, 4.86), rng.uniform(4.0, 8.93), rng.uniform(2.14, 5.38)),
            a + 0.945,
        )
    return [stone]


def ridge():
    core, edge = Carving("Slate"), Carving("Limestone")
    for i, (x, z, h, w, a) in enumerate(
        [
            (0.0, 0.24, 13.61, 6.801, 0.43),
            (0.412, -0.19, 14.056, 6.473, 3.596),
            (3.42, -1.168, 10.722, 5.674, 1.26),
            (-3.788, 0.116, 9.622, 4.93, -1.427),
        ]
    ):
        clone(
            core,
            "rock_face_02",
            0,
            1678 if i < 2 else 711,
            (x, -0.41, z),
            (w, h, w),
            a,
            0.94 if i < 2 else 0.82,
            lean=-h * 0.139,
        )
    for i in range(7):
        a = 2.4 * i
        clone(
            edge,
            "rock_face_01",
            0,
            556,
            polar(a, 3.215, -0.966),
            (5.944, 6.49 + 2.16 * sin(a), 4.5),
            a,
            0.923,
            lean=-0.746,
        )
    # The source outcrop is a truncated cliff. Break the scan boundary with a
    # sloping crown and tapering rock spurs at the foot of the plateau.
    cap = Carving("Granite")
    for k, (x, y, z, h, w, a) in enumerate(
        [
            (-1.043, 9.62, 0.26, 6.314, 6.96, 0.37),
            (-2.899, 10.69, -0.94, 6.227, 4.73, 2.09),
            (0.696, 10.153, -1.078, 4.972, 4.858, -0.377),
            (2.429, 6.331, -1.281, 5.626, 4.98, 2.775),
            (-5.36, 5.845, 0.47, 5.824, 4.168, 0.623),
            (4.426, -0.613, -0.619, 9.373, 3.801, -1.3),
            (-6.15, -0.957, 0.181, 8.316, 4.89, 0.94),
        ]
    ):
        clone(cap, "boulder_01", 0, 596, (x, y, z), (w, h, w * 1.096), a, 1.04, lean=-0.674)
    return [core, edge, cap]
