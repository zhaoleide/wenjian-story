"""Nine native flowers and ferns. Folded, opaque blades for instanced beds.
Draw a rosette, its calyx, the open petals and the seeds in a single mesh.
Blade UVs run across the leaf and up the midrib, including on curled tips.
"""

from math import pi, tau, sin, cos
from random import Random

from forge import Carving, colors, shade, LEAF, LIGHT, SILK, MOSS, STONE, polar, V, X, Y, Z

GREEN = 0x195841
HONEY = 0xFBB72F
PALE = 0xFFFFD2


def bloom(name):
    return Carving(name + "Sprig")


def blade(
    m,
    where,
    angle,
    span,
    rise,
    arch,
    wide,
    base,
    edge,
    kind=LEAF,
    curl=0.0,
    lean=0.0,
    cut=0.0,
    steps=4,
    rounded=False,
):
    """A folded, cambered surface. Curl turns the margin in as the tip opens."""
    with m.at(where, angle):

        def patch(u, v):
            x = 2 * u - 1
            area = (0.041 + sin(v * pi) ** 0.58) * (0.631 + v * 0.682)
            if rounded:
                area += 0.537 * v**3
            h = rise * v + arch * 4 * v * (1 - v)
            fluted = (0.24 - 0.5 * cut) * abs(x) + 0.19 * x * sin(pi * v)
            skew = curl * (2 * v * v - v)
            return (
                lean * v * v + x * area * wide * cos(skew),
                h + area * wide * (fluted + x * sin(skew)),
                span * (v**1.29 + cut * v**4 * (0.56 - abs(x))),
            )

        def color(u, v):
            c = colors(base, edge, min(1.0, v**0.81))
            return shade(c, 0.86 + 0.176 * (1 - abs(u * 2 - 1)) + 0.11 * u)

        m.patch(2, steps, patch, color, kind, ao=lambda u, v: 0.67 + 0.33 * v)


def leaves(m, rng, base, edge, n=13, size=1.0, wide=0.046, at=V((0.0, -0.04, 0.0))):
    for i in range(n):
        a = 2.4 * i
        lo = i / n
        s = size * rng.uniform(0.83, 1.16)
        blade(
            m,
            at,
            a,
            0.37 * s * (1.0 - lo * 0.71),
            s * (0.084 + 0.322 * lo),
            0.114 * s,
            wide * s,
            base,
            shade(edge, rng.uniform(0.86, 1.18)),
            curl=rng.uniform(-1.0, 1.0),
            lean=rng.uniform(-0.054, 0.054),
            steps=3,
        )


def stamen(m, root, n, length, spread, tip=0.012, tint=HONEY):
    for i in range(n):
        a = i * 2.4
        v = 0.32 + 0.68 * i / n
        p = root + polar(a, spread * v, length * (1.21 - v * 0.39))
        m.tube(
            [root, root.lerp(p, 0.54) + Y * 0.018, p], [0.005, 0.004, 0.002], PALE, SILK, 3, caps=False
        )
        m.oval(p, (tip, tip * 1.22, tip), tint, LIGHT, 4, 2)


def flower(m, where, layers, base, rim, n, disk, rise, cup, wide, turn=0.0):
    for j in range(layers):
        s = 1.0 - 0.279 * j
        for i in range(n - j):
            ang = turn + i * tau / (n - j) + j * 2.4
            blade(
                m,
                where,
                ang,
                disk * s,
                rise + 0.063 * j + 0.021 * sin(ang * 3),
                cup * s,
                wide * s,
                base,
                colors(rim, base, j * 0.19),
                SILK,
                curl=0.456 * sin(ang * 3.677),
                cut=0.127,
                steps=4,
                rounded=True,
            )


