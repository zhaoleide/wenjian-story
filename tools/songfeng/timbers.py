"""Modular timber frame, swept tiled roofs, cloud brackets and silk lanterns."""

from math import cos, sin, pi, tau
from pathlib import Path
from random import Random

import bpy
from forge import (
    Carving,
    GOLD,
    STONE,
    TIMBER,
    LIGHT,
    TILE,
    SILK,
    GLASS,
    SCREEN,
    GLAZE,
    X,
    Y,
    Z,
    ORIGIN,
    BOTH,
    polar,
    shade,
    colors,
    mix,
    V,
)
from terrace import GILT, BRONZE, EDGE, TEAL, DEEP, PEARL, PALE, SLATE, DARK

RED, HEART, VERMILION, BARK, COAL = 0xA13829, 0x742429, 0xCE5233, 0x431F24, 0x222435
LAPIS, SKY, JADE, GREEN = 0x254E5C, 0x527983, 0x1C8581, 0x70DED0


def column(m, x, z, h, r=0.26, plain=False):
    # Tapered lacquer, drums and bronze hoops. Separate bands avoid smearing gold into red.
    with m.at((x, 0, z)):
        m.lathe(
            ORIGIN,
            [(0.18, r * 1.07), (h * 0.42, r), (h * 0.83, r * 0.936), (h, r * 0.91)],
            lambda u, v: shade(colors(HEART, RED, min(v * 3, 1)), 0.96 + 0.1 * cos(tau * u * 2)),
            TIMBER,
            10 if plain else 16,
        )
        m.block((0, 0.125, 0), (r * 3.1, 0.25, r * 3.1), SLATE, STONE, 0 if plain else 0.043)
        m.lathe(
            ORIGIN,
            [(0.21, r * 1.575), (0.36, r * 1.37), (0.4, r * 1.5), (0.53, r * 1.06)],
            [DARK, PALE, PEARL, SLATE],
            STONE,
            8 if plain else 12,
            smooth=False,
        )
        if plain:
            return
        for y, w, t, col in [
            (0.55, 1.19, 0.16, DEEP),
            (0.638, 1.148, 0.038, GILT),
            (0.72, 1.092, 0.035, BRONZE),
            (h - 0.71, 1.01, 0.066, GILT),
            (h - 0.54, 1.13, 0.245, LAPIS),
            (h - 0.39, 1.25, 0.07, GILT),
        ]:
            m.lathe(
                ORIGIN,
                [(y - t * 0.5, r * w), (y + t * 0.5, r * w)],
                col,
                GOLD if col == GILT else TIMBER,
                14,
            )
        for j in range(8):
            with m.at(ORIGIN, j * pi / 4):
                m.panel(
                    [
                        (-0.05, h - 0.54, r * 1.14),
                        (0, h - 0.465, r * 1.16),
                        (0.05, h - 0.54, r * 1.14),
                        (0, h - 0.62, r * 1.16),
                    ],
                    EDGE,
                    GOLD,
                    reverse=True,
                )
        capital(m, h, r)


def capital(m, h, r):
    with m.at((0, h - 0.29, 0), scale=r / 0.27):
        for k in range(2):
            with m.at(ORIGIN, k * pi / 2):
                for s in BOTH:
                    m.beam((0.225 * s, -0.34, 0.016), (0.845 * s, 0.124, 0.016), 0.139, RED, TIMBER, 0.225)
                    m.block((0.837 * s, 0.189, 0.013), (0.244, 0.139, 0.244), TEAL, TIMBER, 0)
                    m.block((0.83 * s, 0.286, 0.013), (0.4, 0.069, 0.285), GILT, GOLD, 0)
                m.block((0, 0.014, 0), (1.21, 0.177, 0.23), HEART, TIMBER, 0)
                m.block((0, 0.24, 0), (1.63, 0.124, 0.223), RED, TIMBER, 0)
        for y, h, w, c in [
            (-0.26, 0.16, 0.53, DEEP),
            (-0.122, 0.14, 0.658, VERMILION),
            (-0.028, 0.065, 0.76, GILT),
            (0.146, 0.246, 0.812, LAPIS),
            (0.29, 0.084, 1.007, RED),
        ]:
            m.block((0, y, 0), (w, h, w), c, TIMBER, 0)


