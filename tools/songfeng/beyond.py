"""The last four ascensions. One rig, four cuts and four authored entrance actions.

The armhole, undershirt and boots are tailored on Yun's normal body pattern.
Everything outside the foundation layers has its own contour and bind weights.
"""

from pathlib import Path
import sys
from math import pi, tau, cos, sin, sqrt

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/songfeng"))
import bpy
from tailor import (
    OUT,
    SIDES,
    Cut,
    SILK,
    SECOND,
    LINING,
    PEARL,
    THREAD,
    STONE,
    BINDING,
    SOLE,
    skeleton,
    pack,
    seam,
    line,
    spot,
    chain_drop,
    flower,
    tunic,
    sleeves,
    boots,
    hem_bind,
    chain,
    curve,
    mix,
    clamp,
    rgba,
)
from motion import V, action, path, smooth, turn

# Daybreak, flame, moon crane, heavenly storm.
PALETTE = [
    (0x8BDBD0, 0x125369, 0xD8FFF7, 0xFFDA89, 0x45FFE0),
    (0xB61E37, 0x33142C, 0xF7874C, 0xFFBE63, 0xFC5451),
    (0xFFF2D2, 0x213347, 0x87A8A0, 0xEABD76, 0x57E3D0),
    (0x473984, 0x151437, 0xB9A1F8, 0xE0EDFF, 0x61D9FF),
]
RITES = ["Mist", "Ember", "Crane", "Ascension"]


def embroidery(p, fn, weights, shape, edges, r=0.00271, m=45, n=23):
    p.grid(m, n, lambda u, v: (fn(u, v), shape, weights(u, v), (u, v)))
    for axis, t in edges:
        seam(p, fn, weights, axis, t, THREAD, r, n if not axis else m)


