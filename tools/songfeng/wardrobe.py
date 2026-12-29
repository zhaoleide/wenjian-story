"""Blender 4.3. Build interchangeable regalia against the original 57 named joints.
The base model is left intact. Godot binds these meshes onto the active skeleton.
"""

import sys
from math import pi, sin, cos, tau
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/jianxian"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from ceremony import choreograph
import bpy
from weave import Workshop, SIDES, mix, colors, clamp, chain, shade, curve, samples
from rig import GRIP, skeleton
from pack import pack

OUT = ROOT / "output/songfeng"
GOLD, HONEY, PEARL, IVORY = 0xD88A30, 0xFFCC72, 0xFFFFDE, 0xFFF0CB
INK = 0x15162A
GRADES = [
    (0x085838, 0x31CA8B, 0xB7FFCD),
    (0x152F73, 0x2F9BED, 0xC1EEFF),
    (0x431769, 0xAD65F2, 0xF2D0FF),
    (0x933C0E, 0xFFA62A, 0xFFF3AE),
    (0x73111D, 0xF33542, 0xFFF3BD),
]
REALMS = [
    (0x0D555A, 0xA7DED4),
    (0x064967, 0x66EBE6),
    (0x870B23, 0xFF554A),
    (0x4B327B, 0xDBB5FF),
    (0x33273C, 0xFFF3AC),
]


def feather(part, base, end, width, a, b, bone, curl=0.02, arch=0.0, stripe=True):
    # Two folded vanes share their rachis. The small ridge catches the key light.
    def position(u, t):
        x, y, z = (mix(l, r, t) for l, r in zip(base, end))
        h = sin(pi * t)
        w = width * (max(0.0, h) ** 0.749) * (0.67 + 0.61 * t) + 0.00018
        dx, dy = end[0] - base[0], end[1] - base[1]
        scale = max(0.0001, (dx * dx + dy * dy) ** 0.5)
        side = 2 * u - 1
        r = w * side + curl * h
        return (x + dy / scale * r, y - dx / scale * r, z + arch * h + w * 0.46 * (1 - abs(side)))

    def plume(u, t):
        col = colors(a, b, 0.15 + 0.76 * t)
        if u == 0.5 or u in (0.0, 1.0):
            col = colors(col, IVORY, 0.39 if u != 0.5 else 0.69)
        return (position(u, t), shade(col, 1.07 if u > 0.5 else 0.892), bone)

    part.grid(6, 8, plume)
    if stripe:
        part.strand(
            [(*position(0.5, k / 7), mix(0.004, 0.00048, k / 7)) for k in range(8)], HONEY, bone, 4
        )


def bead(p, at, rad, color, bind):
    p.bead(at, (rad, rad, rad), color, bind, 8, 4)


def stone(p, at, scale, color, bind):
    x, y, z = at
    p.strand(
        [
            (x, y + 0.059 * scale, z, 0.0003),
            (x, y + 0.002 * scale, z, 0.029 * scale),
            (x, y - 0.036 * scale, z, 0.022 * scale),
            (x, y - 0.056 * scale, z, 0.0004),
        ],
        lambda u, v: colors(color, PEARL, 0.23 + 0.26 * cos(u * tau) + v * 0.31),
        bind,
        7,
        1,
        0.64,
    )


