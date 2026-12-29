"""Native combat choreography authored in metres, radians, and fractions of a cast.

Each key describes the torso turn and incline, drop of the centre of gravity,
sword wrist relative to the right shoulder, edge azimuth and elevation,
and the balancing left wrist relative to its shoulder. Positive Z faces the
target. Contact and follow-up times match Trial.MIDPOINT and Trial.act.
"""

from math import atan2, cos, pi, sin

import bpy

from motion import Pose, Q, V, X, Y, Z, smooth, turn
from weave import SIDES, clamp, mix

READY = (-0.30, 0.022, 0.029, -0.103, -0.57, 0.335, -0.718, -0.486, 0.12, -0.675, -0.082)
HIGH = (-0.89, -0.053, 0.112, -0.54, 0.208, 0.169, -1.69, 0.39, -0.296, -0.191, 0.458)
CROSS = (0.58, 0.163, 0.137, 0.515, -0.204, 0.42, 1.504, -0.171, 0.274, 0.145, -0.313)
BACK = (-0.865, 0.038, 0.123, -0.474, 0.254, 0.224, -1.25, 0.79, -0.27, -0.174, 0.504)
DOWN = (0.273, 0.384, 0.267, -0.086, -0.418, 0.549, -0.154, -0.506, 0.342, 0.221, -0.433)
REST = (-0.365, 0.052, 0.08, -0.297, -0.448, 0.295, -0.836, -0.376, 0.347, -0.385, -0.209)
# Three cuts connect at the same guard. No interpolated idle between strokes.
SEQUENCES = {
    "Cut": [
        (0, READY),
        (0.186, HIGH),
        (0.424, (0.17, 0.196, 0.19, 0.126, -0.043, 0.669, -0.036, 0.052, 0.572, -0.093, -0.271)),
        (0.652, (0.812, 0.19, 0.215, 0.634, -0.28, 0.28, 1.873, -0.305, 0.298, 0.15, -0.396)),
        (1, CROSS),
    ],
    "Return": [
        (0, CROSS),
        (0.183, (0.764, 0.22, 0.209, 0.579, -0.29, 0.352, 1.728, -0.326, 0.323, 0.061, -0.205)),
        (0.424, (-0.19, 0.225, 0.163, -0.057, -0.23, 0.667, 0.064, -0.031, 0.513, -0.082, 0.028)),
        (0.664, (-1.013, -0.079, 0.095, -0.619, 0.153, 0.197, -1.778, 0.475, -0.182, -0.128, 0.43)),
        (1, BACK),
    ],
    "Cleave": [
        (0, BACK),
        (0.172, (-0.604, -0.16, 0.065, -0.077, 0.649, 0.184, -0.32, 1.594, 0.039, 0.142, 0.416)),
        (0.313, (-0.17, 0.057, 0.109, 0.062, 0.289, 0.572, -0.215, 1.127, 0.422, -0.234, 0.208)),
        (0.424, (0.361, 0.304, 0.241, 0.119, -0.129, 0.662, 0.034, 0.028, 0.56, 0.096, -0.411)),
        (0.576, DOWN),
        (0.764, (0.734, 0.283, 0.217, 0.476, -0.399, 0.403, 1.101, -0.416, 0.305, 0.199, -0.387)),
        (1, REST),
    ],
    "Thrust": [
        (0, READY),
        (0.159, (-0.962, 0.078, 0.166, -0.234, -0.328, -0.216, 0.263, 0.263, -0.052, -0.058, 0.677)),
        (0.365, (0.772, 0.341, 0.235, 0.072, -0.11, 0.731, 0.018, -0.015, 0.246, 0.244, -0.553)),
        (0.5, (0.873, 0.385, 0.248, 0.062, -0.104, 0.707, -0.005, 0.005, 0.367, 0.173, -0.614)),
        (0.772, (0.16, 0.146, 0.164, -0.032, -0.319, 0.491, -0.418, 0.256, 0.653, -0.099, -0.147)),
        (1, REST),
    ],
    "Sweep": [
        (0, READY),
        (0.187, (-1.09, 0.293, 0.261, -0.544, -0.217, -0.258, -2.092, -0.175, -0.297, -0.147, 0.48)),
        (0.377, (0.239, 0.317, 0.292, 0.086, -0.236, 0.66, 0.046, -0.241, 0.464, 0.174, -0.373)),
        (0.552, (1.177, 0.12, 0.197, 0.672, -0.086, 0.174, 2.012, 0.131, 0.412, 0.189, -0.285)),
        (0.722, (-0.135, 0.066, 0.141, -0.061, 0.019, 0.676, 0.068, 0.114, 0.656, -0.146, -0.228)),
        (0.886, (-0.941, 0.032, 0.121, -0.659, 0.173, 0.071, -1.899, 0.181, -0.105, -0.266, 0.475)),
        (1, REST),
    ],
    "Raise": [
        (0, READY),
        (0.178, (-0.828, 0.358, 0.283, 0.28, -0.424, 0.341, 0.72, 0.725, -0.369, -0.335, 0.342)),
        (0.374, (-0.661, -0.192, 0.016, -0.254, 0.625, 0.142, -0.346, 1.32, 0.606, 0.11, -0.198)),
        (0.525, (-0.214, -0.188, 0.029, -0.048, 0.68, 0.135, -0.025, 1.524, 0.483, 0.271, -0.377)),
        (0.67, (0.097, -0.134, 0.057, 0.264, 0.493, 0.346, 0.704, 1.257, 0.35, 0.144, 0.37)),
        (0.722, (0.428, 0.128, 0.123, 0.312, -0.14, 0.55, 0.876, 0.471, -0.359, -0.125, 0.507)),
        (0.812, (0.085, 0.158, 0.107, -0.288, 0.186, 0.498, -1.114, 0.929, -0.106, -0.082, 0.415)),
        (0.904, DOWN),
        (1, REST),
    ],
    "Dodge": [
        (0, READY),
        (0.18, (-0.348, 0.647, 0.254, -0.518, -0.35, -0.12, -1.879, -0.23, -0.145, -0.08, 0.487)),
        (0.488, (-0.732, 0.718, 0.316, -0.263, -0.167, -0.543, -2.72, -0.221, 0.253, -0.232, 0.537)),
        (0.753, (-0.844, 0.431, 0.207, -0.406, -0.193, -0.448, -2.376, -0.127, -0.262, -0.187, 0.346)),
        (1, REST),
    ],
    "Ward": [
        (0, READY),
        (0.16, (-0.158, 0.177, 0.161, 0.308, -0.315, 0.372, 0.285, 0.93, -0.24, -0.397, 0.413)),
        (0.347, (-0.031, -0.053, 0.106, 0.214, -0.099, 0.404, 0.017, 1.496, -0.207, -0.052, 0.45)),
        (0.58, (-0.334, -0.122, 0.053, -0.225, 0.07, 0.425, -0.694, 1.334, 0.251, 0.197, 0.352)),
        (0.769, (-0.621, 0.029, 0.151, -0.484, -0.162, 0.167, -1.064, 0.525, 0.167, -0.118, 0.528)),
        (1, REST),
    ],
    "Vermilion": [
        (0, READY),
        (0.201, (-0.69, 0.28, 0.205, 0.317, -0.29, 0.431, 1.207, 0.648, -0.4, -0.181, 0.429)),
        (0.327, (-0.869, -0.092, 0.062, -0.584, 0.266, -0.244, -2.119, 0.44, 0.417, 0.397, 0.255)),
        (0.448, (0.412, 0.213, 0.147, 0.18, -0.168, 0.651, 0.12, 0.009, 0.598, 0.279, -0.31)),
        (0.583, (0.91, -0.076, 0.072, 0.589, 0.164, 0.164, 1.901, 0.481, 0.322, 0.362, -0.339)),
        (0.722, (-0.218, 0.197, 0.149, -0.063, -0.183, 0.617, -0.042, 0.141, 0.491, 0.416, 0.147)),
        (0.854, (-0.89, 0.117, 0.198, -0.504, -0.331, 0.04, -1.786, -0.293, -0.106, -0.016, 0.621)),
        (1, REST),
    ],
    "Frost": [
        (0, READY),
        (0.212, (-0.665, 0.112, 0.186, 0.23, -0.21, 0.473, 0.951, 0.759, -0.22, -0.083, 0.384)),
        (0.351, (-0.558, -0.151, 0.064, 0.411, 0.057, 0.409, 1.451, 0.364, -0.172, 0.326, 0.413)),
        (0.466, (0.153, -0.164, 0.034, -0.318, 0.467, 0.338, -0.854, 0.743, 0.279, 0.146, 0.479)),
        (0.679, (-0.601, -0.023, 0.093, -0.506, 0.173, 0.274, -1.413, 0.434, 0.342, 0.105, 0.526)),
        (0.836, (-0.826, 0.095, 0.159, -0.425, -0.169, 0.183, -1.837, -0.006, -0.287, -0.031, 0.555)),
        (1, REST),
    ],
    "Starfall": [
        (0, READY),
        (0.116, (-0.277, 0.328, 0.296, 0.193, -0.418, 0.405, -0.237, 0.9, -0.305, -0.319, 0.371)),
        (0.314, (-0.117, -0.19, 0.026, -0.659, 0.14, 0.117, -1.633, 0.128, 0.654, 0.178, 0.022)),
        (0.41, (0.012, -0.233, 0.029, -0.514, 0.472, 0.041, -1.354, 0.81, 0.547, 0.416, 0.186)),
        (0.551, (0.632, -0.098, 0.041, 0.201, 0.449, 0.32, -0.311, 1.365, -0.173, 0.174, 0.354)),
        (0.722, (0.422, 0.132, 0.089, 0.205, -0.026, 0.603, 0.146, 0.075, -0.137, -0.094, 0.594)),
        (0.839, (-0.805, 0.034, 0.037, -0.289, 0.443, 0.295, -1.437, 0.847, -0.019, -0.129, 0.539)),
        (0.904, (0.688, 0.277, 0.247, 0.026, -0.185, 0.704, -0.025, -0.097, 0.207, 0.181, -0.564)),
        (1, (0.127, 0.163, 0.19, -0.182, -0.276, 0.55, -0.241, -0.317, 0.465, -0.098, -0.27)),
    ],
    # Lead with the palm, point the sword skyward on the flash, draw it down
    # through a diagonal guard. Leave space either side of the crown.
    "Thunderbolt": [
        (0, READY),
        (0.148, (-0.702, 0.192, 0.183, -0.502, -0.338, 0.211, -1.431, -0.152, -0.096, 0.023, 0.636)),
        (0.277, (-0.583, -0.038, 0.085, -0.514, 0.182, 0.341, -1.157, 0.77, 0.114, 0.11, 0.582)),
        (0.412, (-0.242, -0.127, 0.052, -0.241, 0.591, 0.316, -0.65, 1.432, 0.434, -0.082, 0.375)),
        (0.526, (-0.269, -0.116, 0.083, -0.197, 0.545, 0.348, -0.467, 1.304, 0.516, -0.035, 0.308)),
        (0.748, (0.421, 0.237, 0.159, 0.246, -0.073, 0.647, 0.372, 0.196, 0.49, -0.22, -0.25)),
        (1, REST),
    ],
    # Low hand at the waist. Cast the arcs from an extended, level point
    # and keep the off hand counterbalancing as the blade tracks the chain.
    "Relay": [
        (0, READY),
        (0.131, (-0.962, 0.053, 0.156, -0.45, -0.232, -0.235, -0.827, 0.324, -0.123, 0.16, 0.621)),
        (0.311, (0.469, 0.265, 0.214, 0.113, 0.029, 0.684, 0.042, 0.013, 0.438, 0.168, -0.456)),
        (0.466, (0.722, 0.219, 0.181, 0.247, 0.039, 0.644, 0.308, 0.174, 0.36, 0.218, -0.38)),
        (0.601, (0.204, 0.139, 0.124, -0.171, 0.147, 0.643, -0.317, 0.212, 0.336, 0.274, -0.233)),
        (0.798, (0.477, 0.124, 0.145, 0.038, -0.133, 0.646, 0.041, 0.066, 0.429, 0.133, -0.432)),
        (1, REST),
    ],
    # Fold low with a trailing edge. Cross the midline at dash arrival
    # and let the right arm follow a rising arc all the way past the left.
    "Flash": [
        (0, READY),
        (0.144, (-0.932, 0.33, 0.264, -0.466, -0.314, -0.266, -1.895, -0.073, -0.193, -0.061, 0.483)),
        (0.322, (-0.701, 0.499, 0.251, -0.543, -0.164, -0.342, -2.22, -0.171, -0.047, 0.053, 0.581)),
        (0.403, (-0.464, 0.411, 0.221, -0.577, -0.23, 0.173, -1.473, -0.24, 0.361, 0.024, 0.289)),
        (0.502, (0.325, 0.313, 0.197, 0.082, -0.233, 0.637, 0.052, -0.043, 0.544, 0.117, -0.31)),
        (0.67, (0.907, 0.094, 0.129, 0.567, 0.246, 0.253, 1.751, 0.577, 0.264, -0.137, -0.534)),
        (0.811, (0.586, 0.128, 0.136, 0.532, 0.139, 0.266, 1.359, 0.349, 0.457, -0.276, -0.218)),
        (1, REST),
    ],
    # Trace the rim of the seal, then drive both hands toward its centre.
    "Storm": [
        (0, READY),
        (0.176, (-0.825, -0.059, 0.085, -0.609, 0.094, 0.184, -1.742, 0.251, 0.14, 0.047, 0.632)),
        (0.336, (-0.473, -0.158, 0.048, -0.266, 0.542, 0.164, -0.878, 1.208, 0.416, 0.371, 0.362)),
        (0.487, (0.132, 0.326, 0.294, -0.061, -0.361, 0.529, -0.074, -0.323, 0.234, -0.186, 0.56)),
        (0.612, (0.153, 0.342, 0.313, -0.038, -0.428, 0.547, -0.023, -0.327, 0.163, -0.213, 0.60)),
        (0.809, (-0.45, 0.019, 0.163, -0.422, -0.241, 0.432, -0.871, 0.119, -0.19, 0.106, 0.592)),
        (1, REST),
    ],
    # Airborne seal, crossing cut, reverse, then a steep overhead finish.
    "Judgment": [
        (0, READY),
        (0.107, (-0.647, 0.213, 0.247, -0.385, -0.427, 0.328, -1.124, -0.294, -0.163, 0.131, 0.471)),
        (0.221, (-0.819, -0.142, 0.035, -0.398, 0.409, 0.27, -1.337, 1.032, -0.153, 0.226, 0.551)),
        (0.352, (0.208, 0.139, 0.09, 0.061, 0.222, 0.646, 0.037, 0.549, 0.517, -0.196, -0.203)),
        (0.442, (0.914, 0.057, 0.087, 0.514, 0.32, 0.32, 1.744, 0.844, 0.429, -0.068, -0.343)),
        (0.572, (-0.174, 0.237, 0.13, -0.002, -0.071, 0.69, -0.061, -0.052, 0.523, 0.211, 0.141)),
        (0.641, (-0.884, -0.042, 0.051, -0.47, 0.239, 0.334, -1.249, 0.736, -0.243, 0.037, 0.523)),
        (0.715, (-0.377, -0.162, 0.071, -0.197, 0.608, 0.222, -0.306, 1.556, 0.312, 0.016, 0.537)),
        (0.796, (0.287, 0.324, 0.207, 0.073, -0.095, 0.666, 0.058, 0.022, 0.492, -0.033, -0.462)),
        (0.856, DOWN),
        (1, REST),
    ],
}
FRAMES = (24, 24, 30, 30, 38, 60, 18, 36, 44, 40, 66, 34, 44, 42, 41, 72)


