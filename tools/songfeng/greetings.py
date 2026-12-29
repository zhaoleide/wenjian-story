"""Local travellers. Walk cycle with a planted foot, standing bow and herb picking."""

from math import pi, cos, sin, tau
import bpy
from motion import V, action, turn, smooth
from weave import SIDES


def pose(actor, clip, t):
    p = action(actor, "Idle", t)
    a = t * tau
    # The swing foot only rises in the second half of its arc. The stride
    # is 1.52m per loop. Runtime adjusts playback rate to measured distance.
    walk = 1.0 if clip == "Walk" else 0.0
    crest = smooth(t / 0.333) * (1.0 - smooth((t - 0.59) / 0.38))
    bow = crest if clip == "Bow" else 0.0
    pick = crest if clip == "Gather" else 0.0
    rest = float(clip == "Rest")
    yaw = (0.114 + 0.081 * sin(a)) * rest + 0.124 * sin(a) * walk - 0.159 * pick
    roll = -0.046 * rest + 0.042 * cos(a) * walk
    lean = 0.018 * sin(a) * rest + 0.037 + 0.379 * bow + 0.516 * pick
    rise = 0.006 * sin(a) * rest - 0.013 - (0.011 + 0.052 * (sin(a) ** 2)) * walk - 0.385 * pick
    p.offset = V((0.037 * cos(a) * walk + rest * 0.026 + pick * 0.081, rise, 0.083 * pick))
    p.put("Hips", turn(0.0, -yaw * 0.641, roll))
    p.put("Spine", turn(lean * 0.511, yaw * 0.84, -roll * 0.461))
    p.put("Chest", turn(lean * 0.489, yaw * 0.8, -roll * 0.452))
    p.put("Neck", turn(-0.026 + 0.184 * pick + 0.132 * bow, -0.25 * yaw))
    p.put(
        "Head",
        turn(0.009 * sin(a) + 0.174 * bow + 0.082 * pick, -0.041 * sin(a) - 0.79 * yaw, 0.019 * cos(a)),
    )
    for d, k in SIDES:
        cycle = a + (pi if d < 0 else 0.0)
        reach = sin(cycle) * walk
        lift = max(0.0, -cos(cycle)) * walk
        ankle = V(
            (
                d * (0.139 + pick * 0.052),
                0.119 + 0.091 * lift,
                0.382 * reach + d * (0.024 + rest * 0.091 + 0.288 * pick),
            )
        )
        p.two("Thigh" + k, "Calf" + k, ankle, V((d * 0.151, 0.0, 1.0)))
        p.put("Foot" + k, turn(-0.131 * lift + 0.229 * max(0.0, -reach) * lift, d * 0.094), True)
        p.put("Shoulder" + k, turn(0.0, -0.073 * reach, -0.074 * d))
        base = p.origin("Arm" + k)
        wrist = base + V((d * 0.119, -0.674 + 0.097 * reach * reach, 0.086 - 0.244 * reach))
        wrist = wrist.lerp(base + V((d * 0.102, -0.641 - 0.014 * sin(a), 0.186 - 0.161 * d)), rest)
        # Palm against fist, fingers slightly staggered. The blade is slung
        # across the back for these three actions, clear of both wrists.
        clasp = p.loc["Chest"] + V((d * 0.075, 0.07 - 0.192 * bow, 0.338))
        wrist = wrist.lerp(clasp, bow)
        if d < 0:
            gathering = V((-0.162, 0.254 + 0.037 * cos(a * 2.0), 0.528 + 0.029 * sin(3 * a)))
        else:
            gathering = V((0.267, 0.673, 0.554))
        wrist = wrist.lerp(gathering, pick)
        p.two("Arm" + k, "Forearm" + k, wrist, V((d * 0.671, -0.337, -0.767)))
        p.put(
            "Hand" + k,
            turn(-0.833 * bow - 0.126 * pick + 0.284 * reach, -0.188 * d * bow, -d * 0.679 * bow),
            True,
        )
        for j in range(1, 4):
            p.put(
                "Hem" + str(j) + k,
                turn(
                    -reach * (0.294 if j == 1 else 0.081) - pick * (0.62 if j == 1 and d > 0 else 0.029),
                    0.033 * d,
                    0.029 * d,
                ),
            )
            p.put(
                "Sash" + str(j) + k,
                turn(0.101 * walk + 0.031 * sin(a - j * 0.7) - 0.077 * reach, 0.041 * d, 0.031 * d),
            )
            p.put(
                "Ribbon" + str(j) + k,
                turn(0.092 * walk + 0.054 * sin(a - j * 0.623) - 0.047 * bow, 0.032 * d, 0.067 * d),
            )
        p.put("Fold" + k, turn(-0.351 * reach - 0.548 * pick, 0.0, 0.073 * d))
        p.put("Tress" + k, turn(-0.061 * sin(a) - lean * 0.598, 0.032 * d, 0.027 * d))
        p.put("Pendant" + k, turn(-0.037 * cos(a) - lean * 0.874, 0.0, 0.064 * d))
    for j in range(1, 6):
        p.put(
            "Ponytail" + str(j),
            turn(
                0.054 * cos(a - j * 0.651) + 0.057 * walk - 0.039 * bow, 0.0, 0.063 * sin(a - j * 0.531)
            ),
        )
    for j in range(1, 4):
        p.put(
            "Train" + str(j),
            turn(0.053 * walk + 0.019 * cos(a - j * 0.46), 0.042 * sin(a - j * 0.61), 0.0),
        )
        p.put(
            "Apron" + str(j),
            turn(-(0.16 if j == 1 else 0.009) * walk - 0.23 * pick, 0.047 * sin(a - j * 0.21), 0.0),
        )
    p.put("Blade", turn(0.721, 0.0, -0.36), True)
    return p


def actions(actor):
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 0
    scene.frame_end = 218
    actor.animation_data_create()
    for name, length in [("Walk", 66), ("Bow", 112), ("Gather", 156), ("Rest", 218)]:
        clip = bpy.data.actions.new(name)
        clip.use_fake_user = True
        actor.animation_data.action = clip
        previous = {}
        for frame in range(0, length + 1, 2):
            pose(actor, name, frame / length).key(actor, frame, previous)
        for channel in clip.fcurves:
            for key in channel.keyframe_points:
                key.interpolation = "LINEAR"
    actor.animation_data.action = bpy.data.actions["Walk"]
    scene.frame_set(0)