def sword(p, tier):
    shade0, jewel, light = GRADES[tier]

    def place(x, y, z):
        return GRIP[0] + x, GRIP[1] + y, GRIP[2] + z

    def bar(path, tone, n=7, d=0.73, steps=2):
        p.strand([(*place(x, y, z), w) for x, y, z, w in path], tone, "Blade", n, steps, d)

    def line(path, width, c):
        p.line([place(*pt) for pt in path], width, c, "Blade", 5, 2)

    def gem(x, y, z, r, c):
        bead(p, place(x, y, z), r, c, "Blade")

    bar([(0, 0, -0.23, 0.009), (0, 0, -0.172, 0.033), (0, 0, 0.186, 0.028)], shade0, 10, 0.944, 1)
    for j in range(10):
        z = -0.156 + j * 0.031
        bar([(0, 0, z, 0.03), (0, 0, z + 0.008, 0.03)], HONEY if j % 3 == 0 else jewel, 9, 0.941, 1)
    bar([(0, 0, -0.252, 0.001), (0, 0, -0.21, 0.066), (0, 0, -0.157, 0.029)], GOLD, 8, 0.76)
    length = [1.57, 1.651, 1.63, 1.694, 1.74][tier]

    def reach(t):
        r = [0.052, 0.058, 0.061, 0.073, 0.081][tier]
        return r * (0.77 + 0.23 * cos(pi * min(1.0, t * 1.52))) * min(1, 6.5 * (1.0 - t)) + 0.00007

    def steel(x, cross, t):
        profile = 1.0 - abs(x)
        return place(
            x * reach(t),
            cross * (0.015 + 0.007 * tier / 4) * profile * (1.0 - 0.68 * t),
            mix(0.21, length, t),
        )

    for k in [-1, 1]:

        def sheet(u, v):
            x = 2 * u - 1
            edge = abs(x)
            col = colors(shade0, light, (0.11 + 0.57 * edge + 0.243 * v) * (0.7 if x * k < 0 else 1))
            if edge > 0.969:
                col = PEARL
            if edge < 0.04:
                col = light if tier != 3 else HONEY
            return steel(x, k, v), col, "Blade"

        p.grid(10, 20, sheet, flip=k < 0)
        gem(0, k * 0.046, 0.204, 0.042, jewel)
        gem(0, k * 0.043, -0.201, 0.022, jewel)
        for d in (-1, 1):
            line(
                [
                    (d * 0.005, k * 0.026, 0.23),
                    (d * 0.036, k * 0.018, 0.372),
                    (d * 0.014, k * 0.018, 0.481),
                    (0, k * 0.019, 0.591),
                ],
                0.0047,
                HONEY,
            )
            if tier >= 2:
                line(
                    [(d * 0.014, k * 0.021, 0.53), (d * 0.034, k * 0.015, 0.612), (0, k * 0.012, 0.862)],
                    0.0027,
                    PEARL,
                )
        if tier >= 1:
            # Broken filaments float alongside the fuller.
            for v0, v1 in [(0.192, 0.385), (0.428, 0.737)]:
                d = k
                size = 0.014 if tier == 4 else 0.007
                offset = 0.089 + 0.009 * tier
                bar(
                    [
                        (d * 0.047, 0, mix(0.21, length, v0), 0.0004),
                        (d * offset, 0, mix(0.21, length, v0 * 0.62 + v1 * 0.38), size),
                        (d * 0.029, 0, mix(0.21, length, v1), 0.0003),
                    ],
                    light,
                    5,
                    0.49,
                    3,
                )
    bar(
        [(0, 0, 0.097, 0.011), (0, 0, 0.179, 0.094), (0, 0, 0.242, 0.066), (0, 0, 0.343, 0.001)],
        GOLD,
        10,
        0.551,
    )
    for d in (-1, 1):

        def guard(path, tone, depth=0.69):
            bar([(d * x, 0, z, w) for x, z, w in path], tone, 8, depth, 3)

        if tier == 0:
            guard([(0.0, 0.149, 0.036), (0.118, 0.244, 0.027), (0.2, 0.326, 0.001)], HONEY)
            guard([(0.016, 0.175, 0.009), (0.141, 0.153, 0.036), (0.173, 0.056, 0.0)], jewel)
        elif tier == 1:
            guard(
                [
                    (0.02, 0.161, 0.044),
                    (0.158, 0.134, 0.027),
                    (0.234, 0.242, 0.018),
                    (0.198, 0.315, 0.0),
                ],
                HONEY,
            )
            guard([(0.054, 0.205, 0.013), (0.105, 0.269, 0.039), (0.143, 0.361, 0.001)], light)
            gem(0.177 * d, 0, 0.191, 0.042, jewel)
        elif tier == 2:
            for j in range(3):
                guard(
                    [
                        (0.026, 0.176, 0.036),
                        (0.117 + j * 0.023, 0.229 - j * 0.057, 0.034),
                        (0.175 + j * 0.035, 0.389 - j * 0.149, 0.0),
                    ],
                    light if j == 1 else jewel,
                )
            guard(
                [(0.0, 0.173, 0.041), (0.128, 0.112, 0.02), (0.237, 0.159, 0.013), (0.264, 0.276, 0.0)],
                HONEY,
            )
        elif tier == 3:
            guard(
                [
                    (0.031, 0.229, 0.031),
                    (0.131, 0.149, 0.055),
                    (0.207, 0.15, 0.023),
                    (0.299, 0.023, 0.001),
                ],
                GOLD,
            )
            guard(
                [
                    (0.027, 0.126, 0.029),
                    (0.18, 0.211, 0.017),
                    (0.231, 0.293, 0.021),
                    (0.189, 0.388, 0.001),
                ],
                HONEY,
            )
            guard([(0.079, 0.207, 0.013), (0.129, 0.274, 0.04), (0.086, 0.487, 0.0)], light)
            gem(0.156 * d, 0, 0.184, 0.041, jewel)
        else:
            for j in range(5):
                x = 0.144 + j * 0.043
                guard(
                    [
                        (0.01, 0.186, 0.019),
                        (0.052 + x * 0.371, 0.172 + j * 0.027, 0.035),
                        (x, 0.526 - j * 0.093, 0.0),
                    ],
                    HONEY if j % 2 == 0 else jewel,
                )
            guard(
                [
                    (0.039, 0.165, 0.035),
                    (0.19, 0.109, 0.024),
                    (0.247, 0.035, 0.019),
                    (0.311, 0.101, 0.0),
                ],
                light,
            )
            guard(
                [
                    (0.04, 0.267, 0.019),
                    (0.131, 0.332, 0.013),
                    (0.147, 0.446, 0.017),
                    (0.101, 0.621, 0.0),
                ],
                GOLD,
            )
        gem(0.071 * d, 0.022, 0.184, 0.017, light)
    bar([(0, 0, -0.26, 0.006), (-0.027, 0, -0.327, 0.014), (0.003, 0, -0.413, 0.007)], HONEY, 6)
    for j in (-1, 1):
        bar(
            [
                (0, 0, -0.372, 0.008),
                (0.021 * j, 0, -0.478, 0.019),
                (0.069 * j, 0.023, -0.73 - 0.034 * tier, 0.0004),
            ],
            jewel,
            6,
            0.39,
        )
    gem(0, 0, -0.367, 0.029, light)