def skirts(p, k):
    """The asymmetry of the front opening survives the change of stance."""
    for d, side in SIDES:
        for j in range(3):

            def depth(u):
                if k == 0:
                    # Scalloped waves climbing from the right ankle to the left hip.
                    return (
                        [1.17, 1.05, 0.74][j]
                        + 0.13 * u
                        + (0.026 + 0.035 * j) * sin(tau * (3 * u + 0.076 * d))
                        + 0.048 * d * sin(u * pi)
                    )
                if k == 1:
                    # Fitted short battle tunic with a swallowtail behind.
                    return (
                        [0.64, 0.503, 0.302][j]
                        + (0.457 + 0.035 * j) * u**2
                        + 0.061 * cos((6 - j) * pi * u)
                        + d * 0.136 * sin(pi * u)
                    )
                if k == 2:
                    # Broad court skirt with a separate folded overcoat.
                    return (
                        [1.253, 1.103, 0.812][j]
                        + [0.049, 0.161, 0.285][j] * u
                        + 0.033 * sin(pi * u * 12.0)
                        - 0.241 * j * (1 - u) ** 2
                    )
                return (
                    [1.018, 0.817, 0.593][j]
                    + [0.258, 0.348, 0.418][j] * u
                    + 0.081 * sin(pi * u * (5 + j) + 0.537 * d)
                    + 0.056 * sin(pi * u * 13)
                )

            def cloth(u, v):
                t = v * depth(u) / 1.32
                slit = (0.182, 0.97, 0.133, 0.545)[k] * v**1.89 + j * (0.116, 0.18, 0.082, 0.26)[k] * v
                a = slit + (pi + 0.013 - slit) * u
                if k in (0, 3):
                    a += d * 0.09 * (1 - u) ** 2 * v
                peak = abs(cos(a * 14 + v * 1.6)) if k == 2 else sin(a * 11 + v * 3.46)
                ripple = 1.0 + (0.012 + 0.054 * v) * peak + 0.021 * sin(23 * a - v * 5.3)
                pad = j * (0.011 + 0.049 * v) + (0.018 + 0.019 * j) * v * v
                flare = (0.244, 0.173, 0.354, 0.308)[k]
                rx = (0.137 + 0.083 * clamp(t * 5.46) + flare * t**1.7 + pad) * ripple
                rz = (0.12 + 0.052 * clamp(t * 6.4) + (0.171 + flare * 0.32) * t**1.682 + pad) * ripple
                return (
                    d * rx * sin(a),
                    1.422 - depth(u) * v + 0.011 * v * peak,
                    rz * cos(a) - (0.071 * j + 0.183) * t * t + 0.144 * (1.0 - u) ** 4 * v,
                )

            def weight(u, v):
                return hem_bind(side, u, depth(u) * v / 1.32)

            role = (
                (SECOND, LINING, SILK),
                (BINDING, SILK, SECOND),
                (LINING, SECOND, SILK),
                (SECOND, SILK, LINING),
            )[k][j]
            embroidery(p, cloth, weight, role, [(0, 0.0), (1, 1.0)], 0.0032, 64, 28)
            if j > 0:
                seam(p, cloth, weight, 1, 0.955, PEARL if j == 1 else THREAD, 0.00167, 62)
            if j == 2 and k in (0, 3):
                for a in range(7):
                    u = (a + 0.47) / 7.0
                    x, y, z = cloth(u, 1.0)
                    chain_drop(
                        p,
                        (x, y, z),
                        (x + 0.019 * d, y - 0.071 - 0.02 * cos(a * 2.43), z),
                        weight(u, 1.0),
                        5,
                        0.00494,
                    )

        # Front lapels and braided belt ends move with the apron.
        def apron(u, v):
            s = 2 * u - 1
            span = (0.123, 0.082, 0.108, 0.091)[k] * (1 + 0.28 * v)
            length = (0.826, 0.443, 1.173, 0.632)[k] - 0.078 * abs(s) ** 1.72 + 0.031 * cos(s * pi * 2)
            return (
                d * (0.074 + span * s * 0.64 + 0.111 * v * v) + 0.035 * sin(5 * v),
                1.415 - length * v,
                0.179 + 0.128 * v - 0.018 * s * s + 0.01 * d,
            )

        def weights(u, v):
            return chain(
                1.412 - apron(u, v)[1],
                (0.0, "Hips"),
                (0.35, "Apron1"),
                (0.685, "Apron2"),
                (1.12, "Apron3"),
            )

        embroidery(
            p, apron, weights, SECOND if k != 1 else SILK, [(0, 0.0), (0, 1.0), (1, 1.0)], 0.0026, 12, 24
        )
        end = apron(0.5, 1.0)
        spot(p, end, 0.013, STONE, weights(0.5, 1.0), 1.31)
        flower(p, (0.135 * d, 1.391, 0.115), 0.047, "Hips", 6 if k != 3 else 4, 0.13, k in (1, 3))
        chain_drop(p, (0.13 * d, 1.39, 0.142), (0.167 * d, 1.21, 0.204), "Hips", 8, 0.0062)


def leaf(p, start, tip, width, role, bone, turn=0.0, cup=0.019):
    # A pointed enamel plaque with a raised spine and wire on both sides.
    dx, dy, dz = (b - a for a, b in zip(start, tip))
    length = max(0.001, sqrt(dx * dx + dy * dy))
    ux, uy = dy / length, -dx / length

    def shape(u, v):
        h = max(0.002, sin(pi * v)) ** 0.731
        w = width * (2 * u - 1) * h
        curve = 0.02 * h * turn
        return (
            start[0] + dx * v + ux * (w + curve),
            start[1] + dy * v + uy * (w + curve),
            start[2] + dz * v + cup * h * (1.0 - abs(2 * u - 1)) + 0.011 * turn * h,
        )

    def bind(u, v):
        return bone

    embroidery(p, shape, bind, role, [(0, 0.0), (0, 1.0)], 0.00183, 6, 10)
    seam(p, shape, bind, 0, 0.5, THREAD, 0.00167, 9)


