"""The crane court, engraved bronze strokes and the low parapet."""

from math import cos, sin, pi, tau
from random import Random

from forge import Carving, GOLD, STONE, COURT, ORIGIN, BOTH, polar, shade, colors, mix

GILT, BRONZE, EDGE = 0xD79F53, 0x916342, 0xFFE2A1
TEAL, DEEP = 0x24636B, 0x163746
PEARL, PALE, SLATE, DARK = 0xEFDFBF, 0xC7BEB1, 0x798184, 0x415267


def slab(m, a, b, r0, r1, y, color, kind=STONE, n=4, depth=0.1):
    # A small chamfer catches the dawn on each radial joint.
    levels = [(y - depth, -0.002, 0.65), (y - 0.017, 0, 0.77), (y, 0.016, 1.0)] if depth else [(y, 0, 1.0)]
    old = []
    for k, (h, s, lum) in enumerate(levels):
        ring = []
        for r, step in [(r1 - s, 1), (r0 + s, -1)]:
            for j in range(n + 1):
                t = j / n if step == 1 else 1 - j / n
                p = polar(mix(a + s / r, b - s / r, t), r, h)
                ring.append(m.point(p, shade(color, lum), kind, (p.x * 0.19, p.z * 0.19)))
        if k:
            m.stitch(old, ring, True, False)
        old = ring
    for j in range(n):
        m.face([ring[j], ring[j + 1], ring[-2 - j], ring[-1 - j]])


def star(m, p, s):
    for angle in range(4):
        with m.at(p, angle * pi / 2, s):
            m.panel(
                [(0, 0.001, 0), (-0.125, 0, 0.18), (0, 0.008, 0.58), (0.125, 0, 0.18)],
                [GILT, BRONZE, EDGE, GILT],
                GOLD,
            )


def filigree(m, length, dx, y, z):
    # Two flat strokes share a common centre so the motif reads even at a distance.
    for sign in BOTH:

        def fn(u, v):
            ang = 1.35 * pi * u
            return (
                dx + length * sign * (0.72 * u + 0.117 * sin(ang * 2)),
                y + 0.002,
                z + 0.21 * sin(ang) + v * 0.045 * (1 - u * u),
            )

        m.patch(12, 1, fn, lambda u, v: colors(EDGE, GILT, u), GOLD, flip=sign == 1)


def court():
    rng = Random(8120)
    p = Carving("Paving")
    rim = Carving("CloudRim")
    base = Carving("Foundation")
    # The inner disk maps exactly to the circular rim of the square painting.
    mid = p.point(ORIGIN, 0xFFFFFF, COURT, (0.5, 0.5))
    pts = []
    for i in range(240):
        v = polar(tau * i / 240, 9.936)
        pts.append(p.point(v, 0xFFFFFF, COURT, (0.5 + v.x * 0.0446, 0.5 - v.z * 0.0446)))
    for i in range(240):
        p.face([mid, pts[i - 1], pts[i]])
    for j, (r0, r1, c) in enumerate(
        [
            (9.922, 10.13, DARK),
            (10.13, 10.80, SLATE),
            (10.80, 11.65, 0x929594),
            (11.65, 12.55, 0x858B89),
            (12.55, 12.82, DEEP),
            (12.82, 13.9, SLATE),
        ]
    ):
        n = 48 if j != 5 else 64
        for i in range(n):
            t = tau / n
            a = (i + 0.5 * (j % 2)) * t
            slab(
                p,
                a + 0.00046,
                a + t - 0.00046,
                r0 + 0.005,
                r1 - 0.005,
                -0.004 - rng.random() * 0.004,
                shade(c, rng.uniform(0.94, 1.045)),
                n=4,
            )
    for i, (r, g, col) in enumerate(
        [
            (9.94, 0.022, BRONZE),
            (10.064, 0.03, GILT),
            (10.18, 0.012, BRONZE),
            (12.59, 0.018, GILT),
            (12.8, 0.025, BRONZE),
        ]
    ):
        slab(rim, 0, tau, r - g, r + g, 0.004, col, GOLD, n=256, depth=0)
    for i in range(24):
        a = i * tau / 24
        with rim.at(ORIGIN, a):
            star(rim, (0, 0.01, 10.43), 0.63)
            filigree(rim, 1.11, 0, 0.009, 10.46)
            for side in BOTH:
                rim.panel(
                    [
                        (0.185 * side, 0.011, 10.44),
                        (0.253 * side, 0.011, 10.39),
                        (1.23 * side, 0.011, 10.44),
                        (0.253 * side, 0.011, 10.475),
                    ],
                    GILT,
                    GOLD,
                )
        if i % 3:
            continue
        with rim.at(ORIGIN, a):
            slab(rim, -0.035, 0.035, 12.17, 13.10, 0.013, DEEP, n=3, depth=0)
            star(rim, (0, 0.024, 12.66), 0.75)
    base.lathe(
        ORIGIN,
        [
            (-5, 12.0),
            (-1.31, 13.27),
            (-1.03, 13.28),
            (-0.9, 13.73),
            (-0.72, 13.8),
            (-0.56, 13.66),
            (-0.33, 13.67),
            (-0.27, 13.91),
            (-0.105, 13.91),
        ],
        [DARK, DARK, SLATE, DARK, SLATE, DEEP, DARK, PALE, SLATE],
        STONE,
        128,
        caps=False,
        smooth=False,
    )
    base.ring((0, -0.42, 0), 13.69, 0.057, GILT, GOLD, 112, 5)
    base.lathe(ORIGIN, [(-0.29, 13.77), (-0.112, 13.77)], DARK, STONE, 128, smooth=False)
    return [p, rim, base]


