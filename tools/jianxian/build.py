"""Run via Blender 4.3 in background mode. See art/jianxian/README.md."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True

import bpy
from attire import boots, dress, hands, skirts, sleeves, streamers, sword
from face import face
from figure import hair
from coiffure import crest
from rig import skeleton
from pack import pack
from weave import OUTPUT, ROOT, Workshop

bpy.ops.wm.read_factory_settings(use_empty=True)
actor = skeleton()
w = Workshop()
for make in [face, hair, crest, dress, sleeves, hands, boots, skirts, streamers, sword]:
    make(w)
for piece in w.values():
    print(piece.name, len(piece.coords), 'vertices', len(piece.faces) * 2, 'triangles')
    piece.emit(actor)

scene = bpy.context.scene
scene.render.fps = 60
scene.frame_start = 1
scene.frame_end = 121
scene.view_settings.view_transform = 'Standard'
if '--bind-only' in sys.argv:
    dest = OUTPUT / 'bind.glb'
else:
    from motion import animate

    animate(actor)
    dest = ROOT / 'assets' / 'jianxian.glb'

bpy.ops.export_scene.gltf(
    filepath=str(dest),
    export_format='GLB',
    export_yup=True,
    export_skins=True,
    export_vertex_color='MATERIAL',
    export_image_format='AUTO',
    export_rest_position_armature=True,
    export_animations='--bind-only' not in sys.argv,
    export_animation_mode='ACTIONS',
    export_force_sampling=False,
    export_optimize_animation_size=True,
    export_anim_slide_to_zero=True,
    export_frame_range=False,
    export_cameras=False,
    export_lights=False,
)
pack(dest)
print('Exported', dest, dest.stat().st_size, 'bytes')
if '--bind-only' not in sys.argv:
    from studio import setup

    setup(scene, actor)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT / 'yun-xingzhou.blend'), compress=True)