def tassel(m, x, y, z, size=1.0):
    with m.at((x, y, z), scale=size):
        m.tube([ORIGIN, (0, -0.451, 0)], 0.009, BRONZE, GOLD, 5)
        m.lathe(
            (0, -0.24, 0),
            [(-0.089, 0.023), (-0.017, 0.045), (0.042, 0.036), (0.115, 0.016)],
            JADE,
            GLASS,
            7,
            smooth=False,
        )
        m.lathe((0, -0.39, 0), [(-0.04, 0.064), (0.014, 0.04), (0.066, 0.008)], GILT, GOLD, 8)
        for i in range(6):
            a = tau * i / 6
            m.tube(
                [
                    polar(a, 0.021, -0.421),
                    polar(a + 0.14, 0.032, -0.59),
                    polar(a + 0.22, 0.061, -0.818 - i % 2 * 0.04) + X * 0.042,
                ],
                [0.015, 0.023, 0.008],
                [HEART, RED, VERMILION],
                TIMBER,
                4,
            )


def lantern_body(m, scale=1.0, detail=True):
    with m.at(scale=scale):
        m.lathe(
            ORIGIN,
            [
                (-0.414, 0.155),
                (-0.387, 0.224),
                (-0.274, 0.329),
                (-0.092, 0.372),
                (0.097, 0.367),
                (0.291, 0.315),
                (0.412, 0.177),
            ],
            [0xAA200E, 0xEE3C12, 0xFF5F1A, 0xFF9026, 0xFF7221, 0xEF401A, 0x9C150C],
            LIGHT,
            16,
        )
        for s in BOTH:
            m.lathe(
                (0, s * 0.431, 0),
                [(-0.067, 0.171), (-0.043, 0.201), (0.039, 0.201), (0.056, 0.146)],
                [GILT, HEART, HEART, GILT],
                GOLD,
                10,
                smooth=False,
            )
            m.ring((0, s * 0.317, 0), 0.291, 0.014, GILT, GOLD, 14, 4)
        if detail:
            for j in range(10):
                a = tau * j / 10
                m.tube(
                    [
                        polar(a, r, y)
                        for y, r in [
                            (-0.346, 0.27),
                            (-0.244, 0.348),
                            (-0.09, 0.376),
                            (0.095, 0.37),
                            (0.247, 0.338),
                            (0.35, 0.267),
                        ]
                    ],
                    0.0074,
                    HEART,
                    TIMBER,
                    4,
                    caps=False,
                )
                if j % 2:
                    continue
                with m.at(ORIGIN, a):
                    m.panel(
                        [(-0.074, 0, 0.374), (0, -0.142, 0.368), (0.074, 0, 0.374), (0, 0.142, 0.368)],
                        [BRONZE, EDGE, GILT, EDGE],
                        GOLD,
                    )
        tassel(m, 0, -0.443, 0, 0.825)


def lantern():
    m = Carving("Lantern", (0, 0.86, 0))
    lantern_body(m)
    m.tube([(0, 0.428, 0), (0, 0.86, 0)], 0.017, BRONZE, GOLD, 6)
    return [m]


def lamp():
    m = Carving("Lamp")
    for y, w, h, col in [
        (0.1, 0.586, 0.2, DARK),
        (0.249, 0.509, 0.099, PALE),
        (1.01, 0.658, 0.127, SLATE),
        (1.11, 0.534, 0.102, DEEP),
        (1.21, 0.468, 0.105, GILT),
        (1.548, 0.491, 0.08, RED),
    ]:
        m.block((0, y, 0), (w, h, w), col, STONE, 0.022)
    m.lathe(
        ORIGIN,
        [(0.292, 0.23), (0.395, 0.159), (0.804, 0.154), (0.847, 0.226), (0.936, 0.29)],
        PALE,
        STONE,
        8,
        smooth=False,
    )
    m.block((0, 1.374, 0), (0.411, 0.375, 0.411), 0xFFA73E, LIGHT, 0.025)
    for i in range(4):
        with m.at(ORIGIN, i * pi / 2):
            m.block((0.21, 1.378, 0.21), (0.055, 0.4, 0.055), BARK, TIMBER, 0)
            m.block((0, 1.352, 0.211), (0.032, 0.31, 0.016), BRONZE, GOLD, 0)
            m.block((0, 1.352, 0.22), (0.42, 0.024, 0.023), BRONZE, GOLD, 0)
    m.lathe(
        ORIGIN,
        [(1.57, 0.558), (1.63, 0.55), (1.75, 0.25), (1.85, 0.125)],
        [GILT, DEEP, SLATE, LAPIS],
        TILE,
        4,
        angle=pi / 4,
        smooth=False,
    )
    m.lathe(ORIGIN, [(1.8, 0.096), (1.93, 0.076), (2.037, 0.007)], GILT, GOLD, 8)
    return [m]