def ring(p, tier):
    dark, c, light = GRADES[tier]
    # The ring projects a tracer at each wrist so even a distant player
    # can identify a change made in the equipment panel.
    for d, k in SIDES:
        link = "Forearm" + k
        for j in range(2):
            y = 1.143 + j * 0.079
            x = d * (0.363 - j * 0.018)
            r = 0.052 + j * 0.018 + 0.003 * tier
            z = 0.051 - j * 0.015
            pts = [
                (x + r * cos(a), y + d * 0.251 * r * cos(a), z + r * sin(a))
                for a in (i * tau / 22 for i in range(23))
            ]
            p.line(pts, 0.006 if j == 0 else 0.009, HONEY if j == 0 else c, link)
            if j == 0:
                bead(p, (x + d * r, y, z), 0.023, c, link)
        for i in range(tier + 1):
            v = i * 0.029
            feather(
                p,
                (d * 0.41, 1.133, 0.028 - v),
                (d * (0.449 + 0.016 * tier), 1.29 + v * 0.75, -0.031 - v),
                0.027,
                dark,
                light,
                link,
                0.013 * d,
            )
        for side in (1, -1):
            q = (d * 0.421, 1.19, 0.024 + side * 0.043)
            bead(p, q, 0.012, light, link)
        # Small finger setting.
        bead(p, (d * 0.406, 1.012, 0.071), 0.0126, light, "Hand" + k)


def sashbind(k, v):
    return chain(v, (0.0, "Hips"), (0.194, "Sash1" + k), (0.476, "Sash2" + k), (0.857, "Sash3" + k))


def streamer(p, k, d, fn, a, b, embroidery=True):
    def fabric(u, v):
        position = fn(u, v)
        tone = colors(a, b, 0.065 + 0.754 * v**1.43 + 0.102 * sin(u * 12 + v * 4))
        if u < 0.026 or u > 0.976:
            tone = HONEY
        return position, tone, sashbind(k, v)

    p.grid(9, 23, fabric, flip=d < 0)
    if embroidery:
        for u in [0.059, 0.906]:
            p.line([fn(u, i / 23) for i in range(24)], 0.00246, HONEY, lambda t: sashbind(k, t), 4)
        for n in range(3):
            p.line(
                [fn(0.5 + 0.325 * sin(pi * t / 8), 0.66 + 0.071 * n + 0.048 * t / 8) for t in range(9)],
                0.0029,
                IVORY,
                lambda t: sashbind(k, 0.66 + 0.071 * n + 0.048 * t),
                4,
            )