def parapet():
    m = Carving("Rail")
    radius = 13.54
    spacing = tau / 40
    # Reuse a four-bay section on the four sides of the platform.
    for j in range(5):
        a = spacing * (j - 2)
        with m.at(polar(a, radius), a):
            m.block((0, 0.36, 0), (0.265, 0.81, 0.265), PALE, STONE, 0.024)
            for y, w, h, tint in [
                (0.10, 0.379, 0.207, SLATE),
                (0.207, 0.315, 0.06, PEARL),
                (0.749, 0.31, 0.082, SLATE),
                (0.812, 0.362, 0.048, PALE),
                (0.867, 0.33, 0.064, PEARL),
            ]:
                m.block((0, y, 0), (w, h, w), tint, STONE, 0.01)
            m.lathe(
                (0, 0.886, 0),
                [
                    (0, 0.145),
                    (0.083, 0.097),
                    (0.113, 0.073),
                    (0.14, 0.102),
                    (0.225, 0.116),
                    (0.294, 0.075),
                    (0.338, 0.009),
                ],
                [PALE, SLATE, SLATE, PALE, PEARL, PEARL, PALE],
                STONE,
                8,
                smooth=False,
            )
            m.ring((0, 1.016, 0), 0.101, 0.012, GILT, GOLD, 8, 4)
            m.block((0, 0.488, -0.135), (0.095, 0.34, 0.011), TEAL, STONE, 0)
            m.oval((0, 0.627, -0.146), (0.037, 0.037, 0.015), GILT, GOLD, 6, 4)
        if j == 4:
            continue
        a += spacing / 2
        with m.at(polar(a, radius * cos(spacing / 2)), a):
            for y, width, h, depth, c, b in [
                (0.128, 2.14, 0.25, 0.27, SLATE, 0.017),
                (0.266, 2.07, 0.072, 0.24, PALE, 0.009),
                (0.659, 2.07, 0.12, 0.185, PALE, 0.02),
                (0.587, 2.07, 0.038, 0.13, DARK, 0),
            ]:
                m.block((0, y, 0), (width, h, depth), c, STONE, b)
            for sign in BOTH:
                m.block((0.69 * sign, 0.436, 0), (0.139, 0.33, 0.162), PALE, STONE, 0.014)
                m.beam((0.645 * sign, 0.29, 0.01), (0.38 * sign, 0.59, 0.01), 0.062, PALE, STONE)
                for k in (-1, 1):
                    m.beam((0, 0.436, 0.01), (0.246 * sign, 0.436 + k * 0.166, 0.01), 0.057, SLATE, STONE)
            m.oval((0, 0.435, -0.044), (0.085, 0.085, 0.043), GILT, GOLD, 8, 4)
    return [m]


def steps():
    m = Carving("Steps")
    for j in range(8):
        m.block(
            (0, -0.124 - j * 0.153, j * 0.362),
            (6.4, 0.228, 0.43),
            shade(SLATE, 1.04 - 0.025 * j),
            STONE,
            0.022,
        )
        m.block((0, -0.046 - j * 0.153, j * 0.362 + 0.198), (6.445, 0.067, 0.067), PALE, STONE, 0.015)
    for s in BOTH:
        m.beam((3.31 * s, 0.08, -0.19), (3.31 * s, -1.18, 2.97), 0.286, PALE, STONE, 0.29)
    return [m]