def stole(p, k):
    for d, side in SIDES:
        # A two-piece cloud collar. Separate wire edges keep the volume legible from behind.
        for j in range(2 if k in (2, 3) else 1):

            def form(u, v):
                a = pi * u
                reach = [0.213, 0.148, 0.276, 0.24][k] - 0.041 * j
                width = 0.089 + (0.215 + 0.017 * k + 0.021 * j) * sin(v * 1.651)
                depth = 0.072 + (0.112 + j * 0.015) * sin(v * 1.716)
                lobes = cos(a * (4 + k) + 0.17)
                h = 1.914 + j * 0.009 - reach * v * (0.88 + 0.091 * lobes + 0.071 * cos(2 * a))
                h += 0.036 * abs(sin(a)) * v + (0.053 if k != 2 else 0.011) * v * cos(a) ** 4
                return d * width * sin(a), h, depth * cos(a) - 0.007

            def pin(u, v):
                return chain(
                    abs(form(u, v)[0]),
                    (0.113, "Chest"),
                    (0.194, "Shoulder" + side),
                    (0.347, "Arm" + side),
                )

            tone = (SECOND, SECOND, LINING, SECOND)[k] if not j else SILK
            embroidery(p, form, pin, tone, [(1, 1.0), (1, 0.888)], 0.00298, 39, 13)
        # Shoulders carry enamel scales in the two close fitting cuts.
        for j in range([2, 4, 3, 4][k]):
            t = j * 0.042
            start = (d * (0.102 + t * 0.17), 1.879 - 0.026 * j, 0.101 - 0.025 * j)
            end = (d * (0.291 + t * 0.66), 1.841 - 0.041 * j + 0.025 * sin(k * 2.6), -0.021)
            leaf(
                p,
                start,
                end,
                0.031,
                [SILK, LINING, PEARL, LINING][k] if j % 2 == 0 else SECOND,
                "Shoulder" + side,
                1.37 * d,
                0.023,
            )
        for j in range(2):

            def bib(t):
                a = t * 1.29
                return (
                    d * (0.234 + 0.033 * j) * sin(a),
                    1.736 + 0.098 * t * t - 0.016 * j,
                    0.187 * cos(a) + 0.017,
                )

            line(p, bib, THREAD, "Chest", 0.00239, 21)
        # Trailing silk comes off the knot rather than rigidly following the torso.
        for j in range([2, 2, 1, 3][k]):

            def stream(u, v):
                length = [1.09, 0.945, 1.13, 1.023][k] - 0.137 * j
                twist = v * (6.439 + 0.84 * j) + j * 0.41
                width = (0.119 + 0.031 * j) * (0.688 + 0.43 * v) * (1.57 if k == 2 else 1.0)
                wave = cos(v * 8.0 + j * 1.78 + 0.381 * d)
                x = (
                    0.15
                    + ([0.486, 0.33, 0.455, 0.524][k] + 0.042 * j) * v
                    + 0.082 * sin(v * 6.0 + j * 1.26)
                )
                y = 1.406 - v * length - 0.165 * sin(v * 5.26 + j * 0.61) + 0.082 * wave * v
                z = -0.073 - (0.858 + 0.069 * j) * v + 0.037 * wave
                w = (u - 0.5) * width
                return d * (x + w * cos(twist)), y + w * 0.536 * sin(twist * 0.93), z + w * sin(twist)

            def knot(u, v):
                return chain(
                    v,
                    (0.0, "Hips"),
                    (0.29, "Sash1" + side),
                    (0.614, "Sash2" + side),
                    (0.974, "Sash3" + side),
                )

            embroidery(p, stream, knot, [LINING, SILK, SECOND][j], [(0, 0.0), (0, 1.0)], 0.00246, 9, 39)
            spot(p, stream(0.5, 1.0), 0.0173, STONE, knot(0.5, 1.0), 1.239)
    flower(p, (0, 1.785, 0.176), 0.053, "Chest", [7, 5, 8, 4][k], pi * 0.25, k == 1)
    chain_drop(p, (0, 1.764, 0.191), (0, 1.63, 0.198), "Chest", 7, 0.0055)