def key_pose(keys, t):
    """Cubic in time. A stopped wrist at reversals, continuous speed through contact."""
    i = next((index for index, (phase, _) in enumerate(keys[1:]) if phase >= t), len(keys) - 2)
    a, b = keys[i : i + 2]
    prev = keys[max(0, i - 1)]
    after = keys[min(len(keys) - 1, i + 2)]
    duration = b[0] - a[0]
    u = clamp((t - a[0]) / duration)

    def tangent(row, middle, next0, j):
        x = middle[1][j] - row[1][j]
        y = next0[1][j] - middle[1][j]
        if x * y <= 0:
            return 0.0
        return duration * 2 / ((middle[0] - row[0]) / x + (next0[0] - middle[0]) / y)

    return tuple(
        mix(x, y, smooth(u))
        + u * (1 - u) * ((1 - u) * tangent(prev, a, b, j) - u * tangent(a, b, after, j))
        for j, (x, y) in enumerate(zip(a[1], b[1]))
    )


def wrist(keys, t, start):
    # A straight chord between outstretched poses can bring the hand
    # through the shoulder. Keep the hand on an arc about the joint.
    i = next((idx for idx, (at, _) in enumerate(keys[1:]) if t <= at), len(keys) - 2)
    (a, k1), (b, k2) = keys[i : i + 2]
    u = smooth((t - a) / (b - a))
    p, q = V(k1[start : start + 3]), V(k2[start : start + 3])
    x = p.normalized().slerp(q.normalized(), u)
    return x * mix(min(0.688, p.length), min(0.688, q.length), u)