def roof(m, center, w, d, rise, ridge, tip=0.61, detailed=True, mini=False):
    """Four continuous surfaces meet on the hip lines. The ridge is a segment or a point."""
    rng = Random(31 + int(w * 11))
    with m.at(center):
        for k in range(4):
            front = k % 2 == 0
            span, deep = (w, d) if front else (d, w)
            top = ridge if front else 0.012
            inset = 0 if front else ridge
            with m.at(ORIGIN, k * pi / 2):

                def pos(u, v):
                    q = u * 2 - 1
                    x = q * mix(span, top, v)
                    z = mix(deep, inset, v)
                    y = rise * (0.43 * v + 0.57 * v * v) + tip * (1 - v) ** 1.8 * abs(q) ** 4.1
                    return V((x, y, z))

                def color(u, v):
                    glaze = 0.935 + 0.074 * cos(u * tau * 19) + 0.032 * sin(v * 12)
                    return shade(colors(LAPIS, SKY, v * 0.94), glaze)

                slices = 12 if not mini else 6
                m.patch(
                    slices,
                    7 if detailed else 4,
                    pos,
                    color,
                    GLAZE,
                    tex=lambda u, v: ((u - 0.5) * mix(span, top, v) * 8.62, 0.01 + v * deep * 4.3),
                    ao=lambda u, v: 0.82 + 0.18 * v,
                )
                m.patch(slices, 2, lambda u, v: pos(u, v) - Y * 0.184, HEART, TIMBER, flip=True)
                lip = [pos(i / slices, 0) for i in range(slices + 1)]
                for dy, r, shade0, kind in [
                    (-0.172, 0.113, BARK, TIMBER),
                    (-0.068, 0.082, RED, TIMBER),
                    (-0.009, 0.033, GILT, GOLD),
                ]:
                    m.tube(
                        [p + Y * dy + Z * 0.038 for p in lip],
                        r,
                        shade0,
                        kind,
                        4,
                        axis=Y,
                        angle=pi / 4,
                        smooth=False,
                    )
                if not mini:
                    count = max(4, round(span * 2 / (0.245 if detailed else 0.41)))
                    for j in range(count + 1):
                        u = j / count
                        points = [pos(u, v / 6) + Y * 0.009 for v in range(7)]
                        if not front and j % 2:
                            points = points[:5]
                        m.tube(
                            points,
                            [0.069 * (1 - 0.38 * t) for t in [v / 6 for v in range(len(points))]],
                            shade(SKY, rng.uniform(0.89, 1.18)),
                            TILE,
                            5 if detailed else 4,
                            axis=X,
                            caps=False,
                        )
                        cap = points[0] + Z * 0.059
                        if detailed:
                            m.tube([points[0], cap], 0.07, TEAL, TILE, 8)
                            if j % 2 == 0:
                                m.tube([cap + Z * 0.003, cap + Z * 0.024], [0.044, 0.02], GILT, GOLD, 6)
                        if detailed and j % 2 == 1:
                            m.beam(
                                points[0] - Y * 0.214 - Z * 0.071,
                                points[2] - Y * 0.296,
                                0.093,
                                RED,
                                TIMBER,
                            )
                # A raised gold seam terminates in a swept, split flame finial.
                hip = [pos(1, i / 9) for i in range(10)]
                m.tube([q + Y * 0.045 for q in hip], 0.124, DEEP, TILE, 7, axis=Y)
                m.tube([q + Y * 0.153 for q in hip], 0.033, GILT, GOLD, 5, axis=Y)
                if not mini:
                    with m.at(hip[0], pi / 4, scale=1 if detailed else 0.73):
                        m.branch(
                            [
                                (0, -0.05, -0.437, 0.076),
                                (0, 0.096, -0.182, 0.174),
                                (0, 0.298, 0.137, 0.103),
                                (0, 0.626, 0.325, 0.009),
                            ],
                            GILT,
                            GOLD,
                            7,
                            steps=3,
                        )
                        m.branch(
                            [
                                (0, 0.047, -0.209, 0.086),
                                (0, 0.188, 0.077, 0.107),
                                (0, 0.234, 0.388, 0.005),
                            ],
                            BRONZE,
                            GOLD,
                            6,
                            steps=2,
                        )
                        m.oval((0, 0.223, -0.024), (0.108, 0.083, 0.137), TEAL, GLASS, 7, 4)
                        if detailed:
                            m.tube([(0, -0.083, 0), (0, -0.548, 0)], 0.016, BRONZE, GOLD, 5)
                            m.lathe(
                                (0, -0.671, 0),
                                [(0, 0.111), (0.04, 0.085), (0.149, 0.064), (0.179, 0.01)],
                                GILT,
                                GOLD,
                                8,
                            )
                            tassel(m, 0, -0.628, 0, 0.77)
        if ridge > 0.11:
            m.tube(
                [(-ridge - 0.107, rise + 0.087, 0), (ridge + 0.107, rise + 0.087, 0)],
                0.156,
                LAPIS,
                TILE,
                8,
            )
            m.tube(
                [(-ridge - 0.148, rise + 0.216, 0), (ridge + 0.148, rise + 0.216, 0)], 0.039, GILT, GOLD, 6
            )
            for side in BOTH:
                with m.at((ridge * side, rise, 0), side * pi / 2):
                    m.branch(
                        [
                            (0, 0.068, -0.38, 0.133),
                            (0, 0.149, -0.023, 0.172),
                            (0, 0.41, 0.169, 0.102),
                            (0, 0.603, 0.183, 0.075),
                            (0, 0.77, 0.331, 0.003),
                        ],
                        GILT,
                        GOLD,
                        8,
                        steps=2,
                    )
                    m.branch(
                        [(0, 0.04, -0.21, 0.089), (0, 0.096, 0.178, 0.124), (0, 0.181, 0.483, 0.011)],
                        TEAL,
                        TILE,
                        7,
                        steps=2,
                    )
            if detailed:
                m.lathe(
                    (0, rise, 0),
                    [(0.06, 0.278), (0.299, 0.176), (0.418, 0.205), (0.587, 0.138), (0.917, 0.011)],
                    [DEEP, GILT, TEAL, GILT, EDGE],
                    GOLD,
                    10,
                )
        else:
            m.lathe(
                (0, rise, 0),
                [(0, 0.279), (0.174, 0.214), (0.33, 0.123), (0.375, 0.18), (0.579, 0.126), (1.11, 0.012)],
                GILT,
                GOLD,
                10,
            )
            m.oval((0, rise + 0.447, 0), (0.163, 0.161, 0.163), JADE, GLASS, 10, 5)