def headpiece(p, k):
    bone = "Head"

    def crown(t):
        a = (t - 0.5) * pi * 1.28
        return (0.136 * sin(a), 2.25 + 0.035 * cos(a) + 0.017 * abs(sin(3 * a)), 0.15 * cos(a) - 0.024)

    line(p, crown, THREAD, bone, 0.0086, 39, 7)
    for i in range(19):
        x, y, z = crown(i / 18.0)
        spot(p, (x, y + 0.011, z), 0.0068, PEARL, bone)
    for d, side in SIDES:
        chain_drop(p, (d * 0.118, 2.046, 0.056), (d * 0.124, 1.97, 0.056), "Pendant" + side, 6, 0.00343)
        spot(p, (d * 0.124, 1.954, 0.059), 0.00765, STONE, "Pendant" + side, 2.6)
        # Carved comb in a different profile for each title.
        if k == 0:
            # A cluster of white plum blossoms and a jade hairpin.
            y = 2.265 + 0.024 * d
            for j in range(3 if d > 0 else 1):
                flower(
                    p,
                    (d * (0.116 + 0.032 * j), y + 0.024 * j, 0.09 - j * 0.016),
                    0.044 - j * 0.006,
                    bone,
                    5,
                    j * 1.17,
                )
            line(
                p,
                lambda t: (d * (0.03 + 0.211 * t), 2.273 + 0.046 * t, 0.033 + 0.009 * t),
                THREAD,
                bone,
                0.00471,
                5,
            )
            for j in range(3):
                x = d * (0.16 + j * 0.027)
                chain_drop(
                    p, (x, 2.312, 0.037), (x + d * 0.006, 2.122 + 0.027 * j, 0.052), bone, 8, 0.0037
                )
        elif k == 1:
            for j in range(4):
                a = (d * 0.103, 2.23 + j * 0.009, 0.052)
                b = (d * (0.261 - 0.047 * j), 2.286 + 0.047 * j, 0.024 - 0.036 * j)
                leaf(p, a, b, 0.033, SILK if j % 2 else THREAD, bone, 0.79 * d, 0.014)
            flower(p, (0.121 * d, 2.24, 0.083), 0.041, bone, 5, 0.439, True)
            for j in range(2):
                x = d * (0.139 + 0.023 * j)
                chain_drop(
                    p, (x, 2.215, 0.065), (x + d * 0.019, 2.069 - 0.037 * j, 0.057), bone, 6, 0.0047
                )
        elif k == 2:
            # Jade court crown, rounded cloud rack, temple beads.
            for j in range(3):

                def ladder(t):
                    return (
                        d * (0.093 + 0.028 * j + 0.011 * sin(pi * t)),
                        2.264 + 0.183 * t - 0.034 * j,
                        -0.064 + 0.051 * t,
                    )

                line(p, ladder, THREAD, bone, 0.0052, 11)
                spot(p, ladder(1.0), 0.013, PEARL, bone)
                chain_drop(
                    p,
                    ladder(1.0),
                    (d * (0.134 + j * 0.021), 2.132 + j * 0.017, 0.037),
                    bone,
                    11,
                    0.00382,
                )
            flower(p, (0.109 * d, 2.291, 0.041), 0.057, bone, 7, 0.413, True)
            leaf(
                p,
                (d * 0.1, 2.262, 0.065),
                (d * 0.195, 2.404, 0.008),
                0.036,
                SILK,
                bone,
                -1.58 * d,
                0.013,
            )
        else:
            # Five nested points in silver wire. The hanging star is cantilevered
            # from each temple so that it stays clear of the long side locks.
            for j in range(4):
                end = (d * (0.235 - 0.034 * j), 2.329 + 0.043 * j, 0.017 * j - 0.063)
                leaf(
                    p,
                    (0.083 * d, 2.239, 0.051),
                    end,
                    0.023,
                    LINING if j % 2 else SECOND,
                    bone,
                    -1.03 * d,
                    0.031,
                )
                spot(p, end, 0.008, STONE, bone)
            for j in range(3):
                start = (d * (0.148 + j * 0.026), 2.292 + j * 0.01, 0.036)
                chain_drop(p, start, (start[0], 2.14 - 0.025 * j, 0.039), bone, 8, 0.00422)

        # Two tapered fabric ties, skinned down the same four joints as the hair.
        def streamer(u, v):
            turn = v * (5.14 + 0.14 * k)
            width = (u - 0.5) * (0.081 + 0.03 * sin(v * pi)) * (1 - 0.34 * v)
            t = v * (0.935 if k != 1 else 0.732)
            return (
                d * (0.101 + 0.21 * t + 0.064 * sin(7.4 * t) + width * cos(turn)),
                2.282 - 1.301 * t + 0.024 * sin(9 * t) - abs(u - 0.5) * 0.041,
                -0.137 - 0.523 * t - 0.123 * sin(pi * t) + width * sin(turn),
            )

        def pins(u, v):
            return chain(
                v,
                (0.0, bone),
                (0.19, "Ribbon1" + side),
                (0.45, "Ribbon2" + side),
                (0.72, "Ribbon3" + side),
                (1.0, "Ribbon4" + side),
            )

        embroidery(
            p, streamer, pins, [SILK, SILK, SECOND, LINING][k], [(0, 0.0), (0, 1.0)], 0.00194, 9, 29
        )
        spot(p, streamer(0.5, 1.0), 0.0114, STONE, pins(0.5, 1.0), 1.531)
    if k == 2:
        # Horizontal finial, as on a miniature jade bridge.
        line(
            p,
            lambda t: (0.38 * (t - 0.5), 2.41 + 0.033 * cos((t - 0.5) * tau), -0.006),
            THREAD,
            bone,
            0.0078,
            28,
        )
    if k == 3:
        leaf(p, (0.0, 2.263, 0.122), (0.0, 2.491, 0.025), 0.043, SECOND, bone, 0.0, 0.032)
    flower(
        p, (0.0, 2.283, 0.124), [0.036, 0.043, 0.049, 0.054][k], bone, [5, 6, 8, 4][k], 0.0, k in [1, 3]
    )
    chain_drop(p, (0.0, 2.26, 0.136), (0.0, 2.201, 0.142), bone, 5, 0.00351)


