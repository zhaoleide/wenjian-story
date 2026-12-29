"""A ready-to-view lighting setup, added only to the editable Blender file."""

import bpy
from mathutils import Vector


def ink_preview(actor):
    # Preserve the hand-painted tones in the Cycles cameras as well as in
    # Three. Keep light transport and the glTF PBR material separate from the
    # camera-facing wash, so the portrait itself doesn't illuminate the collar.
    for mesh in actor.children:
        if mesh.type != 'MESH' or mesh.name == 'Wisps':
            continue
        mat = mesh.data.materials[0]
        tree = mat.node_tree
        bsdf = tree.nodes.get('Principled BSDF')
        source = bsdf.inputs['Base Color'].links[0].from_socket
        lit = tree.nodes.get('Material Output')
        factor = 0.51
        if mesh.name in {'Face', 'Eyes', 'Ear', 'Skin', 'Lashes', 'Hairline', 'JadeDrop', 'Collar'}:
            factor = 0.93
        if mesh.name in {'Jian', 'Ornaments', 'Trim'}:
            factor = 0.23
        color = tree.nodes.new('ShaderNodeEmission')
        color.location = (6, 373)
        color.inputs['Strength'].default_value = {
            'Porcelain': 1.37,
            'SilkTie': 1.62,
            'Crane': 1.38,
            'JadeSilk': 1.42,
        }.get(mesh.name, 1.04)
        tree.links.new(source, color.inputs['Color'])
        ray = tree.nodes.new('ShaderNodeLightPath')
        ray.location = (-510, 830)
        amt = tree.nodes.new('ShaderNodeMath')
        amt.location = (-199, 728)
        amt.operation = 'MULTIPLY'
        amt.inputs[1].default_value = factor
        tree.links.new(ray.outputs['Is Camera Ray'], amt.inputs[0])
        mix = tree.nodes.new('ShaderNodeMixShader')
        mix.location = (332, 322)
        tree.links.new(amt.outputs[0], mix.inputs[0])
        tree.links.new(bsdf.outputs[0], mix.inputs[1])
        tree.links.new(color.outputs[0], mix.inputs[2])
        lit.location = (589, 296)
        tree.links.new(mix.outputs[0], lit.inputs['Surface'])


def setup(scene, actor):
    ink_preview(actor)
    studio = bpy.data.collections.new('Studio')
    scene.collection.children.link(studio)
    scene.world = bpy.data.worlds.new('Dusk')
    scene.world.color = (0.039, 0.079, 0.105)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 192
    scene.cycles.max_bounces = 5
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 1440
    scene.render.resolution_percentage = 100

    def place(data, pos, target):
        obj = bpy.data.objects.new(data.name, data)
        studio.objects.link(obj)
        obj.location = pos
        obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z', 'Y').to_euler()
        return obj

    # Separate floor for contact shadows. All studio objects are added
    # after export, leaving only the rigged character in the game file.
    surface = bpy.data.meshes.new('Slate')
    surface.from_pydata([(-50, -50, 0), (50, -50, 0), (50, 50, 0), (-50, 50, 0)], [], [(0, 1, 2, 3)])
    floor = bpy.data.objects.new('Slate', surface)
    studio.objects.link(floor)
    stone = bpy.data.materials.new('Stone')
    stone.use_nodes = True
    shader = stone.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (0.023, 0.074, 0.092, 1)
    shader.inputs['Roughness'].default_value = 0.65
    floor.data.materials.append(stone)

    def light(label, pos, color, power, size):
        emitter = bpy.data.lights.new(label, 'AREA')
        emitter.shape = 'DISK'
        emitter.energy = power
        emitter.size = size
        emitter.color = color
        place(emitter, pos, (0, 0, 1.46))

    def camera(label, pos, focus, size):
        lens = bpy.data.cameras.new(label)
        lens.type = 'ORTHO'
        lens.ortho_scale = size
        return place(lens, pos, focus)

    light('Lantern', (3.2, -4.3, 4.58), (1.0, 0.88, 0.77), 364, 4.6)
    light('Fill', (-3.45, -2.81, 2.45), (0.63, 0.82, 1), 189, 3.4)
    light('Moon', (-1.67, 2.26, 3.34), (0.54, 0.92, 1), 219, 1.85)
    light('Gold', (2.1, 1.69, 3.57), (1, 0.62, 0.31), 138, 1.53)
    camera('Portrait', (2.04, -7, 2.38), (0.017, 0, 1.975), 0.912)
    scene.camera = camera('Full length', (-2.2, -9.5, 2.4), (-0.302, 0.02, 1.16), 2.82)
    scene.frame_set(39)
    actor.show_in_front = False
    actor.select_set(True)
    bpy.context.view_layer.objects.active = actor
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type != 'VIEW_3D':
                continue
            view = area.spaces.active
            view.shading.type = 'MATERIAL'
            view.overlay.show_overlays = False
            region = view.region_3d
            region.view_location = (-0.29, 0, 1.2)
            region.view_rotation = scene.camera.rotation_euler.to_quaternion()
            region.view_distance = 3.93
            region.view_perspective = 'ORTHO'