def lattice(m, p, width, height, count, lit=True):
    with m.at(p):
        m.block(
            (0, 0, -0.042), (width, height, 0.076), 0xEA9238 if lit else TEAL, LIGHT if lit else TILE, 0
        )
        for i in range(count + 1):
            x = (i / count - 0.5) * width
            m.block((x, 0, 0), (0.058, height + 0.06, 0.099), BARK, TIMBER, 0)
            if i < count and i % 2 == 0:
                for sign in BOTH:
                    m.beam((x, 0, 0.023), (x + width / count, sign * 0.232, 0.023), 0.04, HEART, TIMBER)
        for t in [-0.5, -0.34, 0.0, 0.34, 0.5]:
            m.block((0, t * height, 0.029), (width + 0.116, 0.068, 0.096), HEART, TIMBER, 0)


def plaque(m):
    lettering(m, "臺 風 松", 5.08, 1.465, 1.125)


def lettering(m, words, height, offset, size):
    # Chinese lettering is a mesh, readable from both approaches to the terrace.
    fontfile = Path("/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc")
    text = bpy.data.curves.new("Songfeng Plaque", "FONT")
    text.font = bpy.data.fonts.load(str(fontfile))
    text.body = words
    text.align_x = "CENTER"
    text.align_y = "CENTER"
    text.size = size
    text.resolution_u = 3
    obj = bpy.data.objects.new("Letters", text)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.update()
    mesh = obj.to_mesh()
    assert len(mesh.vertices) > 200, "Install Noto Serif CJK before exporting the sign"
    for s in BOTH:
        with m.at((0, height, s * offset), pi if s == -1 else 0):
            ids = [
                m.point((vert.co.x, vert.co.y + 0.035, vert.co.z + 0.033), EDGE, GOLD)
                for vert in mesh.vertices
            ]
            for poly in mesh.polygons:
                m.face([ids[i] for i in poly.vertices])
    obj.to_mesh_clear()
    bpy.data.objects.remove(obj, do_unlink=True)