def train(p, k):
    for d, side in SIDES:
        if k in [0, 2]:
            # Open stole. The loop and return are distinct curves through space.
            def scarf(u, v):
                x, y, z = curve(
                    [
                        (0.137, 1.863, -0.044),
                        (0.311, 1.764, -0.037),
                        (0.408, 1.456, -0.108),
                        (0.522, 1.161, -0.134),
                        (0.734, 1.194, -0.501),
                        (0.786, 1.419, -0.691),
                        (0.661, 1.46, -0.814),
                        (0.644, 1.121, -0.874),
                        (0.727, 0.695, -1.019),
                        (0.845, 0.52, -1.2),
                    ],
                    v,
                )
                w = (u - 0.5) * (0.133 + 0.042 * v) * sin(0.33 + pi * v * 0.731)
                if k == 2:
                    x *= 0.793
                    y -= 0.248 * v
                    w *= 1.71
                return d * (x + w * cos(v * 9.6)), y + w * sin(v * 8.231), z + w * sin(v * 9.6)

            def root(u, v):
                return chain(
                    v,
                    (0.0, "Chest"),
                    (0.288, "Arm" + side),
                    (0.54, "Sash1" + side),
                    (0.799, "Sash2" + side),
                    (0.968, "Sash3" + side),
                )

            embroidery(p, scarf, root, LINING if k == 0 else SILK, [(0, 0.0), (0, 1.0)], 0.00281, 10, 44)
        if k in (1, 2, 3):
            # Split brocade cape. A centre pleat covers the back of the collar.
            for layer in range(2 if k == 3 else 1):

                def cut(u, v):
                    t = sin(u * pi)
                    length = (0.0, 0.893, 1.481, 1.396)[k] - 0.53 * layer
                    flare = (0.0, 0.328, 0.465, 0.421)[k] + 0.138 * layer
                    width = 0.184 + 0.063 * sin(v * pi * 0.53) + flare * v**1.216
                    x = (u * (1.0 - 0.25 * v) + 0.25 * v) * width + 0.024 * v * sin(6 * v + 1.074 * d)
                    y = (
                        1.878
                        - 0.067 * u
                        - v * (length - 0.429 * u**1.728 + 0.067 * sin(pi * (u * 4 - 0.273)))
                    )
                    z = (
                        -0.127
                        - 0.063 * sin(v * 7.0)
                        - 0.751 * v**1.233
                        - 0.124 * layer * v
                        - 0.046 * t
                        + 0.057 * u
                    )
                    z += 0.027 * sin(u * 27 + 2.17 * v) * (0.4 + v)
                    return d * x, y, z

                def pin(u, v):
                    z = 1.873 - cut(u, v)[1]
                    return chain(
                        z,
                        (0.0, "Chest"),
                        (0.308, "Spine"),
                        (0.501, "Hips"),
                        (0.79, "Train1"),
                        (1.11, "Train2"),
                        (1.48, "Train3"),
                    )

                role = LINING if layer else [SILK, SILK, SECOND, SECOND][k]
                embroidery(p, cut, pin, role, [(0, 0.0), (0, 1.0), (1, 1.0)], 0.0031, 25, 27)
                seam(p, cut, pin, 1, 0.94, THREAD, 0.0019, 34)
                for a in (0.15, 0.5, 0.89):
                    spot(p, cut(a, 1.0), 0.0121, STONE, pin(a, 1.0), 1.45)