def stance(name, t):
    # Plant the rear foot while the lead foot steps out, hold through the
    # combination. The character controller supplies horizontal travel.
    first = name not in ("Return", "Cleave")
    last = name not in ("Cut", "Return")
    step = smooth(t / 0.347) if first else 1.0
    plant = 1.0 - smooth((t - 0.743) / 0.257) if last else 1.0
    if name in ("Ward", "Starfall", "Raise", "Frost", "Judgment", "Thunderbolt"):
        step *= 0.446
    return step * plant


def posture(actor, name, t):
    data = key_pose(SEQUENCES[name], t)
    turn0, lean, sink = data[:3]
    angles = data[6:8]
    step = stance(name, t)
    dash = name in ("Dodge", "Flash")
    airborne = name in ("Raise", "Starfall", "Judgment")
    hover = (
        smooth((t - 0.17) / 0.27) * (1 - smooth((t - 0.681) / 0.227))
        if airborne
        else 0.8 * sin(pi * t) if dash else 0.0
    )
    recoil = 0.212 * (name == "Thrust") * smooth(t / 0.31) * (1 - smooth((t - 0.59) / 0.284))
    roll = -0.114 * turn0 + 0.059 * step + 0.109 * hover
    offset = V(
        (0.051 - 0.131 * step + 0.041 * turn0, -sink, 0.012 + 0.122 * step + 0.146 * sink + recoil)
    )
    p = Pose(actor, offset)
    # Hips drive the sweep a fraction before the shoulder. Keep the chin and
    # eyes looking past the blade instead of winding up with the torso.
    lead = key_pose(SEQUENCES[name], min(1, t + 0.055))[0]
    hip = 0.329 * lead
    p.put("Hips", turn(0, hip, 0.175 * roll))
    p.put("Spine", turn(0.48 * lean, 0.374 * (turn0 - hip), roll * 0.42))
    p.put("Chest", turn(0.52 * lean, 0.626 * (turn0 - hip), roll * 0.405))
    p.put("Neck", turn(-0.46 * lean, -turn0 * 0.397, -roll * 0.49))
    p.put("Head", turn(-0.386 * lean - 0.089 * hover, -turn0 * 0.46 + angles[0] * 0.062, -roll * 0.33))
    for d, k in SIDES:
        lead_leg = d < 0
        step_height = 0.0
        if lead_leg and name not in ("Cleave", "Return"):
            step_height = 0.064 * sin(pi * clamp(t / 0.346))
        if lead_leg and name not in ("Cut", "Return"):
            step_height += 0.052 * sin(pi * clamp((t - 0.743) / 0.257))
        foot = V((d * 0.086 + 0.018, 0.119 + step_height, 0.033 - d * 0.121))
        foot += step * V((d * (0.149 if lead_leg else 0.048), 0, 0.377 if lead_leg else -0.03))
        toe = 0.0
        if airborne or dash:
            foot += hover * V((d * 0.055, 0.026 if lead_leg else 0.297, 0.074 if lead_leg else -0.402))
            toe = hover * (0.247 if lead_leg else 0.886)
        elif not lead_leg:
            stretch = clamp(1.56 * recoil + 0.45 * step + 0.196 * lean)
            foot.y += stretch * 0.168
            toe = stretch * 0.658
        p.two("Thigh" + k, "Calf" + k, foot, V((d * 0.221, 0.053, 1.0)))
        p.put("Foot" + k, turn(toe, d * (0.082 if lead_leg else 0.456 + 0.211 * step)), True)
        arm = wrist(SEQUENCES[name], t, 3 if lead_leg else 8)
        p.put("Shoulder" + k, turn(0.0, -d * (0.113 + 0.223 * arm.z), d * (0.047 + 0.154 * arm.y)))
        shoulder = p.origin("Arm" + k)
        # Transport a natural elbow plane with the wrist. The pole
        # never collapses when arm and rest elbow vectors coincide.
        rest = V((d * 0.45, -0.36, 0.826)).normalized()
        outward = V((d * 0.31, -1.0, -0.42))
        pole = rest.rotation_difference(arm.normalized()) @ outward
        p.two("Arm" + k, "Forearm" + k, shoulder + arm, pole)
        if not lead_leg:
            p.put("Hand" + k, turn(0.057 + 0.157 * step, -0.172, -0.116 - 0.09 * hover))
    az, el = angles
    # Resolve roll about the blade axis so the knuckles stay below the grip
    # even when the tip passes directly over the shoulder.
    blade = Q(Y, az) @ Q(X, -el) @ Q(Z, 0.169 - 0.258 * turn0)
    hand = p.rot["ForearmR"]
    # The backward-facing sword during a dodge is nearly opposite the
    # forearm. Preserve the pronated grip throughout the side step.
    if dash:
        rotation = Q(Y, az * 0.394) @ Q(X, -el) @ Q(Z, 0.17)
        grip = rotation.slerp(hand, 0.626)
    else:
        grip = hand.slerp(blade, 0.67)
    p.put("HandR", grip, True)
    p.put("Blade", blade, True)
    drape(p, name, t, step, turn0, hover)
    return p