def lily():
    m = bloom("AmberLily")
    leaves(m, Random(13), 0x222F28, 0xA48338, 21, 0.983, 0.026)
    for k in range(2):
        p = V((k * 0.202 - 0.069, 0.62 - 0.22 * k, 0.05 - 0.18 * k))
        m.tube([(0.0, -0.071, 0), p * 0.74 - X * 0.021, p], [0.018, 0.012, 0.009], 0x826E39, LEAF, 5)
        for j in range(5 - k):
            with m.at(p, j * tau / (5 - k), 1 - 0.11 * k):
                tip = V((0, 0.081, 0.106))
                m.tube([(0.0, 0.0, 0.0), tip], [0.023, 0.011], 0xCC2828, SILK, 4)
                for e in [-1, 1]:
                    blade(
                        m,
                        tip,
                        e * 0.836,
                        0.104,
                        -0.114,
                        0.091,
                        0.028,
                        0x901634,
                        0xFF4129,
                        SILK,
                        curl=e * 1.19,
                    )
                    blade(
                        m,
                        tip,
                        e * 0.29,
                        0.094,
                        -0.046,
                        0.089,
                        0.023,
                        0xB92227,
                        0xFF9E4D,
                        SILK,
                        lean=0.062 * e,
                    )
                stamen(m, tip, 3, 0.104, 0.098, 0.009)
    return [m]


def curled(name, bottom, tip, young, stone, hot):
    m = bloom(name)
    rng = Random(54)
    for j in range(7):
        with m.at((0, -0.067, 0), 2.401 * j, rng.uniform(0.7, 1.11)):

            def arc(t):
                return V(
                    (
                        0.132 * sin(2.8 * t) * sin(j),
                        0.84 * t - 0.52 * t * t + 0.036 * j * t,
                        0.107 * t + 0.46 * t * t,
                    )
                )

            m.tube(
                [arc(j / 5) for j in range(6)],
                [0.015, 0.013, 0.012, 0.01, 0.007, 0.003],
                bottom,
                LEAF,
                4,
                caps=False,
            )
            for i in range(7):
                u = 0.21 + 0.109 * i
                for side in (-1, 1):
                    t = u + 0.018 * side
                    p = arc(t)
                    length = 0.184 * (sin(t * pi) ** 0.5) * (1.0 - 0.417 * t)
                    blade(
                        m,
                        p,
                        side * 1.06,
                        length,
                        (0.65 - t) * 0.121,
                        0.025,
                        length * 0.24,
                        bottom,
                        colors(tip, young, t * 0.66),
                        LIGHT if hot and t > 0.72 else LEAF,
                        lean=0.024 * side,
                        steps=2,
                    )
    for i in range(3):
        with m.at(polar(i * 2.4, 0.099), 2.4 * i, 1 - i * 0.11):
            path = [V((0, -0.06, 0)), V((0, 0.28, -0.059))]
            for j in range(11):
                a = -1.13 + j * 0.538
                path.append(
                    V((0, 0.55 + (0.097 - j * 0.006) * sin(a), 0.114 - (0.123 - j * 0.009) * cos(a)))
                )
            m.tube(
                path, [0.021] + [0.013] * 11 + [0.018], lambda u, v: colors(bottom, young, v), LEAF, 5
            )
            m.oval(path[-1], 0.026, young, LIGHT if hot else SILK, 6, 3)
    for j in range(4):
        m.oval(
            polar(j * 2.4, 0.189, 0.018),
            (0.131, 0.061 + 0.027 * j, 0.147),
            shade(stone, 0.81 + 0.087 * j),
            STONE if hot else MOSS,
            6,
            3,
            smooth=False,
        )
    return [m]


def fern():
    return curled("WhorlFern", 0x0C3928, 0x55A636, 0xDDE869, 0x557547, False)


def embers():
    return curled("EmberFern", 0x381731, 0xD82B29, 0xFFA43C, 0x473132, True)