def pattern(k):
    p = Cut("Beyond" + str(k + 5))
    tunic(p, [1, 3, 4, 5][k])
    sleeves(p, [1, 3, 4, 5][k], free_wrist=True)
    boots(p, [5, 3, 1, 4][k])
    skirts(p, k)
    stole(p, k)
    train(p, k)
    headpiece(p, k)
    return p


# Sword wrist, free wrist, sword azimuth and elevation. These are targets
# relative to the shoulders. Lifting the arm moves the elbow chain as well.
SHAPES = [
    ((-0.32, -0.087, 0.448), (0.569, -0.225, 0.195), (-0.901, -0.311)),
    ((-0.43, -0.329, 0.311), (-0.138, -0.08, 0.484), (-0.706, 0.481)),
    ((-0.209, -0.366, 0.393), (0.556, 0.168, 0.147), (-0.816, -0.472)),
    ((-0.23, -0.394, 0.462), (-0.191, 0.171, 0.487), (-0.997, 1.069)),
]
STEPS = 156


def gesture(arm, k, t):
    p = action(arm, "Idle", 0.126 + t * 0.713)
    lift = smooth((t - 0.094) / 0.252) * (1.0 - smooth((t - 0.59) / 0.34))
    unfold = smooth(t / 0.39) * (1.0 - smooth((t - 0.52) / 0.45))
    beat = sin(t * tau + 0.21 * k) * unfold
    gather = sin(pi * clamp(t / 0.28)) ** 2
    y = (0.173, 0.131, 0.218, 0.164)[k] * lift - 0.057 * gather + 0.062 * beat
    yaw = -0.302 + (0.413, -0.414, 0.621, -0.276)[k] * unfold - 0.235 * beat
    bend = 0.027 + 0.157 * gather - 0.116 * lift + (0.044 if k != 1 else 0.196) * beat
    tilt = 0.042 + 0.074 * beat
    p.offset += V((0.046 * beat, y, -0.026 * unfold))
    p.put("Hips", turn(0, yaw * 0.261, tilt * 0.28))
    p.put("Spine", turn(bend * 0.54, yaw * 0.304, tilt * 0.41))
    p.put("Chest", turn(bend * 0.46, yaw * 0.435, tilt * 0.31))
    p.put("Neck", turn(-0.446 * bend, -0.284 * yaw, -0.29 * tilt))
    p.put(
        "Head",
        turn(
            -0.437 * bend - 0.128 * unfold + 0.152 * gather, -0.491 * yaw + 0.084 * beat, -0.317 * tilt
        ),
    )
    for d, side in SIDES:
        foot = V((d * 0.086 + 0.018, 0.119 + y, 0.033 - d * 0.121))
        # One knee folds back. Grounded anticipation bends both knees instead of
        # sliding the feet through the terrace.
        foot += (
            V((d * 0.049, (0.151 if d > 0 else 0.011) + k * 0.003, (-0.13 if d > 0 else 0.066))) * lift
        )
        foot.y = max(0.119, foot.y)
        p.two("Thigh" + side, "Calf" + side, foot, V((d * 0.11, 0.033, 1.0)))
        p.put(
            "Foot" + side,
            turn((0.383 if d > 0 else 0.121) * lift, d * (0.381 if d > 0 else 0.079)),
            True,
        )
        p.put("Shoulder" + side, turn(0, -d * (0.092 + 0.109 * lift), d * (0.02 + 0.071 * unfold)))
        idle = V((-0.098, -0.579, 0.332) if d < 0 else (0.117, -0.677, -0.082))
        aim = V(SHAPES[k][0 if d < 0 else 1])
        guide = (-0.097, -0.314, 0.528) if d < 0 else (-0.149, -0.292, 0.446)
        settle = (-0.194, -0.436, 0.443) if d < 0 else (0.318, -0.367, 0.298)
        high = aim + V((0.037 * d, 0.058 if k != 1 else -0.072, -0.026))
        wrist = path(
            t, [(0.0, idle), (0.171, guide), (0.393, aim), (0.583, high), (0.79, settle), (1.0, idle)]
        )
        pole = V((d * 0.48, -0.562, -0.83))
        if d > 0 and k in (0, 2):
            pole = pole.lerp(V((0.044, -1.0, -0.364)), unfold)
        p.two("Arm" + side, "Forearm" + side, p.origin("Arm" + side) + wrist, pole)
        p.put(
            "Hand" + side,
            (
                turn(0.045, -0.186 - 0.291 * unfold, -0.158 - 0.12 * lift)
                if d > 0
                else turn(0.047, 0.031, 0.132)
            ),
        )
    az, el = SHAPES[k][2]
    s = path(
        t,
        [
            (0.0, (-0.718, -0.533, 0.0)),
            (0.175, (-0.632, -0.197, 0.0)),
            (0.407, (az, el, 0.0)),
            (0.578, (az + 0.182, el + 0.128, 0.0)),
            (0.825, (-0.738, -0.313, 0.0)),
            (1.0, (-0.718, -0.533, 0.0)),
        ],
    )
    blade = turn(0, s.x, 0) @ turn(-s.y, 0, 0.146 - 0.189 * yaw)
    # Tie the right hand to the weapon's roll instead of letting a yawing
    # wrist slide across the grip at the peak of the salute.
    p.put("HandR", p.rot["ForearmR"].slerp(blade, 0.59), True)
    p.put("Blade", blade, True)
    breeze = action(arm, "Fly", 0.089 * k + t)
    for name in p.local:
        if name.startswith(
            ("Ponytail", "Ribbon", "Tress", "Pendant", "Sash", "Hem", "Train", "Fold", "Apron")
        ):
            lag = 0.019 * int(next((c for c in name if c.isdigit()), "0"))
            billow = smooth((t - 0.067 - lag) / 0.264) * (1.0 - smooth((t - 0.551 - lag) / 0.344))
            p.local[name] = p.local[name].slerp(breeze.local[name], 0.819 * billow)
    return p