def drape(p, name, t, step, yaw, hover):
    """Propagate a shoulder turn out to cloth and hair using distinct delays."""
    # Hold the same hanging pose for both ends of a linked pair.
    phase = (t + {"Return": 1.0, "Cleave": 2.0}.get(name, 0)) * pi
    wave = sin(phase)
    wind = (
        0.086 + 0.225 * step + 0.291 * hover + (0.293 * sin(t * pi) if name in ("Dodge", "Flash") else 0)
    )

    def sway(index):
        lag = key_pose(SEQUENCES[name], max(0, t - 0.048 * index))[0]
        return (lag - yaw) * sin(t * pi)

    for i in range(1, 6):
        drift = sway(i)
        a = phase - i * 0.52
        if i == 1:
            p.put(
                "Ponytail1",
                turn(0.052 + wind, -yaw * 0.184 + 0.21 * drift, 0.112 * wave - 0.125 * yaw),
                True,
            )
        else:
            p.put(
                "Ponytail" + str(i),
                turn(0.024 + 0.043 * sin(a), drift * 0.084, 0.036 * cos(a) + 0.093 * drift),
            )
    front = 0.0
    for d, k in SIDES:
        p.put("Tress" + k, turn(-0.065 + 0.344 * wind, -0.208 * yaw, d * (0.033 * wave + 0.03)))
        p.put("Pendant" + k, turn(0.12 * wind + 0.057 * wave, 0.0, d * 0.08 + 0.139 * sway(3)), True)
        for i in range(1, 5):
            a = phase - 0.567 * i + d * 0.821
            drift = sway(i)
            if i == 1:
                p.put(
                    "Ribbon1" + k,
                    turn(wind + 0.125 + 0.08 * sin(a), 0.132 * drift, d * 0.117 + 0.192 * drift),
                    True,
                )
            else:
                p.put(
                    "Ribbon" + str(i) + k,
                    turn(0.096 * sin(a), 0.08 * drift, 0.13 * cos(a) + 0.131 * drift),
                )
        for i in range(1, 4):
            a = phase - i * 0.72 + d * 0.765
            drift = sway(i)
            if i == 1:
                p.put(
                    "Sash1" + k,
                    turn(0.117 + 0.707 * wind, 0.232 * drift - 0.137 * d, d * (0.047 + 0.166 * step)),
                )
            else:
                p.put(
                    "Sash" + str(i) + k,
                    turn(
                        0.107 * sin(a) + 0.091 * wind, 0.134 * drift + 0.152 * cos(a), 0.142 * d * sin(a)
                    ),
                )
        knee = p.rot["Hips"].inverted() @ (p.loc["Calf" + k] - p.loc["Hips"])
        lift = -atan2(max(0.0, knee.z - 0.066), 0.19 - knee.y)
        front = min(front, lift)
        p.put("Fold" + k, turn(lift, d * 0.046 + 0.079 * sway(1), d * (0.056 + 0.153 * step)))
        p.put(
            "Hem1" + k,
            turn(
                0.086 + 0.385 * wind,
                d * 0.071 + 0.135 * sway(2),
                d * (0.047 + 0.238 * step + 0.073 * hover),
            ),
        )
        p.put(
            "Hem2" + k,
            turn(0.134 * wind + 0.047 * sin(phase + d), 0.156 * sway(3), d * (0.06 + 0.06 * step)),
        )
        p.put(
            "Hem3" + k,
            turn(
                0.112 * sin(phase + d - 0.781) + 0.124 * wind,
                0.136 * sway(4),
                d * 0.069 * sin(phase + 0.82),
            ),
        )
    p.put("Train1", turn(0.093 + 0.932 * wind, 0.047 * sway(1), 0.112 * wave + 0.235 * sway(2)))
    p.put(
        "Train2",
        turn(0.086 * wave + 0.081 * wind, 0.073 * sway(2), 0.063 * sin(phase - 0.641) + 0.127 * sway(3)),
    )
    p.put("Train3", turn(0.084 * sin(phase - 1.4), 0.058 * sway(3), 0.137 * sin(phase - 1.28)))
    p.put(
        "Apron1",
        turn(min(-0.21 - 0.357 * step, front - 0.132), 0.054 * wave, 0.094 * wave + 0.134 * sway(2)),
    )
    p.put("Apron2", turn(0.1 + 0.046 * cos(phase), 0, 0.081 * sin(phase - 0.81)))
    p.put("Apron3", turn(0.047 * sin(phase - 1.2), 0, 0.023 * wave))


def choreograph(actor):
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 0
    scene.frame_end = max(FRAMES)
    actor.animation_data_create()
    for name, frames in zip(SEQUENCES, FRAMES, strict=True):
        clip = bpy.data.actions.new("Forms_" + name)
        clip.use_fake_user = True
        actor.animation_data.action = clip
        previous = {}
        for f in range(frames + 1):
            posture(actor, name, f / frames).key(actor, f, previous)
        for channel in clip.fcurves:
            for point in channel.keyframe_points:
                point.interpolation = "LINEAR"
    actor.animation_data.action = bpy.data.actions["Forms_Cut"]
    scene.frame_set(0)
