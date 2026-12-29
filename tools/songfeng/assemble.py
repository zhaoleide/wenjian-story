"""Assemble the static Godot layout as one editable Blender 4.3 scene.
Build the modules and Terrace.json first. The source meshes use linked duplicates.
Pass -- --proof for an overhead Cycles proof render. --world reads the
regions and height fields captured by world_layout.gd instead of rebuilding
only the original terrace.
"""

import json
from math import radians
from pathlib import Path
import sys

import bpy
from mathutils import Vector

BASE = Path(__file__).resolve().parents[2]
ART = BASE / "native/songfeng/art"
OUT = BASE / "output/songfeng"
SCANS = {
    "Meadow": "grass_medium_01",
    "Lace": "flower_heliophila",
    "Ursinia": "flower_ursinia",
    "Granite": "boulder_01",
    "Limestone": "rock_face_01",
    "Slate": "rock_face_02",
    "MossRock": "rock_moss_set_01",
    "Needles": "pine_tree_01_twig",
    "Fern": "fern_02",
    "Sorrel": "shrub_sorrel_01",
}


def material(name, albedo=None, alpha=None, glow=0.0, bronze=0.0, tint=None, maple=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    shader.location = (140, 40)
    nodes.get("Material Output").location = (498, 40)
    shader.inputs["Roughness"].default_value = 0.69 - bronze * 0.37
    shader.inputs["Metallic"].default_value = bronze

    def image(file, y):
        node = nodes.new("ShaderNodeTexImage")
        node.location = (-554, y)
        node.image = bpy.data.images.load(str(ART / file), check_existing=True)
        if not node.image.packed_file:
            node.image.pack()
        node.image.filepath = "//art/" + file
        node.extension = "EXTEND"
        uv = nodes.new("ShaderNodeUVMap")
        uv.uv_map = "Fabric"
        uv.location = (-788, y)
        links.new(uv.outputs[0], node.inputs["Vector"])
        return node

    dye = nodes.new("ShaderNodeVertexColor")
    dye.layer_name = "Dye"
    dye.location = (-376, 379)
    color = dye.outputs["Color"]
    if albedo:
        photo = image(albedo, 129)
        if tint:
            screen = nodes.new("ShaderNodeMixRGB")
            screen.blend_type = "MULTIPLY"
            screen.location = (-87, 90)
            screen.inputs[0].default_value = 1.0
            screen.inputs[2].default_value = tint
            links.new(photo.outputs[0], screen.inputs[1])
            color = screen.outputs[0]
        else:
            color = photo.outputs[0]
        if maple:
            links.new(photo.outputs["Alpha"], shader.inputs["Alpha"])
        elif alpha:
            clip = image(alpha, -222)
            clip.image.colorspace_settings.name = "Non-Color"
            threshold = nodes.new("ShaderNodeMath")
            threshold.location = (-112, -226)
            threshold.operation = "GREATER_THAN"
            threshold.inputs[1].default_value = 0.21 if name == "Needles" else 0.393
            links.new(clip.outputs[0], threshold.inputs[0])
            links.new(threshold.outputs[0], shader.inputs["Alpha"])
    links.new(color, shader.inputs["Base Color"])
    if glow:
        links.new(color, shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = glow
    return mat


def finish(obj, label, materials):
    mesh = obj.data
    mesh.materials.clear()
    if label in SCANS or label == "Leaves":
        mesh.materials.append(materials[label])
        return
    brushes = mesh.uv_layers["Brush"].data
    indices = {}
    for face in mesh.polygons:
        brush = round(brushes[face.loop_start].uv.x * 16)
        kind = brush if brush in materials else 0
        if kind not in indices:
            indices[kind] = len(indices)
            mesh.materials.append(materials[kind])
        face.material_index = indices[kind]


def group(name):
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    return collection


def fields(data, groups):
    # Native clockwise Godot triangles become counterclockwise Blender faces.
    for field in data["terrain"]:
        key = field["region"]
        centre = data["centres"][key]
        points = field["vertices"]
        idx = field["indices"]
        faces = [(idx[i], idx[i + 2], idx[i + 1]) for i in range(0, len(idx), 3)]
        name = centre["name"] + " · 地表"
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(points, [], faces)
        mesh.update()
        uv = mesh.uv_layers.new(name="Fabric")
        for loop in mesh.loops:
            p = points[loop.vertex_index]
            uv.data[loop.index].uv = (0.24 * p[0], 0.24 * p[1])
        for face in mesh.polygons:
            face.use_smooth = True
        model = bpy.data.objects.new(name, mesh)
        model.location = (centre["x"], -centre["z"], centre["y"])
        groups[key].objects.link(model)
        asset = "grey_stone_path" if key == 4 else "grass_ground"
        mat = material(name, "Nature/" + asset + "_diff_1k.jpg")
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE":
                node.extension = "REPEAT"
        mesh.materials.append(mat)


def assemble():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    materials = {
        0: material("Dye"),
        1: material("Bronze", bronze=0.73),
        5: material("Lantern", glow=1.06),
        6: material("Jade", bronze=0.21),
        7: material("Court", "court.webp"),
        9: material("Brocade", "brocade.png"),
        13: material("Screen", glow=0.567),
        14: material("Glazed tile", bronze=0.227),
        "Leaves": material("Maple", "maple.webp", maple=True),
    }
    for name, asset in SCANS.items():
        leaf = name in ["Needles", "Fern", "Sorrel", "Meadow", "Lace", "Ursinia"]
        base = "Nature/" + asset
        tint = (
            (0.456, 1.097, 0.913, 1.0)
            if name == "Needles"
            else ((0.947, 1.556, 1.073, 1.0) if leaf else (0.667, 0.854, 1.117, 1.0))
        )
        materials[name] = material(
            name, base + "_diff_1k.jpg", base + "_alpha_1k.jpg" if leaf else None, tint=tint
        )
    pieces = json.loads((OUT / "Terrace.json").read_text())["pieces"]
    world = "--world" in sys.argv
    if world:
        layout = json.loads((OUT / "Regions.json").read_text())
        pieces.extend(layout["pieces"])
    kit = {}
    for label in sorted({p["model"] for p in pieces}):
        with bpy.data.libraries.load(str(OUT / (label + ".blend")), link=False) as (library, data):
            names = list(library.objects)
            data.objects = names.copy()
        kit[label] = []
        for name, obj in zip(names, data.objects):
            if obj.type != "MESH":
                continue
            finish(obj, name, materials)
            kit[label].append((name, obj.data, obj.matrix_local.copy()))
    architecture = group("01  ·  山门、廊桥与殿阁")
    plants = group("02  ·  松枫与岸石")
    mountains = group("03  ·  远山")
    presentation = group("04  ·  湖面与相机")
    if world:
        regions = {
            k: group(f"{k+4:02}  ·  {row['name']}") for k, row in enumerate(layout["centres"]) if k > 0
        }
        borders = group("19  ·  天际山脊")
        regions[0] = borders
        herbs = group("20  ·  草木与花丛")
        fields(layout, regions)
    for i, row in enumerate(pieces):
        kind = row["model"]
        collection = architecture
        if row.get("meadow"):
            # Imported scans are single meshes. Share the geometry and keep the
            # foliage in its own collection to simplify editing larger buildings.
            part, geometry, frame = kit[kind][0]
            obj = bpy.data.objects.new(part, geometry)
            herbs.objects.link(obj)
            obj.location = (row["x"], -row["z"], row["y"])
            obj.rotation_euler.z = radians(row["angle"])
            obj.scale = (row["scale"],) * 3
            obj["model"] = kind
            continue
        if "region" in row:
            collection = regions[row["region"]]
        elif row["grade"] == 1:
            collection = mountains
        elif kind in ["Pine", "Thicket", "Maple", "Garden", "Shoal", "Bank"]:
            collection = plants
        origin = bpy.data.objects.new(f"{kind} · {i:03}", None)
        origin.empty_display_size = 0.136
        origin.location = (row["x"], -row["z"], row["y"])
        origin.rotation_euler.z = radians(row["angle"])
        scale = row["scale"]
        origin.scale = (scale, scale, scale * row["vertical"])
        origin["model"] = kind
        origin["grade"] = row["grade"]
        collection.objects.link(origin)
        for part, geometry, frame in kit[kind]:
            obj = bpy.data.objects.new(part, geometry)
            collection.objects.link(obj)
            obj.parent = origin
            obj.matrix_local = frame
    lake = bpy.data.meshes.new("Lake")
    lake.from_pydata(
        [(-221, -221, 0), (221, -221, 0), (221, 221, 0), (-221, 221, 0)], [], [(0, 1, 2, 3)]
    )
    plane = bpy.data.objects.new("镜湖", lake)
    presentation.objects.link(plane)
    plane.location.z = -1.57
    if world:
        plane.scale = (2.4298, 2.4298, 1.0)
    water = bpy.data.materials.new("Lake")
    water.use_nodes = True
    shader = water.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (0.013, 0.138, 0.179, 1.0)
    shader.inputs["Roughness"].default_value = 0.24
    shader.inputs["Metallic"].default_value = 0.309
    lake.materials.append(water)
    sun = bpy.data.objects.new("晓日", bpy.data.lights.new("Sun", "SUN"))
    presentation.objects.link(sun)
    sun.rotation_euler = (0.467, -0.712, 0.168)
    sun.data.angle = 0.156
    sun.data.energy = 2.12
    sun.data.color = (1.0, 0.89, 0.762)
    scene.world = bpy.data.worlds.new("Morning")
    scene.world.color = (0.398, 0.522, 0.73)
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.369, 0.491, 0.689, 1.0)
    camera = bpy.data.objects.new("松风台 · 总览", bpy.data.cameras.new("Overview"))
    presentation.objects.link(camera)
    camera.location = (64.0, -339.0, 416.0) if world else (21.0, -76.0, 58.0)
    camera.rotation_euler = (
        (Vector((0.0, 29.0 if world else 0.0, 0.647)) - camera.location)
        .to_track_quat("-Z", "Y")
        .to_euler()
    )
    camera.data.lens = 31.0 if world else 36.0
    camera.data.clip_end = 1200.0 if world else 680.0
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 3
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    for workspace in bpy.data.screens:
        for area in workspace.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.region_3d.view_perspective = "CAMERA"
                space.overlay.show_overlays = False
                space.shading.color_type = "VERTEX"
    bpy.data.texts.new("Poly Haven CC0").write((ART / "Nature/CREDITS.txt").read_text())
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(
        filepath=str(OUT / ("Shanhai.blend" if world else "Songfeng.blend")), compress=True
    )
    print("Placed", len(pieces), "modules from", len(kit), "source collections")
    if "--proof" in sys.argv:
        scene.cycles.samples = 9
        scene.render.resolution_percentage = 74
        scene.render.filepath = str(OUT / "layout-proof.png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    assemble()