def brocade(m, p, w, h, offset):
    with m.at(p):

        def pleat(u, v):
            fold = sin(9.47 * u + 0.7 * v) + 0.4 * cos(13 * u - 1.6 * v) + 0.29 * sin(27 * u)
            return V(
                (
                    (u - 0.5) * w + 0.18 * v**2,
                    -v * h + v**5 * (0.15 * abs(u - 0.5) + fold * 0.026),
                    0.077 * fold + 0.19 * v**3 + offset,
                )
            )

        m.patch(
            14,
            13,
            pleat,
            lambda u, v: shade(0xFFFFFF, 0.92 + 0.075 * sin(u * 9 - v)),
            SILK,
            tex=lambda u, v: (0.017 + u * 0.459, 0.986 - v * 0.466),
            flip=True,
        )
        for s in (0.0, 1.0):
            path = [pleat(s, j / 12) for j in range(13)]
            m.tube(path, 0.022, GILT, GOLD, 5)
            tassel(m, *path[-1], size=0.56)
        for v in [0.78, 0.86, 0.985]:
            m.tube(
                [pleat(j / 14, v) + Z * 0.004 for j in range(15)],
                0.018 if v > 0.8 else 0.011,
                GILT,
                GOLD,
                4,
            )
        m.tube([(-w * 0.63, 0.04, offset), (w * 0.63, 0.04, offset)], 0.046, BRONZE, GOLD, 8)
        for s in BOTH:
            m.oval((s * w * 0.616, 0.04, offset), 0.068, GILT, GOLD, 8, 4)


