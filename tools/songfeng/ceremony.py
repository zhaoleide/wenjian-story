"""Author four glTF actions for the same armature as the sword immortal.

Times below are fractions of a 156-frame shot. Wrist and pole targets are
relative to the shoulder, in the Y-up character coordinate system. The actor
stays rooted on the terrace, so only the skeleton rises during the flourish.
"""

from math import cos, pi, sin, tau

import bpy
from motion import V, Z, action, path, smooth, turn
from weave import SIDES

LENGTH = 156
# Sword wrist, free wrist, and blade azimuth/elevation. First gather close to
# the heart. The four open poses trace a bud, a wing, a crescent and a sword salute.
ACTIONS = {
    "Lotus": ((-0.342, -0.423, 0.359), (-0.202, -0.172, 0.422), (-0.927, -0.428)),
    "Phoenix": ((-0.389, -0.227, 0.336), (0.434, 0.211, 0.363), (-0.765, 0.217)),
    "Moon": ((-0.378, -0.301, 0.316), (0.152, 0.213, 0.493), (-0.961, -0.31)),
    "Sun": ((-0.186, -0.458, 0.401), (-0.172, -0.114, 0.409), (-0.962, 1.245)),
}


def pose(actor, index, name, t):
    idle = action(actor, "Idle", 0.126 + t * 0.713)
    wind = action(actor, "Fly", t + 0.086 * index)
    opening = smooth(t / 0.382) * (1 - smooth((t - 0.525) / 0.475))
    suspension = smooth((t - 0.038) / 0.287) * (1 - smooth((t - 0.582) / 0.348))
    floating = suspension * (0.163 + 0.015 * index + 0.028 * sin(pi * t))
    phase = sin(t * tau - 0.38)
    facing = [-0.244, 0.33, -0.286, 0.198][index]
    yaw = -0.302 + 0.031 * sin((0.126 + t * 0.713) * tau) + opening * (facing + 0.144 * phase)
    lean = 0.021 - 0.116 * opening + 0.132 * sin(t * tau * 1.36) * opening
    tilt = 0.041 + 0.051 * opening * phase
    p = idle
    p.offset += V((-0.037 * opening, floating, -0.019 * opening))
    p.put("Hips", turn(0, yaw * 0.26, tilt * 0.25))
    p.put("Spine", turn(lean * 0.53, yaw * 0.29, tilt * 0.37))
    p.put("Chest", turn(lean * 0.47, yaw * 0.45, tilt * 0.38))
    p.put("Neck", turn(-0.42 * lean, -0.29 * yaw, -0.38 * tilt))
    nod = 0.116 * sin(t * 2.15 * pi + 0.66) * opening
    p.put("Head", turn(-0.49 * lean + nod, -0.54 * yaw + 0.085 * opening * phase, -0.34 * tilt))
    right, left, angles = ACTIONS[name]
    for d, side in SIDES:
        # Draw the trailing foot up as the planted foot leaves the floor.
        trailing = d > 0
        foot = V((d * 0.086 + 0.018, 0.119 + floating, 0.033 - d * 0.121))
        foot += V((d * 0.024, 0.087 if trailing else 0.009, -0.122 if trailing else 0.042)) * suspension
        p.two("Thigh" + side, "Calf" + side, foot, V((d * 0.12, 0.023, 1)))
        p.put(
            "Foot" + side,
            turn((0.347 if trailing else 0.136) * suspension, d * (0.455 if trailing else 0.087)),
            True,
        )
        p.put("Shoulder" + side, turn(0, -d * (0.09 + 0.137 * opening), d * (0.02 + 0.066 * opening)))
        start = p.origin("Arm" + side)
        if d < 0:
            wrist = path(
                t,
                [
                    (0, (-0.098, -0.579, 0.332)),
                    (0.16, (-0.053, -0.43, 0.503)),
                    (0.38, right),
                    (0.63, (right[0] - 0.033, right[1] + 0.031, right[2] + 0.042)),
                    (0.86, (-0.234, -0.483, 0.382)),
                    (1, (-0.098, -0.579, 0.332)),
                ],
            )
        else:
            wrist = path(
                t,
                [
                    (0, (0.117, -0.677, -0.082)),
                    (0.182, (-0.214, -0.333, 0.366)),
                    (0.35, left),
                    (0.596, (left[0] + 0.053, left[1] + 0.059, left[2] - 0.012)),
                    (0.816, (0.407, -0.306, 0.34)),
                    (1, (0.117, -0.677, -0.082)),
                ],
            )
        p.two("Arm" + side, "Forearm" + side, start + wrist, V((d * 0.469, -0.572, -0.794)))
        p.put(
            "Hand" + side,
            (
                turn(0.052, -0.193 - 0.321 * opening, -0.137 - 0.12 * opening)
                if trailing
                else turn(0.046, 0.028, 0.137)
            ),
        )
    sword = path(
        t,
        [
            (0, (-0.718, -0.533, 0)),
            (0.183, (-0.809, -0.334, 0)),
            (0.374, (*angles, 0)),
            (0.601, (angles[0] + 0.173, angles[1] - 0.094, 0)),
            (0.836, (-0.867, -0.355, 0)),
            (1, (-0.718, -0.533, 0)),
        ],
    )
    az, height = sword.x, sword.y
    p.put(
        "Blade",
        Z.rotation_difference(V((sin(az) * cos(height), sin(height), cos(az) * cos(height)))),
        True,
    )
    # Propagate the gust down the hair, ribbons and train after takeoff.
    for bone in p.local:
        if bone.startswith(
            ("Ponytail", "Ribbon", "Tress", "Pendant", "Sash", "Hem", "Train", "Fold", "Apron")
        ):
            lag = 0.016 * int(next((c for c in bone if c.isdigit()), "0"))
            spread = smooth((t - lag) / 0.32) * (1 - smooth((t - 0.481 - lag) / 0.428))
            p.local[bone] = p.local[bone].slerp(wind.local[bone], 0.68 * spread)
    return p


def choreograph(actor):
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 0
    scene.frame_end = LENGTH
    actor.animation_data_create()
    for index, name in enumerate(ACTIONS):
        clip = bpy.data.actions.new(name)
        clip.use_fake_user = True
        actor.animation_data.action = clip
        previous = {}
        for frame in range(0, LENGTH + 1, 3):
            pose(actor, index, name, frame / LENGTH).key(actor, frame, previous)
        for channel in clip.fcurves:
            for key in channel.keyframe_points:
                key.interpolation = "LINEAR"
    actor.animation_data.action = bpy.data.actions["Sun"]
    scene.frame_set(0)