def choreograph(arm):
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 0
    scene.frame_end = STEPS
    arm.animation_data_create()
    for k, name in enumerate(RITES):
        clip = bpy.data.actions.new(name)
        clip.use_fake_user = True
        arm.animation_data.action = clip
        previous = {}
        for f in range(0, STEPS + 1, 3):
            gesture(arm, k, f / STEPS).key(arm, f, previous)
        for channel in clip.fcurves:
            for key in channel.keyframe_points:
                key.interpolation = "LINEAR"
    arm.animation_data.action = bpy.data.actions[RITES[-1]]
    scene.frame_set(0)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm = skeleton()
    cuts = [pattern(k) for k in range(4)]
    for p in cuts:
        print(p.name, len(p.faces), len(p.coords))
        p.emit(arm)
    choreograph(arm)
    OUT.mkdir(parents=True, exist_ok=True)
    dest = OUT / "Beyond.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(dest),
        export_format="GLB",
        export_yup=True,
        export_skins=True,
        export_vertex_color="MATERIAL",
        export_rest_position_armature=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=False,
        export_optimize_animation_size=True,
        export_anim_slide_to_zero=True,
        export_frame_range=False,
        export_cameras=False,
        export_lights=False,
        export_texcoords=True,
    )
    pack(dest)
    for k, p in enumerate(cuts):
        materials = dict(
            zip(
                [SILK, SECOND, LINING, THREAD, STONE, PEARL, BINDING, SOLE],
                [*PALETTE[k], 0xFFEFDA, 0x1F1C32, 0x111624],
            )
        )
        obj = bpy.data.objects[p.name]
        for point, raw in zip(obj.data.color_attributes["Paint"].data, p.colors):
            role = sum((255 << (16 - 8 * j)) for j, v in enumerate(raw[:3]) if v > 0.5)
            point.color_srgb = rgba(materials[role])
        obj.hide_set(k != 3)
        obj.hide_render = k != 3
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "Beyond.blend"), compress=True)


if __name__ == "__main__":
    build()
