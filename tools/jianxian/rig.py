"""Bind skeleton. R and L belong to the wearer, not the camera."""

import bpy
from weave import SIDES, xyz, rest_point

HIPS = (0, 1.204, 0)
SHOULDER = (0.203, 1.788, -0.01)
ELBOW = (0.294, 1.437, -0.015)
WRIST = (0.376, 1.102, 0.058)
PALM = (0.380, 1.023, 0.083)
GRIP = (-PALM[0], PALM[1], PALM[2])
THIGH = (0.109, 1.187, 0)
KNEE = (0.122, 0.654, 0.032)
ANKLE = (0.149, 0.119, -0.005)
PONY = [
    (0, 2.287, -0.119),
    (0.018, 2.025, -0.269),
    (-0.025, 1.698, -0.312),
    (0.047, 1.381, -0.414),
    (-0.019, 1.062, -0.489),
    (-0.124, 0.861, -0.557),
]


def skeleton():
    data = bpy.data.armatures.new('Qingluan')
    actor = bpy.data.objects.new('YunXingzhou', data)
    bpy.context.collection.objects.link(actor)
    bpy.context.view_layer.objects.active = actor
    actor.select_set(True)
    actor.show_in_front = True
    data.display_type = 'STICK'
    bpy.ops.object.mode_set(mode='EDIT')

    def joint(name, parent, a, b):
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = xyz(rest_point(name, a)), xyz(rest_point(name, b))
        if parent:
            bone.parent = data.edit_bones[parent]

    def linked(label, parent, points):
        for i, (p, q) in enumerate(zip(points, points[1:])):
            k = label.replace('*', str(i + 1))
            joint(k, parent, p, q)
            parent = k

    joint('Hips', None, HIPS, (0, 1.439, 0))
    joint('Spine', 'Hips', (0, 1.439, 0), (0, 1.628, 0))
    joint('Chest', 'Spine', (0, 1.628, 0), (0, 1.841, -0.013))
    joint('Neck', 'Chest', (0, 1.841, -0.013), (0, 1.938, 0.009))
    joint('Head', 'Neck', (0, 1.938, 0.009), (0, 2.258, 0.009))
    linked('Ponytail*', 'Head', PONY)
    linked('Apron*', 'Hips', [(0, 1.402, 0.15), (0, 1.062, 0.204), (0, 0.814, 0.232), (0, 0.672, 0.26)])
    linked('Train*', 'Hips', [(0, 1.402, -0.15), (0, 0.98, -0.234), (0, 0.623, -0.375), (0, 0.233, -0.542)])
    for sign, side in SIDES:

        def mirror(p):
            return (p[0] * sign, p[1], p[2])

        shoulder, elbow, wrist, palm, thigh, knee, ankle = map(
            mirror, (SHOULDER, ELBOW, WRIST, PALM, THIGH, KNEE, ANKLE)
        )
        joint('Shoulder' + side, 'Chest', mirror((0.058, 1.807, 0)), shoulder)
        joint('Arm' + side, 'Shoulder' + side, shoulder, elbow)
        joint('Forearm' + side, 'Arm' + side, elbow, wrist)
        joint('Hand' + side, 'Forearm' + side, wrist, palm)
        joint('Thigh' + side, 'Hips', thigh, knee)
        joint('Calf' + side, 'Thigh' + side, knee, ankle)
        joint('Foot' + side, 'Calf' + side, ankle, mirror((0.15, 0.057, 0.202)))
        linked(
            'Ribbon*' + side,
            'Head',
            list(
                map(
                    mirror,
                    [
                        (0.026, 2.28, -0.165),
                        (0.129, 1.993, -0.313),
                        (0.17, 1.645, -0.402),
                        (0.263, 1.316, -0.564),
                        (0.282, 0.987, -0.798),
                    ],
                )
            ),
        )
        linked(
            'Hem*' + side,
            'Hips',
            list(
                map(
                    mirror,
                    [(0.176, 1.398, 0.006), (0.253, 0.989, -0.021), (0.342, 0.607, -0.061), (0.451, 0.187, -0.137)],
                )
            ),
        )
        linked(
            'Sash*' + side,
            'Hips',
            list(
                map(
                    mirror,
                    [(0.149, 1.419, -0.023), (0.262, 1.104, -0.143), (0.362, 0.801, -0.365), (0.531, 0.506, -0.749)],
                )
            ),
        )
        joint('Fold' + side, 'Hips', mirror((0.113, 1.395, 0.108)), mirror((0.202, 0.574, 0.244)))
        joint('Tress' + side, 'Head', mirror((0.096, 2.097, 0.083)), mirror((0.176, 1.57, 0.222)))
        joint('Pendant' + side, 'Head', mirror((0.107, 2.039, 0.018)), mirror((0.107, 1.923, 0.018)))
    joint('Blade', 'HandR', GRIP, (-0.38, 1.023, 1.55))
    bpy.ops.object.mode_set(mode='OBJECT')
    return actor
