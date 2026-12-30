"""Rebuild the nine regional sets. Each tier is cut as four skinned meshes.
The 57-bone armature is identical to that of the heroine and legacy regalia.
"""

import sys
from math import cos, pi, sin, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from wardrobe import (
    OUT,
    GOLD,
    HONEY,
    PEARL,
    IVORY,
    INK,
    GRADES,
    GRIP,
    bead,
    stone,
    feather,
    sashbind,
    Workshop,
    chain,
    SIDES,
    mix,
    clamp,
    shade,
    colors,
    pack,
    skeleton,
)
import bpy

# ground colour, enamel, glint, hem length, flare, and blade width in metres
STYLES = [
    (),
    (0x114642, 0x35AC83, 0xD1FFD5, 0.715, 0.351, 0.039),
    (0x87214A, 0xF8768A, 0xFFF5D7, 0.554, 0.424, 0.048),
    (0x18254D, 0xDA983A, 0xFFF3BC, 0.749, 0.362, 0.057),
    (0x681228, 0xF4421A, 0xFFD896, 0.639, 0.413, 0.073),
    (0x2A4878, 0x66BEF4, 0xEDFEFF, 0.811, 0.377, 0.051),
    (0x122B41, 0x19A7A2, 0x9EFFD2, 0.735, 0.409, 0.079),
    (0x3D215D, 0xAD64E4, 0xE2E9FF, 0.587, 0.366, 0.069),
    (0x18202A, 0x5188AD, 0xC0DAEF, 0.861, 0.353, 0.105),
    (0x114148, 0xD89B44, 0xEDFFCE, 0.713, 0.421, 0.071),
]


def hue(family, tier):
    ground, enamel, glint, *_ = STYLES[family]
    a, b, c = GRADES[tier]
    return colors(ground, a, 0.17), colors(enamel, b, 0.26), colors(glint, c, 0.23), b


def tracery(p, at, r, tone, bone, points=8, depth=1.0, tilt=0.0, width=0.0046):
    x, y, z = at
    path = []
    for j in range(points + 1):
        a = tilt + j * tau / points
        path.append((x + r * sin(a), y + r * cos(a) * depth, z))
    p.line(path, width, tone, bone, 5)


