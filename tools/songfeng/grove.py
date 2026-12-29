"""Wildflowers, groves and hanging blooms for the two valley approaches."""

from math import cos, sin, tau
from random import Random
from forge import Carving, V, Y, TIMBER, GRASS, BOTH, polar, shade, colors, mix
from natural import clone


def pasture():
    m = Carving("Meadow")
    for j in range(5):
        a = j * 2.4
        r = [0.73, 0.64, 0.84, 0.59, 0.75][j]
        clone(
            m,
            "grass_medium_01",
            11 + j,
            120,
            polar(a, 0.45, -0.056),
            (r, 0.38 * r, r * 0.8),
            a,
            1.13,
            True,
        )
    return [m]


def calendula():
    m = Carving("Ursinia")
    clone(m, "flower_ursinia", 4, 780, (0.0, -0.035, 0.0), (0.462, 0.37, 0.45), 1.0, 1.2, True)
    return [m]


def lace():
    m = Carving("Lace")
    clone(m, "flower_heliophila", 2, 1442, (0.0, -0.045, 0.0), (0.812, 0.528, 0.729), 0.62, 1.14, True)
    return [m]


def leaf(m, p, d, axis, width, c, bend=0.06):
    q = p + d * 0.392 + Y * bend
    m.panel(
        [p, q + axis * width, p + d, q - axis * width],
        [shade(c, 0.67), c, shade(c, 1.25), shade(c, 1.07)],
        GRASS,
        [(0, 0), (0.49, 0), (1, 0.5), (0.49, 1)],
    )


def bamboo():
    m = Carving("Bamboo")
    rng = Random(7183)
    for i in range(7):
        a = i * 2.411
        r = 0.253 + 0.79 * i / 7
        h = rng.uniform(5.68, 10.55)
        cl = colors(0x194C4C, 0x659459, rng.random())
        with m.at(polar(a, r, -0.262), a):

            def shoot(f):
                return V((0.259 * sin(f * 4.01) * r, f * h, h * (0.019 + 0.112 * r) * f * f))

            n = int(1.68 * h)
            pts = []
            radius = []
            tints = []
            for j in range(n):
                w = (0.095 + 0.027 * (i % 2)) * (1 - 0.731 * j / n)
                for t, k, c in [
                    (0, 1.18, 0xB6BD5D),
                    (0.072, 1.19, 0x517140),
                    (0.124, 1.0, cl),
                    (0.974, 0.96, cl),
                ]:
                    pts.append(shoot((j + t) / n))
                    radius.append(w * k)
                    tints.append(c)
            m.tube(pts, radius, tints, TIMBER, 6)
            for j in range(7):
                v = 0.38 + j * 0.1
                b = rng.uniform(0, tau)
                p = shoot(v)
                length = (1.05 - 0.38 * v) * rng.uniform(1.12, 1.89)
                d = polar(b, length, 0.614)
                end = p + d
                m.tube([p, p + d * 0.5 + Y * 0.172, end], [0.026, 0.014, 0.004], 0x6D8B4C, TIMBER, 4)
                for s in BOTH:
                    for k in range(3):
                        root = p + d * (0.29 + 0.216 * k) + Y * 0.136
                        along = polar(b + 0.93 * s, 0.562, 0.293 if k == 1 else 0.027)
                        m.tube([root, root + along], [0.013, 0.002], 0x73945C, TIMBER, 3)
                        for u in range(7):
                            az = b + 0.84 * s + (-1 if u % 2 else 1) * rng.uniform(0.42, 1.24)
                            tip = polar(az, rng.uniform(0.26, 0.626), rng.uniform(-0.376, 0.142))
                            hue = colors(0x1C674F, 0xA3D857, rng.uniform(0.07, 0.83))
                            leaf(
                                m,
                                root + along * (0.13 + 0.132 * u),
                                tip,
                                polar(az + 1.57, 1.0, 0.59),
                                0.063,
                                hue,
                                0.082,
                            )
    return [m]


def blossom():
    """Twisted tree, violet hanging racemes, ivory flower tips."""
    rng = Random(487)
    m = Carving("Wisteria")
    for k in range(3):
        pts = [
            polar(t * 0.42 + k * 2.094, 0.272 * (1.0 - t * 0.03), 0.459 * t)
            + V((sin(t * 0.761) * 0.33, 0, 0.28 * cos(t * 0.34)))
            for t in range(14)
        ]
        m.tube([pts[0] - Y] + pts, [0.459] + [0.34 - 0.022 * j for j in range(14)], 0x573646, TIMBER, 7)
    for i in range(8):
        a = 2.412 * i
        m.branch(
            [(0, 0.732, 0, 0.328), (*polar(a, 0.807, 0.149), 0.238), (*polar(a, 1.856, -0.18), 0.046)],
            0x483343,
            TIMBER,
            7,
            2,
        )
        h = 3.23 + i * 0.329
        side = polar(a, rng.uniform(2.62, 4.29), h)
        m.branch(
            [
                (0, h - 1.741, 0, 0.256),
                (*polar(a - 0.201, 1.43, h - 0.98), 0.194),
                (*side, 0.083),
                (*(side + polar(a, 0.681, 0.674)), 0.009),
            ],
            0x644252,
            TIMBER,
            7,
            2,
        )
        for j in range(5):
            az = a + j * 2.318
            p = side + polar(az, rng.uniform(0.812, 1.728), rng.uniform(0.19, 0.962))
            m.tube([side, side.lerp(p, 0.619) + Y * 0.357, p], [0.088, 0.041, 0.01], 0x5C384C, TIMBER, 6)
            for k in range(27):
                at = p + polar(k * 2.32, rng.uniform(0.19, 1.44), rng.uniform(-0.171, 0.467))
                a0 = az + k * 2.45
                tint = colors(0x355568, 0x96BF8B, rng.uniform(0.02, 0.912))
                leaf(m, at, polar(a0, 0.767, -0.372), polar(a0 + 1.57, 1.0, 0.641), 0.256, tint, 0.218)
                if k % 2:
                    continue
                length = rng.uniform(0.612, 1.963)
                tint = colors(0x844CAC, 0xE48CC3, rng.random())
                center = at + polar(a0, 0.213)
                tip = center + polar(a0, 0.23, -length)
                for t in range(6):
                    f = t * 0.155
                    w = 0.172 * (1.0 - f * 0.761)
                    azimuth = a0 + t * 2.088
                    start = center.lerp(tip, f)
                    end = center.lerp(tip, f + 0.342)
                    color = colors(tint, 0xFFEABD, f * 0.91)
                    axis = polar(azimuth, 1.0)
                    leaf(m, start, end - start + polar(azimuth + 1.57, w), axis, w, color, 0.0)
                    if t % 2 == 0:
                        leaf(
                            m,
                            start + axis * w * 0.29,
                            end - start,
                            polar(azimuth + 1.57, 1.0),
                            w * 0.867,
                            shade(color, 1.1),
                            0.0,
                        )
    return [m]