def gate():
    m = Carving("Door")
    fabric = Carving("Cloth")
    text = Carving("Inscription")
    for s in BOTH:
        for row in BOTH:
            column(m, 3.19 * s, 1.03 * row, 6.19, 0.315)
            column(m, 6.46 * s, 1.03 * row, 4.45, 0.255)
        with m.at((s * 4.857, 0, 0)):
            m.block((0, 4.04, 0), (3.334, 0.44, 2.21), RED, TIMBER, 0.031)
            for side in BOTH:
                with m.at((0, 0, 1.17 * side), pi if side == -1 else 0):
                    m.block((0, 3.835, 0), (3.127, 0.15, 0.196), GILT, GOLD, 0)
                    m.block((0, 3.998, 0), (3.127, 0.173, 0.138), TEAL, TIMBER, 0)
                    for j in range(-3, 4):
                        m.oval((j * 0.406, 4.012, 0.094), (0.054, 0.054, 0.036), GILT, GOLD, 6, 3)
                    for sign in BOTH:
                        m.beam((0.7 * sign, 3.855, 0), (1.553 * sign, 3.026, 0), 0.13, RED)
                        m.branch(
                            [
                                (1.443 * sign, 3.081, 0.015, 0.064),
                                (0.906 * sign, 3.411, 0.016, 0.103),
                                (0.836 * sign, 3.661, 0.013, 0.088),
                                (1.081 * sign, 3.685, 0.016, 0.05),
                                (1.039 * sign, 3.518, 0.016, 0.009),
                            ],
                            GILT,
                            GOLD,
                            6,
                            steps=2,
                        )
                with fabric.at((s * 4.857, 0, 1.215 * side), pi if side == -1 else 0):
                    brocade(fabric, (0, 3.735, 0.025), 1.49, 2.312, 0)
            roof(m, (0, 4.562, 0), 2.868, 2.06, 1.013, 1.237, 0.4, False)
    m.block((0, 5.783, 0), (6.921, 0.84, 2.353), HEART, TIMBER, 0.037)
    for s in BOTH:
        with m.at((0, 0, s * 1.096), pi if s < 0 else 0):
            for h, width, height, c in [
                (4.54, 6.524, 0.17, RED),
                (4.67, 6.745, 0.092, GILT),
                (4.956, 6.682, 0.548, LAPIS),
                (5.246, 6.818, 0.062, GILT),
                (5.411, 7.354, 0.201, VERMILION),
                (5.573, 7.03, 0.089, DEEP),
                (5.78, 7.186, 0.308, TEAL),
                (5.971, 7.43, 0.071, GILT),
            ]:
                m.block((0, h, 0), (width, height, 0.314), c, TIMBER, 0.017)
            for i in range(-7, 8):
                x = i * 0.435
                m.block((x, 5.78, 0.173), (0.105, 0.295, 0.076), RED, TIMBER, 0)
                m.oval((x, 5.776, 0.234), (0.044, 0.052, 0.034), GILT, GOLD, 7, 4)
            for q in BOTH:
                m.beam((2.953 * q, 3.393, 0), (1.875 * q, 4.53, 0), 0.169, RED)
                for k in range(3):
                    with m.at((q * (1.94 + k * 0.42), 4.964, 0.19), 0, scale=0.73):
                        m.branch(
                            [
                                (-0.24, -0.123, 0, 0.019),
                                (-0.121, 0.041, 0.003, 0.046),
                                (0.05, 0.17, 0.001, 0.062),
                                (0.244, 0.075, 0, 0.049),
                                (0.191, -0.062, 0, 0.031),
                                (0.09, 0.034, 0.012, 0.004),
                            ],
                            GILT,
                            GOLD,
                            6,
                        )
                with m.at((q * 2.47, 4.523, 0.164), 0, scale=1.15):
                    m.branch(
                        [
                            (0.36 * q, -0.692, 0, 0.04),
                            (0.318 * q, -0.337, 0, 0.078),
                            (0.05 * q, -0.27, 0, 0.1),
                            (-0.088 * q, -0.105, 0, 0.053),
                            (-0.226 * q, -0.215, 0, 0.02),
                        ],
                        BRONZE,
                        GOLD,
                        6,
                    )
            for w, h, z, col in [
                (3.734, 1.327, 0.214, HEART),
                (3.606, 1.224, 0.249, GILT),
                (3.481, 1.119, 0.287, BARK),
                (3.367, 1.04, 0.311, DEEP),
            ]:
                m.block((0, 5.08, z), (w, h, 0.081), col, TIMBER, 0.019)
            for q in BOTH:
                for h in BOTH:
                    m.block((1.542 * q, 5.08 + h * 0.42, 0.378), (0.242, 0.045, 0.058), GILT, GOLD, 0)
                    m.block((1.613 * q, 5.08 + h * 0.314, 0.378), (0.05, 0.243, 0.048), GILT, GOLD, 0)
    roof(m, (0, 6.239, 0), 5.353, 2.97, 1.943, 2.478, 0.859, True)
    plaque(text)
    return [m, fabric, text]


def hall():
    m = Carving("Hall")
    for h, w, d, col in [
        (-0.34, 8.16, 6.73, SLATE),
        (-0.12, 7.99, 6.603, PALE),
        (0.03, 8.22, 6.756, SLATE),
    ]:
        m.block((0, h, 0), (w, 0.21, d), col, STONE, 0.036)
    for x in [-3.44, -1.345, 1.345, 3.44]:
        for z in [-2.63, 2.63]:
            column(m, x, z, 4.37, 0.201)
    m.block((0, 2.041, -0.268), (6.916, 3.98, 3.69), HEART, TIMBER, 0.026)
    for s in BOTH:
        with m.at((0, 0, s * 2.72), pi if s == -1 else 0):
            m.block((0, 3.885, 0), (7.37, 0.309, 0.347), TEAL, TIMBER, 0.03)
            for y in [3.693, 4.071]:
                m.block((0, y, 0), (7.72, 0.061, 0.39), GILT, GOLD, 0)
            for x in [-2.39, 0, 2.39]:
                lattice(m, (x, 2.297, -0.371 if s < 0 else -1.005), 1.727, 1.861, 5)
        with m.at((3.455 * s, 0, -0.218), s * pi / 2):
            lattice(m, (0, 2.363, 0.059), 2.82, 1.624, 9)
        for t in BOTH:
            with m.at((2.33 * s, 3.024, 2.736 * t)):
                lantern_body(m, 0.78, False)
                m.tube([(0, 0.31, 0), (0, 0.866, 0)], 0.017, BRONZE, GOLD, 5)
    roof(m, (0, 4.407, 0), 4.77, 3.874, 1.771, 1.87, 0.843, False)
    return [m]