def blade(p, f, tier):
    ground, enamel, light, flame = hue(f, tier)
    bronze = HONEY if f not in (5, 7, 8) else 0xBBD6F2
    radius = STYLES[f][5] * (0.752 + 0.124 * tier)
    length = 1.387 + tier * 0.075 + 0.041 * (f % 3)

    def at(x, y, z):
        return (GRIP[0] + x, GRIP[1] + y, GRIP[2] + z)

    def spline(points, tone, depth=0.843, n=8):
        p.strand([(*at(x, y, z), r) for x, y, z, r in points], tone, "Blade", n, 3, depth)

    # Grip wrapped with alternating wire and dyed leather.
    spline(
        [
            (0, 0, -0.28, 0.002),
            (0, 0, -0.203, 0.044),
            (0, 0, -0.157, 0.031),
            (0, 0, 0.107, 0.024),
            (0, 0, 0.212, 0.042),
        ],
        ground,
    )
    for j in range(9):
        z = -0.139 + j * 0.032
        spline([(0, 0, z, 0.031), (0, 0, z + 0.009, 0.032)], flame if j % 3 else bronze)
    bead(p, at(0, 0, -0.211), 0.053, bronze, "Blade")

    def width(t):
        profile = [
            0,
            1.0 - 0.42 * t,
            1.0 + 0.19 * sin(3 * pi * t),
            1.13 - 0.46 * t,
            0.85 + 0.227 * sin(4 * pi * t),
            1.0 - 0.151 * sin(2 * pi * t),
            1.037 + 0.34 * sin(3 * pi * t),
            0.936 + 0.229 * cos(8 * pi * t),
            1.0 - 0.201 * t,
            1.073 + 0.186 * cos(6 * pi * t),
        ][f]
        tip = clamp((1.0 - t) * [0, 4.1, 5.4, 7.1, 4.37, 5.81, 6.4, 5.1, 10.6, 4.53][f])
        return 0.00023 + radius * profile * tip

    def position(u, v, side, extra=0.0):
        k = 2 * u - 1
        drift = [0, 0.045, 0.031, 0.0, 0.057, 0.0, -0.066, 0.017, 0.0, 0.036][f]
        curl = drift * sin(pi * v) * (1 if f not in (4, 7, 9) else cos(pi * v * 2))
        bevel = (1.0 - abs(k)) ** 0.682 * (0.017 + 0.0019 * tier) * clamp((1.0 - v) * 6.0)
        return at(k * width(v) + curl, side * (bevel + extra), mix(0.178, length, v))

    for d in (-1, 1):

        def facet(u, v):
            a = abs(u - 0.5) * 2
            c = colors(ground, light, 0.156 + 0.31 * v + 0.207 * a + 0.19 * ((u - 0.5) * d > 0))
            if a > 0.88:
                c = PEARL
            if a < 0.011:
                c = light
            if 0.409 < a < 0.512:
                c = enamel
            return position(u, v, d), c, "Blade"

        p.grid(12, 26, facet, flip=d < 0)
        for s in (-1, 1):
            # Branching gold inlay follows the blade even on the curved profiles.
            pts = []
            for j in range(17):
                t = j / 16
                u = 0.5 + s * (0.066 + 0.137 * sin(t * pi) ** 2 + 0.043 * sin(t * tau * (f % 4 + 1)))
                pts.append(position(u, 0.047 + t * 0.73, d, 0.0021))
            p.line(pts, 0.0028, bronze, "Blade", 4)
        bead(p, at(0, d * 0.052, 0.184), 0.049, flame, "Blade")
        bead(p, at(0, d * 0.046, -0.211), 0.022, flame, "Blade")
        for j in range(2 + tier):
            z = j * 0.072 + 0.362
            p.line(
                [at(d * 0.019, 0.0, z), at(d * 0.011, 0.034, z + 0.026), at(d * 0.001, 0.0, z + 0.051)],
                0.003,
                light,
                "Blade",
                4,
                2,
            )

        # The negative spaces of the guards stay legible from the third-person view.
        def guard(pts, tone, ratio=0.64):
            spline([(d * x, 0, z, w) for x, z, w in pts], tone, ratio)

        if f == 1:
            for j in range(3):
                guard(
                    [
                        (0.002, 0.17, 0.014),
                        (0.091, 0.215 - 0.035 * j, 0.033),
                        (0.186 + 0.013 * j, 0.428 - 0.151 * j, 0.001),
                    ],
                    bronze if j == 1 else enamel,
                )
        if f == 2:
            for j in range(4):
                guard(
                    [
                        (0.01, 0.171, 0.023),
                        (0.136, 0.222 - 0.035 * j, 0.03),
                        (0.224 - 0.034 * j, 0.281 - 0.104 * j, 0.003),
                    ],
                    light if j % 2 else enamel,
                )
                bead(p, at(d * (0.224 - 0.034 * j), 0, 0.281 - 0.104 * j), 0.014, flame, "Blade")
        if f in (3, 5):
            for j in range(2):
                radius0 = 0.138 + 0.032 * j
                p.line(
                    [
                        at(
                            d * radius0 * sin(k * pi / 17),
                            0.0,
                            0.188 + cos(k * pi / 17) * (radius0 * 0.69),
                        )
                        for k in range(18)
                    ],
                    0.011 if j == 1 else 0.006,
                    bronze,
                    "Blade",
                    5,
                )
            for j in range(4 if f == 5 else 2):
                guard(
                    [
                        (0.014, 0.164, 0.036),
                        (0.172, 0.193 - 0.031 * j, 0.027),
                        (0.292 - 0.023 * j, 0.419 - 0.142 * j, 0.001),
                    ],
                    enamel if j % 2 else light,
                )
        if f in (4, 9):
            for j in range(3):
                guard(
                    [
                        (0.011, 0.129, 0.023),
                        (0.133, 0.22, 0.056 - j * 0.014),
                        (0.179 + 0.032 * j, 0.298 - 0.119 * j, 0.043 - j * 0.011),
                        (0.124 + j * 0.046, 0.475 - 0.156 * j, 0.001),
                    ],
                    [bronze, enamel, light][j],
                    0.511,
                )
            if f == 9:
                for j in range(6):
                    z = 0.298 + 0.123 * j
                    guard(
                        [
                            (0.028, z, 0.021),
                            (0.11 + 0.015 * sin(j), z + 0.064, 0.031),
                            (0.03, z + 0.13, 0.003),
                        ],
                        bronze if j % 2 else enamel,
                    )
        if f == 6:
            guard(
                [
                    (0.0, 0.16, 0.023),
                    (0.157, 0.113, 0.032),
                    (0.274, 0.168, 0.036),
                    (0.289, 0.327, 0.027),
                    (0.132, 0.451, 0.001),
                ],
                bronze,
            )
            guard(
                [
                    (0.0, 0.15, 0.032),
                    (0.151, 0.154, 0.027),
                    (0.237, 0.212, 0.021),
                    (0.172, 0.347, 0.001),
                ],
                enamel,
            )
            bead(p, at(d * 0.166, 0.0, 0.229), 0.051, flame, "Blade")
        if f in (7, 8):
            guard(
                [
                    (0.02, 0.267, 0.031),
                    (0.116, 0.221, 0.051),
                    (0.149, 0.162, 0.038),
                    (0.283, 0.134, 0.018),
                    (0.337, 0.222, 0.001),
                ],
                bronze,
            )
            for j in range(3):
                z = 0.269 + 0.131 * j
                guard(
                    [(0.01, z, 0.011), (0.071, z + 0.04, 0.031), (0.155 - j * 0.021, z + 0.17, 0.001)],
                    enamel if j == 1 else light,
                )
        for j in range(tier // 2):
            z = 0.54 + 0.36 * j
            guard(
                [
                    (0.03, z, 0.001),
                    (0.112, z + 0.11, 0.017),
                    (0.118 + 0.031 * j, z + 0.24, 0.013),
                    (0.061, z + 0.42, 0.001),
                ],
                flame if j == 0 else light,
            )
    spline(
        [(0, 0, 0.071, 0.016), (0, 0, 0.171, 0.104), (0, 0, 0.27, 0.073), (0, 0, 0.376, 0.001)],
        bronze,
        0.491,
    )


def ring(p, f, tier):
    ground, enamel, light, flame = hue(f, tier)
    for d, k in SIDES:
        bone = "Forearm" + k
        for j in range(3):
            x = d * (0.365 - 0.014 * j)
            y = 1.143 + j * 0.053
            z = 0.046 - j * 0.018
            r = 0.057 + 0.011 * j + 0.002 * tier
            pts = [
                (x + r * cos(a), y + d * 0.236 * r * cos(a), z + r * sin(a))
                for a in (i * tau / 19 for i in range(20))
            ]
            p.line(pts, 0.008 if j != 1 else 0.018, HONEY if j != 1 else enamel, bone, 6)
        at = (0.423 * d, 1.184, 0.087)
        tracery(p, at, 0.073, light, bone, 4 + f % 5, 1.072, f * 0.19)
        stone(p, at, 1.0, flame, bone)
        bead(p, (d * 0.406, 1.012, 0.071), 0.014, flame, "Hand" + k)
        for j in range(2 + tier):
            t = j / (1 + tier)
            a = (0.402 * d, 1.147, 0.078 - 0.107 * t)
            b = (
                (0.449 + 0.062 * sin(t * 3.14) + 0.011 * tier) * d,
                1.318 + 0.073 * t + 0.039 * sin(f * 0.886),
                0.067 - 0.177 * t - 0.014 * f,
            )
            feather(
                p,
                a,
                b,
                0.028 + 0.0026 * (f % 4),
                ground,
                light if j % 2 else enamel,
                bone,
                0.032 * d * cos(0.781 * f),
            )
        if f in (2, 3, 6, 9):
            for j in range(2 + tier // 2):
                a = (d * (0.425 + 0.03 * j), 1.179, 0.061 - 0.096 * j)
                p.line(
                    [
                        a,
                        (a[0] + d * 0.022, 1.108, a[2] - 0.012),
                        (a[0] + d * 0.026, 1.047, a[2] - 0.062),
                    ],
                    0.0038,
                    HONEY,
                    bone,
                    4,
                    2,
                )
                stone(p, (a[0] + d * 0.026, 1.046, a[2] - 0.062), 0.676, light, bone)


def textile(p, fn, bind, ground, enamel, light, family, sign):
    def fabric(u, v):
        h = 0.5 + 0.5 * cos(pi * (u * 9.4 + v * 2.61))
        colour = colors(ground, enamel, 0.173 + 0.61 * v + 0.134 * h)
        if u < 0.018 or u > 0.982 or v > 0.983:
            colour = HONEY
        if 0.764 < v < 0.811:
            colour = light
        return fn(u, v), colour, bind(v)

    p.grid(14, 21, fabric, flip=sign > 0)
    for j in range(2):
        # Two interlaced threads, bound to exactly the same joints as the hem.
        pts = []
        for i in range(22):
            t = i / 21
            u = 0.5 + (0.319 if j == 1 else 0.208) * sin(t * (2 + family % 3) * pi + pi * j) * sin(
                t * pi
            )
            pts.append(fn(u, t))
        p.line(pts, 0.0024 if j == 1 else 0.003, light if j == 0 else HONEY, bind, 4)


def jade(p, f, tier):
    ground, enamel, light, flame = hue(f, tier)
    for d, k in SIDES:
        for j in range(1 + (tier >= 2) + (f in (4, 6, 9) and tier == 4)):
            spread = 0.17 + 0.026 * tier + 0.02 * f + 0.116 * j

            def hem(u, v):
                w = (u - 0.5) * (0.069 + 0.075 * sin(v * pi) + 0.041 * (f % 2))
                swing = sin(4.21 * v + f * 0.68 + j) * 0.087 * v
                forward = 0.034 * sin(v * 3.17) - (0.521 + 0.16 * j + 0.074 * (f % 3)) * v
                x = d * (0.137 + spread * v + 0.116 * sin(v * pi) + swing + w * cos(v * 1.32))
                return (
                    x,
                    1.387 - v * (0.769 + 0.028 * f - 0.164 * j) + w * 0.19 * v,
                    forward + w * sin(v * 1.32) - 0.032,
                )

            textile(p, hem, lambda v: sashbind(k, v), ground, enamel, light, f, d)
            x, y, z = hem(0.5, 1.0)
            stone(p, (x, y - 0.013, z), 0.821, flame, "Sash3" + k)
            for j0 in range(-1, 2):
                offset = (x + 0.033 * j0, y - 0.138 + 0.021 * abs(j0), z - 0.032)
                p.line([(x, y, z), offset], 0.0039, HONEY, "Sash3" + k, 4)
                bead(p, offset, 0.011, light, "Sash3" + k)
        for j in range(2 + tier):
            x = 0.141 + j * 0.011
            pts = [
                (d * x * cos(a), 1.376 - 0.103 * sin(a) - 0.022 * j, (0.157 + j * 0.009) * sin(a))
                for a in (i * pi / 14 for i in range(15))
            ]
            p.line(pts, 0.0038, HONEY, "Hips", 5)
            bead(p, pts[5], 0.0117, light, "Hips")
    y0 = 1.334
    tracery(p, (0, y0, 0.177), 0.069, HONEY, "Hips", 4 + f % 6, 1.071, pi * 0.13 * f, 0.0086)
    stone(p, (0, y0, 0.193), 1.11, flame, "Hips")
    for i in range(4 + tier):
        a = tau * i / (4 + tier)
        bead(p, (0.079 * sin(a), y0 + 0.084 * cos(a), 0.188), 0.0097, light, "Hips")


def shawl(p, f, tier):
    ground, enamel, light, flame = hue(f, tier)
    length, spread = STYLES[f][3:5]
    for d, k in SIDES:
        arm = "Arm" + k

        # Embroidered skirt with nine different outlines.
        def pattern(u, v):
            a = 0.357 + 2.194 * u + 0.167 * v
            r = 0.157 + 0.068 * clamp(v * 5) + 0.028 * sin(v * pi) + (spread - 0.181) * v * v
            r += 0.019 * sin(u * 9 * pi + v * 4) * v
            petal = 0.093 * sin(u * pi * (3 + 2 * (f % 3)))
            y = 1.394 - (length + 0.044 * tier + petal + 0.064 * sin(pi * u)) * v
            return (d * r * sin(a), y, 0.883 * r * cos(a) - 0.049 * v)

        def hem(v):
            return chain(v, (0.0, "Hips"), (0.28, "Hem1" + k), (0.89, "Hem2" + k))

        textile(p, pattern, hem, ground, enamel, light, f, d)
        # Leaf, petal, quill, flare and scale motifs repeat on the two shoulder pieces.
        for j in range(4 + tier):
            t = j / (3 + tier)
            root = (d * 0.196, 1.828, 0.009)
            height = 1.791 + 0.027 * tier + 0.051 * cos(f * 1.86 + t * 4)
            width = 0.344 + 0.036 * tier + 0.088 * sin(t * pi)
            tip = (d * width, height, 0.174 - 0.424 * t)
            feather(
                p,
                root,
                tip,
                0.039 + 0.01 * (f % 3),
                ground,
                light if j % 2 == 1 else enamel,
                arm,
                -0.029 * d,
                0.011,
            )
        anchor = (d * 0.283, 1.782, 0.117)
        tracery(p, anchor, 0.069, HONEY, arm, 5 + f % 4, 0.892, pi * f * 0.211)
        stone(p, anchor, 0.837, flame, arm)
        for j in range(2 + tier // 2):
            a = (d * (0.257 + 0.021 * j), 1.79, 0.115)
            b = (d * (0.379 + 0.023 * j), 1.654 - 0.043 * j, -0.028)
            p.line([a, (d * 0.29, b[1], 0.124), b], 0.003, HONEY, arm, 4, 4)
            bead(p, b, 0.0123, light, arm)
        # Silhouettes fall either side of the ponytail, clear of the crown.
        n = [0, 3, 5, 3, 4, 6, 3, 4, 3, 5][f] + tier // 2
        for j in range(n):
            t = j / (n - 1)
            start = (d * (0.153 + 0.07 * t), 1.682 - 0.158 * t, -0.148)
            width = [0, 0.549, 0.658, 0.716, 0.674, 0.791, 0.614, 0.709, 0.726, 0.782][f]
            width *= 0.795 + 0.071 * tier
            y = [0, 1.946, 1.727, 1.946, 1.951, 1.942, 1.748, 1.992, 1.873, 1.99][f]
            reach = [0, 0.579, 0.466, 0.75, 0.732, 0.69, 0.779, 0.593, 0.652, 0.881][f]
            end = (
                d * (width - 0.181 * t + 0.087 * sin(t * pi)),
                y - reach * t,
                -0.471 - 0.286 * t - 0.029 * tier,
            )
            if f == 8:
                end = (d * (width - 0.237 * t), 1.877 - 0.613 * t, -0.492 - 0.232 * t)
                p.strand(
                    [
                        (*start, 0.013),
                        (*end, 0.052),
                        (end[0] + 0.184 * d, end[1] - 0.142 * t, end[2] - 0.124, 0.0001),
                    ],
                    light,
                    "Spine",
                    7,
                    1,
                    0.331,
                )
            elif f in (3, 6):
                p.line(
                    [start, (end[0] * 0.832, end[1] + 0.084, end[2] * 0.881), end],
                    0.0067,
                    light,
                    "Spine",
                    5,
                    4,
                )
                stone(p, end, 0.631 + tier * 0.104, flame, "Spine")
                if f == 6:
                    tracery(p, end, 0.073, light, "Spine", 6, 1.247)
            else:
                w = 0.078 if f in (4, 2, 9) else 0.042
                curl = d * [0, 0.053, 0.097, 0.034, 0.16, -0.038, 0.054, -0.064, 0.047, 0.127][f]
                feather(p, start, end, w, ground, enamel if j % 2 else light, "Spine", curl, -0.121)
                if f == 7 or tier >= 3:
                    feather(
                        p,
                        start,
                        (end[0], end[1] + 0.039, end[2] + 0.019),
                        w * 0.32,
                        GOLD,
                        light,
                        "Spine",
                        curl * 0.632,
                        -0.09,
                        False,
                    )
        if f in (3, 6, 9):
            cross = (d * 0.362, 1.592, -0.412)
            tracery(p, cross, 0.177, light, "Chest", 6 + f, 1.0, f * 0.527, 0.007)
            tracery(p, cross, 0.113, HONEY, "Chest", 3 + f % 5, 0.799, f * 0.498)
            stone(p, cross, 0.967, enamel, "Chest")


def build(f, patterns=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = skeleton()
    garments = Workshop()
    for q in range(5):
        for name, pattern in patterns or [
            ("Blade", blade),
            ("Shawl", shawl),
            ("Ring", ring),
            ("Jade", jade),
        ]:
            pattern(garments[f"Set{f}{name}{q}"], f, q)
    for piece in garments.values():
        piece.emit(armature)
    file = OUT / f"Set{f}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(file),
        export_format="GLB",
        export_yup=True,
        export_skins=True,
        export_vertex_color="MATERIAL",
        export_rest_position_armature=True,
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )
    pack(file)
    bpy.context.preferences.filepaths.save_version = 0
    for obj in bpy.data.objects:
        if obj.type == "MESH" and not obj.name.endswith("4"):
            obj.hide_set(True)
            obj.hide_render = True
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / f"Set{f}.blend"), compress=True)
    print("Outfit", f, len(garments), "meshes", file.stat().st_size)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for family in (
        list(map(int, sys.argv[sys.argv.index("--") + 1 :])) if "--" in sys.argv else range(1, 10)
    ):
        build(family)