def lotus():
    m = bloom("SilkLotus")
    for i in range(5):
        with m.at((0, -0.024, 0), i * 2.4, 0.717 + 0.377 * abs(cos(i))):
            p = V((0.06, 0.251 - 0.127 * sin(i * 1.426), 0.33))
            m.tube([(0, 0, 0), p * 0.633 - X * 0.052, p], [0.012, 0.01, 0.008], GREEN, LEAF, 4)

            def fishbone(u, v):
                a = 0.19 + (tau - 0.38) * u
                return p + polar(
                    a,
                    0.262 * v,
                    0.089 * v * v
                    + (0.032 * sin(a * 4) + 0.028 * cos(6 * a)) * v * v
                    + 0.114 * v * cos(a),
                )

            m.patch(
                16,
                3,
                fishbone,
                lambda u, v: shade(colors(0x105749, 0x87C77D, v), 0.914 + 0.122 * cos(8 * tau * u)),
                LEAF,
            )
    for i in range(2):
        p = V((-0.18 + i * 0.24, 0.63 - i * 0.166, -0.162 + i * 0.27))
        m.tube([(0, -0.04, 0), p * 0.632 + Z * 0.057, p], [0.022, 0.018, 0.012], GREEN, LEAF, 5)
        with m.at(p, i, 1.0 - i * 0.317):
            flower(m, V((0.0, 0.0, 0.0)), 3, 0xFFF5C4, 0xEC5996, 9, 0.196, 0.06, -0.036, 0.079)
            m.oval((0.0, 0.076, 0.0), (0.054, 0.033, 0.054), HONEY, SILK, 9, 3)
            stamen(m, V((0.0, 0.0, 0.0)), 10, 0.12, 0.067, 0.009)
    return [m]


def peony():
    m = bloom("CapePeony")
    leaves(m, Random(51), 0x213B29, 0x6D9853, 24, 1.612, 0.076)
    for j in range(3):
        p = polar(j * 2.4, 0.212, 0.51 + 0.138 * cos(2.1 * j))
        m.tube([(0, -0.04, 0), p * 0.64 + Z * 0.047, p], [0.021, 0.014, 0.011], GREEN, LEAF, 5)
        with m.at(p, j, 1.0 - j * 0.136):
            flower(m, V((0.0, 0.0, 0.0)), 3, 0xA11B55, 0xFFB8AF, 10, 0.247, 0.043, -0.041, 0.091)
            stamen(m, V((0.0, 0.0, 0.0)), 11, 0.146, 0.073, 0.016)
    return [m]


def plume():
    m = bloom("GoldenReed")
    rng = Random(9)
    leaves(m, rng, 0x573D2B, 0xD1BE69, 21, 1.517, 0.029)
    for i in range(5):
        with m.at((0, -0.06, 0), i * 2.4, rng.uniform(0.78, 1.24)):
            base = V((0, 0.61, 0.141))
            p = base + V((0, 0.346, 0.08))
            m.tube(
                [(0.0, 0.0, 0.0), base * 0.53 + Z * 0.037, base, p],
                [0.013, 0.01, 0.008, 0.003],
                0xC5985B,
                LEAF,
                4,
            )
            for j in range(12):
                blade(
                    m,
                    base.lerp(p, j / 13),
                    2.4 * j,
                    0.081 - 0.0047 * j,
                    0.132,
                    0.016,
                    0.017,
                    0xB78551,
                    0xFFF9E5,
                    SILK,
                    lean=0.014 * sin(i),
                    steps=2,
                )
    return [m]


def iris():
    m = bloom("SpringIris")
    leaves(m, Random(128), 0x174351, 0x74A568, 18, 1.221, 0.041)
    for i in range(3):
        top = polar(i * 2.4, 0.177, 0.53 - 0.136 * cos(i * 2))
        m.tube([(0, -0.059, 0), top * 0.65 + Z * 0.046, top], [0.014, 0.011, 0.008], 0x46795F, LEAF, 5)
        with m.at(top, i, 1.0 - i * 0.13):
            for j in range(3):
                a = tau * j / 3
                blade(
                    m,
                    V((0.0, 0.0, 0.0)),
                    a,
                    0.171,
                    -0.057,
                    0.083,
                    0.066,
                    0xFFD685,
                    0x665DE4,
                    SILK,
                    cut=0.141,
                    rounded=True,
                )
                blade(m, Y * 0.004, a, 0.109, 0.022, 0.074, 0.011, HONEY, 0xFFF5C6, LIGHT)
                blade(
                    m,
                    V((0.0, 0.0, 0.0)),
                    a + 1,
                    0.064,
                    0.154,
                    0.026,
                    0.052,
                    0x7056C9,
                    0xE2BFFF,
                    SILK,
                    curl=0.73,
                    rounded=True,
                )
    return [m]


