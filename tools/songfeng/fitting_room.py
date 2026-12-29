"""Create a non-destructive, fully editable wardrobe on the animated heroine rig.
Run after wardrobe.py and the heroine build. No scripts need to run on file open.
"""

from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output/songfeng"
SETS = ("凡品 · 听泉", "青品 · 扶摇", "玄品 · 流霜", "绝品 · 照夜", "仙品 · 赤霄")
STAGES = ("", "筑基 · 碧羽凌霄", "金丹 · 丹凤照夜", "元婴 · 月下霓裳", "化神 · 金乌临世")


def row(name, parent, hidden=False):
    group = bpy.data.collections.new(name)
    parent.children.link(group)
    group.hide_render = hidden
    group.hide_viewport = hidden
    return group


def main():
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "output/jianxian/yun-xingzhou.blend"), load_ui=False)
    scene = bpy.context.scene
    actor = scene.objects["YunXingzhou"]
    with bpy.data.libraries.load(str(OUT / "Regalia.blend"), link=False) as (refs, data):
        data.actions = list(refs.actions)
        data.objects = [
            n for n in refs.objects if n.startswith(("Shawl", "Blade", "Jade", "Ring", "Realm"))
        ]
    assert len(data.objects) == 24
    assert len(data.actions) == 4
    for clip in data.actions:
        clip.use_fake_user = True
    old = data.objects[0].parent
    assert old is not None and old != actor and len(old.data.bones) == len(actor.data.bones) == 57
    for b in old.data.bones:
        ref = actor.data.bones[b.name]
        assert (ref.head_local - b.head_local).length < 0.0001 and (
            ref.tail_local - b.tail_local
        ).length < 0.0001, b.name
    sets = row("装备 · 任选一套", scene.collection)
    forms = row("境界 · 全部隐藏为炼气", scene.collection)
    dress = [row(q, sets, i != 4) for i, q in enumerate(SETS)]
    starter = row("初始长剑", sets, True)
    blade = scene.objects["Jian"]
    for c in list(blade.users_collection):
        c.objects.unlink(blade)
    starter.objects.link(blade)
    for mesh in data.objects:
        r = int(mesh.name[-1])
        target = row(STAGES[r], forms, r != 4) if mesh.name.startswith("Realm") else dress[r]
        target.objects.link(mesh)
        mesh.parent = actor
        mesh.modifiers["Deform"].object = actor
        mesh.hide_render = False
        mesh.hide_viewport = False
        assert all(name in actor.data.bones for name in mesh.vertex_groups.keys())
    bpy.data.objects.remove(old, do_unlink=True)
    with bpy.data.libraries.load(str(OUT / "Finery.blend"), link=False) as (refs, finery):
        finery.actions = list(refs.actions)
        finery.objects = [
            n for n in refs.objects if n in ("Kingfisher", "CloudYoke", "Frostlocks", "SilkVeil")
        ]
    assert len(finery.actions) == 16
    for clip in finery.actions:
        clip.use_fake_user = True
    head = row("点翠与发丝", scene.collection)
    cloth = row("云肩与披帛 · 初境", scene.collection, True)
    source = finery.objects[0].parent
    for mesh in finery.objects:
        group = head if mesh.name in ("Kingfisher", "Frostlocks") else cloth
        group.objects.link(mesh)
        mesh.parent = actor
        mesh.modifiers["Deform"].object = actor
    bpy.data.objects.remove(source, do_unlink=True)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.shading.color_type = "VERTEX"
            area.spaces.active.overlay.show_overlays = False
    bpy.context.view_layer.update()
    scene.camera = scene.objects["Full length"]
    scene.camera.data.lens *= 0.917
    for obj in data.objects:
        if obj.name.endswith("4"):
            obj.hide_set(False)
    bpy.data.texts.new("云行舟 · 换装").write(
        """展开「装备」和「境界」集合，使用显示器与相机图标同时切换视口及渲染。
每组保留一项可见。炼气时关闭全部境界集合。初始长剑单独显示，勿与另一把剑叠加。
以 Forms_ 开头的 16 段动作为原生版连招和身法。选择 YunXingzhou 骨架，在动作编辑器切换动作。Lotus、Phoenix、Moon、Sun 对应四次突破。模型与绑定可编辑，游戏中的染色、光效和技能由 Godot 着色器负责。
"""
    )
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "YunWardrobe.blend"), compress=True)
    print(
        "Fitting room",
        len(data.objects),
        "parts",
        len(actor.data.bones),
        "bones",
        len(bpy.data.actions),
        "actions",
    )


if __name__ == "__main__":
    main()