def tower():
    m = Carving("Tower")
    for tier in range(6):
        h = tier * 2.566
        r = 2.743 - 0.225 * tier
        with m.at((0, h, 0), pi / 4):
            m.block((0, 1.15, 0), (2 * r, 2.928, 2 * r), BARK, TIMBER, 0)
            m.block((0, 0.182, 0), (2 * r + 0.904, 0.232, 2 * r + 0.904), DARK, STONE, 0)
            for k in range(4):
                with m.at(ORIGIN, k * pi / 2):
                    # Paper screens use a repeated fretwork pattern in the material.
                    m.patch(
                        8,
                        2,
                        lambda u, v: ((u - 0.5) * r * 1.768, 0.74 + v * 1.059, r + 0.06),
                        0xE78D3D,
                        SCREEN,
                        tex=lambda u, v: (u * 8, v),
                    )
                    m.block((0, 0.411, r + 0.238), (r * 2.218, 0.095, 0.17), RED, TIMBER, 0)
                    m.block((0, 0.505, r + 0.236), (r * 2.257, 0.058, 0.192), GILT, GOLD, 0)
                    m.block((0, 1.992, r + 0.113), (r * 2.042, 0.12, 0.266), TEAL, TIMBER, 0)
                    for sign in BOTH:
                        m.beam(
                            (sign * r * 0.784, 1.923, r + 0.047),
                            (sign * (r + 0.31), 2.16, r + 0.417),
                            0.152,
                            RED,
                        )
                        m.block(
                            (sign * (r - 0.151), 1.257, r + 0.086), (0.176, 1.978, 0.218), RED, TIMBER, 0
                        )
                        m.block(
                            (sign * (r - 0.159), 1.901, r + 0.074), (0.21, 0.116, 0.301), GILT, GOLD, 0
                        )
                    for i in range(-4, 5):
                        m.block((i * r * 0.221, 1.251, r + 0.087), (0.127, 1.358, 0.116), RED, TIMBER, 0)
                    for y in [0.67, 1.855]:
                        m.block((0, y, r + 0.121), (r * 2, 0.11, 0.223), BRONZE, GOLD, 0)
                    # Short bronze bells hang below the upturned corners.
                    arm = r + 1.324
                    m.tube([(arm, 2.816, arm), (arm, 2.459, arm)], 0.022, BRONZE, GOLD, 4)
                    m.lathe((arm, 2.359, arm), [(0, 0.104), (0.093, 0.064), (0.17, 0.036)], GILT, GOLD, 6)
                    m.tube([(arm, 2.354, arm), (arm, 2.092, arm)], [0.031, 0.052], VERMILION, TIMBER, 5)
            roof(
                m,
                (0, 2.23, 0),
                r + 1.382,
                r + 1.382,
                2.232 if tier == 5 else 1.147,
                0.0,
                0.724,
                False,
                True,
            )
    m.lathe((0, 17.18, 0), [(0, 0.257), (1.045, 0.134), (2.791, 0.011)], GILT, GOLD, 8)
    for j in range(7):
        m.ring((0, 17.523 + j * 0.24, 0), 0.388 - j * 0.045, 0.057, GILT, GOLD, 10, 4)
    return [m]


def bridge():
    m = Carving("Bridge")
    count = 34
    for i in range(count):
        a = i / count
        z = 23 * (a - 0.5)
        y = 0.944 * sin(pi * a)
        m.block((0, y - 0.124, z), (3.63, 0.234, 0.702), SLATE, STONE, 0)
        if i % 2:
            continue
        for s in BOTH:
            m.block((s * 1.741, y + 0.34, z), (0.172, 0.89, 0.172), RED, TIMBER, 0)
            m.oval((s * 1.741, y + 0.831, z), 0.107, GILT, GOLD, 7, 4)
            y1 = 0.944 * sin(pi * (a + 2 / count))
            for h in [0.24, 0.641]:
                m.beam((s * 1.741, y + h, z), (s * 1.741, y1 + h, z + 46 / count), 0.101, HEART)
            if i % 6 == 0:
                m.block((s * 1.33, y - 1.93, z), (0.48, 4, 0.489), DARK, STONE, 0)
                m.block((s * 1.33, y - 0.353, z), (0.664, 0.349, 0.7), PALE, STONE, 0)
    return [m]