def orchid():
    m = bloom("BlueOrchid")
    leaves(m, Random(94), 0x0F2045, 0x287F9F, 17, 1.479, 0.043)
    for j in range(3):
        with m.at((0, -0.051, 0), 2.4 * j, 0.847 + 0.171 * cos(4 * j)):

            def arc(t):
                return V((0.057 * sin(4.0 * t), 1.41 * t - 0.588 * t * t, 0.384 * t * t * t))

            m.tube(
                [arc(j / 6) for j in range(7)],
                [0.017, 0.016, 0.015, 0.012, 0.011, 0.009, 0.006],
                0x28526D,
                LEAF,
                5,
            )
            for i in range(7):
                with m.at(arc(0.543 + i * 0.074), i * 2.4, 1.0 - 0.076 * i):
                    for e in [-1, 1]:
                        blade(
                            m,
                            V((0.0, 0.0, 0.0)),
                            e * 1.05,
                            0.093,
                            0.048,
                            0.009,
                            0.043,
                            0x4B38BB,
                            0x59DCFF,
                            SILK,
                            rounded=True,
                            steps=3,
                        )
                        blade(
                            m,
                            V((0.0, 0.0, 0.0)),
                            e * 0.673,
                            0.076,
                            -0.017,
                            0.007,
                            0.026,
                            0x218ADB,
                            0xDCD5FF,
                            SILK,
                            steps=3,
                        )
                    m.oval((0, 0.019, 0.046), (0.019, 0.018, 0.028), 0x93F6FF, LIGHT, 4, 2)
    return [m]


def snowstar():
    m = bloom("SnowStar")
    leaves(m, Random(26), 0x173854, 0x66B3AD, 16, 0.962, 0.064)
    for j in range(3):
        p = polar(j * 2.4, 0.148, 0.326 + 0.117 * cos(4 * j))
        m.tube([(0, -0.051, 0), p * 0.67 + Z * 0.056, p], [0.018, 0.012, 0.009], 0x2A6A77, LEAF, 4)
        with m.at(p, j, 1.0 - 0.173 * j):
            for i in range(8):
                blade(
                    m,
                    V((0.0, 0.0, 0.0)),
                    i * tau / 8,
                    0.172,
                    0.029,
                    -0.02,
                    0.066,
                    0x357FB6,
                    0xFBFFFF,
                    SILK,
                )
                blade(
                    m,
                    V((0.0, 0.0, 0.0)),
                    i * tau / 8 + 0.391,
                    0.129,
                    0.083,
                    0.0,
                    0.033,
                    0x2559BF,
                    0x93E7FF,
                    SILK,
                )
            m.tube(
                [(0, 0, 0), (0, 0.083, 0), (0, 0.154, 0)],
                [0.034, 0.051, 0.001],
                0x63E2FF,
                LIGHT,
                6,
                smooth=False,
            )
            stamen(m, V((0.0, 0.0, 0.0)), 7, 0.081, 0.083, 0.011, 0xFADB8A)
    return [m]


KIT = {
    "AmberLily": lily,
    "WhorlFern": fern,
    "SilkLotus": lotus,
    "CapePeony": peony,
    "GoldenReed": plume,
    "SpringIris": iris,
    "BlueOrchid": orchid,
    "SnowStar": snowstar,
    "EmberFern": embers,
}
