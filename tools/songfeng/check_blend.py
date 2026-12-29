"""Blender background smoke tests for the two assembled maps and the fitting room.

Pass a .blend file to Blender before --python. This script changes the current
frame and visibility for inspection but never saves the file.
"""

from collections import Counter, defaultdict
from pathlib import Path
import json
import math

import bpy
from mathutils import Vector

SOURCE = Path(bpy.data.filepath)
SCENE = bpy.context.scene


def check_silk_ends(obj):
    """The distal corners of each open train meet in a fine taper."""
    links = defaultdict(list)
    verts = obj.data.vertices
    for edge in obj.data.edges:
        i, j = edge.vertices
        links[i].append(j)
        links[j].append(i)
    tips = set()
    for vert in verts:
        if len(links[vert.index]) == 2 and any(
            obj.vertex_groups[g.group].name.startswith("Sash3") and g.weight > 0.99 for g in vert.groups
        ):
            tips.add(vert.index)
    assert len(tips) == (4 if obj.name == "Realm1" else 8), (obj.name, len(tips))
    while tips:
        first = tips.pop()
        pending = [first]
        seen = set()
        while pending:
            i = pending.pop()
            if i not in seen:
                seen.add(i)
                pending.extend(links[i])
        (other,) = tips & seen
        tips.remove(other)
        spread = (verts[first].co - verts[other].co).length
        assert 0.0001 < spread < 0.047, (obj.name, "silk taper", spread)


def check_armature():
    actor = SCENE.objects["YunXingzhou"]
    assert len(actor.data.bones) == 57
    assert len(bpy.data.actions) == 32
    assert sum(action.name.startswith("Forms_") for action in bpy.data.actions) == 16
    assert {"Lotus", "Phoenix", "Moon", "Sun"} <= set(bpy.data.actions.keys())
    active = {stem + "4" for stem in ("Blade", "Ring", "Jade", "Shawl", "Realm")}
    outfits = [m for m in actor.children if m.name[:-1] in ("Blade", "Ring", "Jade", "Shawl", "Realm")]
    assert len(outfits) == 24
    assert {m.name for m in outfits if m.visible_get()} == active
    detail = {"Frostlocks", "Kingfisher", "CloudYoke", "SilkVeil"}
    additions = [m for m in actor.children if m.name in detail]
    assert {m.name for m in additions} == detail
    outfits.extend(additions)
    for obj in outfits:
        assert obj.modifiers["Deform"].object == actor, obj.name
        if obj.name.startswith("Realm"):
            check_silk_ends(obj)
        for collection in obj.users_collection:
            collection.hide_viewport = False
    bpy.context.view_layer.update()
    for obj in outfits:
        obj.hide_set(False)
    positions = defaultdict(set)
    samples = 0
    for motion in bpy.data.actions:
        actor.animation_data.action = motion
        start, end = motion.frame_range
        # Skip the last frame because several clips form a seamless loop.
        for t in [0, 0.241, 0.462, 0.764, 0.969]:
            SCENE.frame_set(int(start + (end - start) * t))
            graph = bpy.context.evaluated_depsgraph_get()
            for item in outfits:
                obj = item.evaluated_get(graph)
                box = [obj.matrix_world @ Vector(x) for x in obj.bound_box]
                extent = max(v.length for v in box)
                assert 0.05 < extent < 5 and math.isfinite(extent), (motion.name, item.name, extent)
                positions[item.name].add(tuple(round(v, 3) for v in box[-1]))
                samples += 1
    for name, poses in positions.items():
        assert len(poses) > 10, f"{name} barely moved"
    print(f"{samples} samples of {len(outfits)} animated attachments")


def check_map(world):
    root = SOURCE.parent
    pieces = json.loads((root / "Terrace.json").read_text())["pieces"]
    if world:
        layout = json.loads((root / "Regions.json").read_text())
        pieces.extend(layout["pieces"])
        assert len(layout["terrain"]) == 8
        for field in layout["terrain"]:
            name = layout["centres"][field["region"]]["name"] + " · 地表"
            geometry = SCENE.objects[name].data
            assert len(geometry.vertices) == len(field["vertices"]), name
            assert 3 * len(geometry.polygons) == len(field["indices"]), name
    # Compare multisets at Blender's precision so a missing or doubled tree is visible.
    expected = Counter((p["model"], tuple(Vector((p["x"], -p["z"], p["y"])))) for p in pieces)
    actual = Counter((obj["model"], tuple(obj.location)) for obj in SCENE.objects if obj.get("model"))
    assert actual == expected, ((expected - actual).most_common(5), (actual - expected).most_common(5))
    print(f"Verified {len(pieces)} placements and {len(SCENE.objects)} objects")


if not __debug__:
    raise SystemExit("Run with Python assertions enabled")
if SOURCE.stem == "YunWardrobe":
    check_armature()
elif SOURCE.stem in ("Songfeng", "Shanhai"):
    check_map(SOURCE.stem == "Shanhai")
else:
    raise ValueError(f"Unsupported scene {SOURCE}")
for image in bpy.data.images:
    if image.type == "IMAGE" and image.source == "FILE":
        assert image.packed_file, image.name
print(SOURCE.name, "OK")