def jade(p, tier):
    dark, c, light = GRADES[tier]
    for d, k in SIDES:
        for j in range(1 + tier // 2):

            def hem(u, v):
                z = -0.057 - (0.431 + 0.381 * j) * v + 0.13 * sin(4 * v)
                w = 0.064 + 0.036 * sin(pi * v)
                x = (
                    0.154
                    + 0.28 * v
                    + 0.067 * tier * v
                    + 0.171 * j * v
                    + 0.099 * sin(v * 5 + 0.9 * j) * v
                )
                h = 1.408 - (0.969 - 0.177 * j) * v
                return (d * (x + w * (u - 0.5)), h + 0.042 * (u - 0.5) * v, z + 0.051 * (u - 0.5))

            streamer(p, k, d, hem, dark, c, j == 0)
            stone(p, hem(0.5, 1.0), 0.746, light, "Sash3" + k)
        for j in range(tier + 1):
            x = 0.147 + j * 0.008
            y = 1.387 - 0.024 * j
            thread = [
                (d * x * cos(t), y - 0.085 * sin(t), (0.134 + 0.012 * j) * sin(t))
                for t in (pi * i / 17 for i in range(19))
            ]
            p.line(thread, 0.0032, HONEY, "Hips", 4)
            bead(p, thread[6], 0.009, light, "Hips")
    stone(p, (0, 1.311, 0.185), 0.863, c, "Hips")
    for i in range(5 + tier):
        a = tau * i / (5 + tier)
        bead(p, (0.042 * cos(a), 1.366 + 0.038 * sin(a), 0.172), 0.009, HONEY, "Hips")


def brocade(p, tier, d, k):
    """A short storm cape, a crescent veil, crane fans and split firebird tails.
    Hang the free ends off the sash chain so they trail the sword arm in a dash.
    """
    dark, c, light = GRADES[tier]

    def fastening(v):
        return chain(
            v, (0.0, "Chest"), (0.261, "Spine"), (0.431, "Hips"), (0.65, "Sash1" + k), (1.0, "Sash2" + k)
        )

    def cape(u, v):
        w = u - 0.5
        x = 0.189 + 0.172 * v + 0.032 * sin(v * pi)
        z = -0.137 - v * (0.214 + 0.081 * tier) - 0.096 * v * v
        width = 0.161 + 0.166 * sin(v * pi * 0.71)
        depth = 1.047 - 0.207 * abs(w)
        if tier == 1:
            depth = 0.75 - 0.226 * u + 0.052 * sin(pi * 3 * u)
        if tier == 2:
            x += 0.169 * sin(4.233 * v)
            depth += 0.19 * u
        if tier == 3:
            x += 0.199 * v
            depth -= 0.218 * u + 0.378 * v * v
            width *= 1 - 0.89 * v
        if tier == 4:
            x += 0.286 * sin(3.161 * v + 0.3) * v + 0.097 * v
            depth += 0.403 * (1 - u) + 0.133 * sin(5 * pi * u)
        wind = 0.041 * sin(v * 7.0 + u * 2.0) * v
        return (
            d * (x + w * width + wind),
            1.816 - depth * v,
            z + w * width * 0.481 + 0.029 * cos(18.0 * u + v * 2.34) * v,
        )

    def weave(u, v):
        tone = colors(dark, c, 0.22 + 0.473 * v + 0.199 * sin(v * 6.0 + u * 15.0))
        if 0.88 < v < 0.976:
            tone = colors(tone, light, 0.387)
        if v >= 0.976 or u == 0.0 or u == 1.0:
            tone = HONEY
        return cape(u, v), tone, fastening(v)

    p.grid(16, 21, weave, flip=d < 0)
    for u in (0.04, 0.914):
        p.line([cape(u, j / 21) for j in range(22)], 0.0047, IVORY if tier == 2 else HONEY, fastening, 4)
    for j in range(3):
        p.line(
            [
                cape(0.104 + 0.8 * t / 21, 0.898 - 0.031 * j + 0.037 * cos(2 * pi * t / 21))
                for t in range(22)
            ],
            0.0031,
            HONEY if j != 1 else light,
            fastening(0.894 - 0.03 * j),
            4,
        )

    arm = "Arm" + k
    if tier == 2:
        # Two filigreed crescents, tips pointing down over the sleeves.
        for j in range(2):

            def arc(t):
                a = pi * (t * 0.98 + 0.12)
                return (
                    d * (0.297 + 0.224 * sin(a)),
                    1.692 + 0.153 * cos(a),
                    0.118 - 0.161 * j - 0.024 * t,
                )

            p.strand(
                [(*arc(i / 21), 0.001 + 0.027 * sin(pi * i / 21)) for i in range(22)],
                HONEY if j else c,
                arm,
                8,
            )
            p.line([arc(i / 17) for i in range(18)], 0.005, IVORY, arm)
            stone(p, arc(0.85), 0.731, light, arm)
    if tier >= 3:
        # White crane pinions / triple vermilion flames.
        for j in range(4 if tier == 3 else 3):
            end = (
                (d * (0.653 - j * 0.037), 1.947 - j * 0.104, -0.136 + j * 0.054)
                if tier == 3
                else (d * (0.48 + 0.083 * j), 2.069 - 0.072 * j, -0.036 - 0.063 * j)
            )
            feather(
                p,
                (d * 0.244, 1.81, -0.039),
                end,
                0.053 if tier == 3 else 0.061,
                GOLD if tier == 3 else dark,
                IVORY if tier == 3 else c,
                arm,
                d * 0.094,
                -0.011,
            )
        for j in range(4):
            end = (
                (d * (0.591 + 0.071 * j), 0.527 + j * 0.159, -0.241 - 0.118 * j)
                if tier == 3
                else (d * (0.657 + 0.072 * j), 0.179 + 0.157 * j, -0.336 - 0.1 * j)
            )
            feather(
                p,
                (d * 0.196, 1.392, -0.104),
                end,
                0.077 if tier == 3 else 0.099,
                IVORY if tier == 3 else dark,
                GOLD if j % 2 else c,
                "Sash1" + k,
                d * (0.151 if tier == 3 else 0.194),
                -0.127,
            )
        for j in range(2):
            a = 0.401 + 0.073 * j
            loc = (d * a, 1.453 + 0.057 * j, -0.028)
            p.line([(d * 0.329, 1.812, 0.061), (d * a, 1.721, 0.036), loc], 0.0035, HONEY, arm, 4, 3)
            stone(p, loc, 0.916, c, arm)


def shawl(p, tier):
    dark, c, light = GRADES[tier]
    for d, k in SIDES:
        if tier:
            brocade(p, tier, d, k)
        # Raised embroidered yoke, with an articulated cap on the arm.
        arm = "Arm" + k
        anchor = (d * 0.226, 1.844, -0.008)
        for j in range(3 + tier):
            t = j / (2 + tier)
            target = (
                d * (0.316 + 0.041 * tier),
                1.748 - 0.071 * sin(t * pi) + tier * 0.026,
                0.166 - 0.389 * t,
            )
            feather(p, anchor, target, 0.038, dark, c, arm, 0.014, -0.031)
        for j in range(2 + tier // 2):
            feather(
                p,
                (d * 0.208, 1.841, -0.031 + j * 0.041),
                (d * (0.337 + 0.052 * tier), 1.846 + 0.017 * tier - 0.044 * j, -0.096 + j * 0.049),
                0.026,
                GOLD,
                light,
                arm,
                -d * 0.028,
            )
        stone(p, (d * 0.291, 1.77, 0.089), 0.649, light, arm)
        for i in range(2 + tier):
            a = 0.31 * i
            p.line(
                [
                    (d * 0.195, 1.791, 0.08),
                    (d * 0.255, 1.729 - 0.011 * i, 0.111),
                    (d * 0.34, 1.687 - 0.025 * i, 0.029 - a * 0.043),
                ],
                0.0027,
                HONEY,
                arm,
                5,
                3,
            )

        # Parted outer skirt. Fold lengths and colours vary by equipment family.
        def pattern(u, v):
            a = 0.46 + 1.958 * u + 0.237 * v
            y = 1.397 - (0.407 + 0.059 * tier + sin(pi * u) * 0.104 + 0.056 * sin(3 * pi * u)) * v
            r = 0.16 + 0.093 * clamp(4 * v) + (0.067 + 0.021 * tier) * v * v
            r += 0.014 * sin(a * 14.0 + v * 3) * v
            return d * r * sin(a), y, 0.841 * r * cos(a) - 0.021 * v

        def outer(u, v):
            ink = colors(dark, c, v * 0.799 + 0.109 * cos(28 * u + v))
            if u < 0.016 or u > 0.993 or v > 0.99:
                ink = HONEY
            return pattern(u, v), ink, chain(v, (0.0, "Hips"), (0.26, "Hem1" + k), (0.914, "Hem2" + k))

        p.grid(22, 14, outer, flip=d > 0)
        for v in [0.914, 0.991]:
            p.line([pattern(t / 22, v) for t in range(23)], 0.0036, HONEY, outer(0.5, v)[2], 4)


def headdress(p, r):
    dark, c = REALMS[r]
    # Phoenix, moon and sun combs share the same head pivot as the hair pins.
    for d, k in SIDES:
        for i in range(2 + r):
            u = i / (1 + r)
            y = 2.436 - (0.124 + 0.008 * r) * u
            x = 0.04 + u * (0.127 + 0.018 * r)
            if r == 2:
                y += 0.172 * u - 0.069
            elif r == 3:
                y -= 0.052 * sin(pi * u)
            elif r == 4:
                y += 0.052 + 0.048 * cos(u * tau * 2.5)
            tip = d * x, y, -0.051 + 0.067 * u
            feather(
                p,
                (d * 0.047, 2.241, -0.084),
                tip,
                0.035,
                dark if i % 2 else GOLD,
                c if i % 2 else IVORY,
                "Head",
                d * 0.024,
                0.02,
            )
            bead(p, tip, 0.006, HONEY, "Head")
        for j in range(1 if r == 1 else r):
            start = (d * (0.113 + j * 0.024), 2.286 - j * 0.013, -0.064)
            end = (start[0] + d * 0.022, start[1] - 0.168 - 0.035 * j, -0.091)
            p.line(
                [start, (start[0] + d * 0.024, (start[1] + end[1]) * 0.5, -0.068), end],
                0.0026,
                GOLD,
                "Head",
                4,
                3,
            )
            stone(p, end, 0.357, c, "Head")
    stone(p, (0, 2.359, -0.062), 0.707, c, "Head")


def mantle(p, r):
    dark, c = REALMS[r]
    for d, k in SIDES:

        def line(u, v):
            # Fold the woven edges towards a bent tip. The inlaid threads
            # call this same function so they cannot lag behind the cloth.
            tail = clamp((v - 0.61) / 0.39)
            width = 1.0 - 0.976 * tail**1.32
            u = 0.5 + (u - 0.5) * width
            wave = sin(v * 6.49 + u * 2.6 + r) * 0.052
            w = (0.099 + 0.17 * v - 0.085 * pow(v, 3)) * (u - 0.5)
            if r == 1:
                x = 0.151 + 0.318 * v + wave * v
                z = -0.102 - 0.541 * v - 0.116 * v * v + w * 0.52
                h = 1.419 - 1.041 * v + 0.173 * sin(u * pi) * v
            elif r == 2:
                x = 0.128 + 0.991 * v - 0.393 * v * v + wave * v
                z = -0.089 - 0.469 * v - 0.641 * v * v + w
                h = 1.418 - 1.298 * v + 0.491 * v * v + 0.292 * (u - 0.5) * v
            elif r == 3:
                x = 0.176 + 0.324 * v + 0.218 * sin(v * 4.77) ** 2
                z = -0.041 - 0.689 * v - 0.31 * v * v + w * 0.65
                h = 1.429 - 1.389 * v + 0.204 * v * v + 0.143 * (u - 0.5) * v
            else:
                x = 0.183 + 0.718 * v - 0.086 * sin(v * 5)
                z = -0.031 - 0.431 * v - 0.912 * v * v + w
                h = 1.408 - 1.257 * v + 0.277 * v * v + 0.356 * (u - 0.5) * v
            ripple = 0.017 * sin(v * 13.21 + u * 8.41 + r) * sin(v * pi)
            x += 0.114 * tail**2 - 0.135 * tail + ripple
            h += 0.118 * sin(tail * pi) * tail + ripple
            z += 0.057 * sin(pi * v * 2.13) - 0.089 * tail**2
            return d * (x + w), h, z

        streamer(p, k, d, line, dark, c)
        for side in [-1, 1]:

            def flourish(t):
                v = 0.51 + 0.426 * t
                return line(0.5 + side * (0.109 + 0.241 * sin(t * tau + 0.38) * sin(t * pi)), v)

            p.line(
                [flourish(i / 22) for i in range(23)],
                0.00282,
                IVORY,
                lambda t: sashbind(k, 0.51 + 0.426 * t),
                4,
            )
        stone(p, line(0.5, 0.788), 0.514, c, sashbind(k, 0.788))
        if r >= 2:

            def train(u, v):
                x, y, z = line(1 - u, v)
                return x + d * (0.099 * sin(pi * v) - 0.107 * v * v), y + 0.164 * v, z - 0.197 * v

            streamer(p, k, d, train, shade(dark, 0.81), IVORY, False)
        # Flowing plumage attached to the shoulder blades, not the hand bones.
        base = (0.131 * d, 1.733, -0.087)
        for i in range(5 if r != 3 else 4):
            t = i / 4.0
            if r == 1:
                tip = (d * (0.259 + 0.301 * t), 1.398 + 0.52 * t, -0.256 - 0.041 * i)
            if r == 2:
                tip = (d * (0.406 + 0.287 * t), 1.476 + 0.585 * t, -0.526 + 0.306 * t)
            if r == 3:
                tip = (d * (0.329 + 0.147 * t), 1.568 + 0.613 * t, -0.313 + 0.182 * t)
            if r == 4:
                tip = (d * (0.491 + 0.427 * t), 1.433 + 0.736 * t, -0.682 + 0.399 * t)
            feather(
                p,
                base,
                tip,
                0.05 + 0.024 * (1 - t),
                dark if i % 2 else GOLD,
                c if i % 2 else IVORY,
                "Chest",
                d * (0.077 if r != 4 else 0.136),
                -0.074,
            )
        for j in range(2):
            link = "Arm" + k
            x = d * (0.298 + j * 0.032)
            p.line(
                [
                    (d * 0.109, 1.822, 0.016),
                    (d * 0.15, 1.788, 0.114),
                    (d * 0.256, 1.799 - 0.017 * j, 0.132),
                    (x, 1.82, -0.074),
                ],
                0.0044,
                HONEY,
                link,
                6,
                4,
            )
        stone(p, (d * 0.216, 1.784, 0.144), 0.459, c, "Arm" + k)


def aureole(p, y, z, rad, a, b, tone, width=0.005, bind="Chest"):
    pts = [(rad * sin(t), y + rad * cos(t), z) for t in (mix(a, b, k / 46) for k in range(47))]
    p.line(pts, width, tone, bind, 5)


def ascension(p, r):
    headdress(p, r)
    mantle(p, r)
    dark, c = REALMS[r]
    # A different silhouette for each breakthrough, including the rear view.
    if r == 1:
        for d, k in SIDES:
            for j in range(3):
                feather(
                    p,
                    (d * 0.191, 1.486, -0.117),
                    (d * (0.453 + j * 0.061), 0.789 + 0.166 * j, -0.43 - j * 0.063),
                    0.061,
                    dark,
                    c,
                    "Sash1" + k,
                    0.076 * d,
                    -0.119,
                )
    if r == 2:
        # Paired, raised phoenix tail plumes.
        for d, k in SIDES:
            for i in range(4):
                tip = (d * (0.969 - 0.151 * i), 1.556 + 0.217 * i, -0.646 + 0.048 * i)
                feather(
                    p,
                    (d * 0.261, 1.461, -0.149),
                    tip,
                    0.055,
                    0xB4110D,
                    HONEY if i % 2 else 0xFF4928,
                    "Spine",
                    d * 0.076,
                    -0.233,
                )
                feather(p, (d * 0.278, 1.46, -0.212), tip, 0.032, GOLD, c, "Spine", d * 0.014, -0.233)
            stone(p, (d * 0.828, 1.755, -0.731), 0.71, c, "Spine")
    if r == 3:
        # A trailing lunar scarf. Its ends share the belt joints.
        for d, k in SIDES:
            path = [
                (0.104, 1.757, -0.099),
                (0.311, 2.218, -0.371),
                (0.646, 2.205, -0.547),
                (0.863, 1.883, -0.609),
                (0.749, 1.431, -0.353),
                (0.588, 1.289, -0.133),
                (0.758, 0.91, -0.314),
                (0.976, 0.741, -1.021),
            ]

            def scarf(u, t):
                x, y, z = curve(path, t)
                width = (u - 0.5) * (0.104 + 0.071 * t + 0.054 * sin(t * 11))
                a = t * 6.5
                pos = (d * (x + width * cos(a)), y + width * sin(a), z + width * 0.41)
                tone = colors(dark, c, 0.26 + 0.619 * sin(pi * u) + 0.13 * cos(26 * t))
                if u in [0.0, 1.0]:
                    tone = IVORY
                bind = chain(
                    t, (0.0, "Chest"), (0.62, "Spine"), (0.813, "Sash1" + k), (1.0, "Sash2" + k)
                )
                return pos, tone, bind

            p.grid(10, 41, scarf)
            for i in range(5):
                x, y, z = scarf(0.5, 0.204 + i * 0.1)[0]
                p.line([(x, y, z), (x, y - 0.105, z)], 0.0029, IVORY, "Chest", 4)
                stone(p, (x, y - 0.107, z), 0.601, c, "Chest")
        for rad in [0.464, 0.506]:
            aureole(p, 1.938, -0.412, rad, -2.568, 2.568, HONEY)
        stone(p, (0.0, 2.444, -0.412), 0.806, PEARL, "Chest")
    if r == 4:
        # The sun disk is an actual openwork bronze frame behind the shoulders.
        y, z = 1.927, -0.483
        for i, rad in enumerate([0.543, 0.576, 0.599, 0.721]):
            aureole(p, y, z, rad, -2.473, 2.473, HONEY if i % 2 else IVORY, 0.0059 if i < 3 else 0.0036)
        for j in range(-10, 11):
            a = pi * j / 12.49
            u, v = sin(a), cos(a)
            h = 0.912 if j % 3 == 0 else (0.813 if j % 3 == 1 else 0.764)
            feather(
                p,
                (u * 0.534, y + v * 0.534, z),
                (u * h, y + v * h, z - 0.061),
                0.037,
                GOLD,
                PEARL,
                "Chest",
                0.017 if j % 2 else -0.017,
                0.0,
                False,
            )
            bead(p, (u * 0.721, y + v * 0.721, z), 0.016, PEARL, "Chest")
            if j % 3 == 0:
                bead(p, (u * h, y + v * h, z - 0.061), 0.025, c, "Chest")
        for d, k in SIDES:
            for j in range(7):
                t = j / 6.0
                tip = (d * (0.657 + 0.521 * t), 0.496 + 1.44 * t, -0.798 - 0.336 * (1.0 - t))
                start = (d * 0.241, 1.626, -0.184)
                feather(
                    p, start, tip, 0.064, 0x633030, IVORY if j % 2 else HONEY, "Spine", d * 0.23, -0.084
                )
                feather(
                    p,
                    (d * 0.226, 1.581, -0.267),
                    (tip[0] * 0.81, tip[1] + 0.061, tip[2] - 0.116),
                    0.052,
                    GOLD,
                    PEARL,
                    "Spine",
                    d * 0.116,
                    -0.16,
                )


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = skeleton()
    garments = Workshop()
    for i in range(5):
        for name, create in [("Blade", sword), ("Ring", ring), ("Shawl", shawl), ("Jade", jade)]:
            create(garments[name + str(i)], i)
        if i:
            ascension(garments["Realm" + str(i)], i)
    for mesh in garments.values():
        print(mesh.name, len(mesh.coords))
        mesh.emit(armature)
    OUT.mkdir(parents=True, exist_ok=True)
    choreograph(armature)
    path = OUT / "Regalia.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(path),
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
    )
    pack(path)
    bpy.context.preferences.filepaths.save_version = 0
    # All parts exported. Show only one combination when opening Blender.
    for obj in bpy.data.objects:
        if obj.type == "MESH" and obj.name not in ("Shawl4", "Ring4", "Jade4", "Blade4", "Realm4"):
            obj.hide_set(True)
            obj.hide_render = True
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "Regalia.blend"), compress=True)
    print("Exported regalia", path.stat().st_size)


if __name__ == "__main__":
    main()
