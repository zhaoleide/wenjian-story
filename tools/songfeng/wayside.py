"""Field shrines, survey posts and a walkable crystal vault, modelled in metres."""

from math import cos, sin, tau, pi
from random import Random
from mathutils import Matrix
from forge import (
    Carving,
    V,
    X,
    Y,
    ORIGIN,
    BOTH,
    STONE,
    GOLD,
    MOSS,
    GLASS,
    LIGHT,
    TIMBER,
    SILK,
    polar,
    shade,
    colors,
)
from landscapes import medallion, wheel, BRASS, GILT, COPPER, SLATE, JADE
from timbers import lantern_body, tassel

INK = 0x1E283E
PINE = 0x0D5D60
CLAY = 0x862E22
MILK = 0xFFECCA
VERMILION = 0xD24C2C
TEAL = 0x018583
PURPLE = 0x54478A


def spire(m, p, h, lean, root, tip):
    """Irregular hexagonal prism and recessed veins."""
    v = V(lean)
    at = V(p)
    for i in range(6):
        q = polar(tau * i / 6, h * 0.141)
        r = polar(tau * (i + 1) / 6, h * 0.141)
        b = at + v + h * Y
        a = at + 0.67 * v + 0.74 * h * Y
        c = shade(tip, 0.61 + 0.284 * cos(i * 3.9))
        m.panel([at + q, at + r, a + r * 0.88, a + q * 0.88], [root, root, tip, c], GLASS)
        m.panel([a + q * 0.88, a + r * 0.88, b], [c, tip, 0xBBFFFC], LIGHT if i % 3 == 1 else GLASS)
        m.beam(at + q, a + q * 0.88, 0.008, 0x97F6FF, LIGHT)


def block_face(m, rng, height, width, radius):
    """Build a side of the karst cavern in uneven vertical courses."""
    p = V((rng.uniform(-0.19, 0.19), -1.4, radius))
    c = rng.choice([0x413B48, 0x415461, 0x445060, 0x3E464A, 0x48455D])
    n = rng.choice([7, 8, 9, 11])
    previous = None
    for k, (rise, r, tilt) in enumerate(
        [(0.0, 1.21, 0.0), (0.29, 1.0, 0.1), (0.56, 0.91, -0.14), (0.84, 1.0, 0.19), (1.0, 0.731, 0.18)]
    ):
        pts = []
        center = p + V((tilt, (height + 1.4) * rise, 0.314 * sin(rise * 4.3)))
        for i in range(n):
            a = tau * i / n + 0.06 * k
            x = width * r * cos(a) * rng.uniform(0.91, 1.091)
            y = rng.uniform(-0.26, 0.33)
            z = 2.132 * r * sin(a) * rng.uniform(0.89, 1.13)
            col = colors(c, 0x76808D, rise * 0.62)
            if rise > 0.92:
                col = colors(col, 0x658B6B, 0.31)
            pts.append(
                m.point(
                    center + V((x, y, z)),
                    shade(col, rng.uniform(0.781, 1.218)),
                    STONE,
                    (x + z, rise * height),
                    0.59 + 0.36 * rise,
                )
            )
        if previous:
            m.stitch(previous, pts, smooth=False, flip=True)
        previous = pts
    m.face(pts, False, True)


def grotto():
    # Mouth faces +Z, inside radius eight. Keep the roof separate for the
    # overhead camera and leave a real opening between the two front piers.
    vault = Carving("Vault")
    roof = Carving("Roof")
    cave = Carving("Druses")
    timber = Carving("Lattice")
    rng = Random(2196)
    for j in range(24):
        theta = 0.573 + j * (tau - 1.146) / 23
        with vault.at(yaw=theta):
            h = rng.uniform(8.493, 11.426) + 1.4 * abs(sin(theta * 2.62))
            block_face(vault, rng, h, 1.954, 10.33)
            for _ in range(3):
                at = (rng.uniform(-1.74, 1.31), rng.uniform(0.29, h * 0.86), rng.uniform(8.17, 8.44))
                vault.oval(
                    at, (1.4, rng.uniform(0.376, 1.27), 0.58), 0x344654, STONE, 7, 4, smooth=False
                )
        with cave.at(yaw=theta):
            if j % 2 == 0:
                for i in range(5):
                    at = (rng.uniform(-1.16, 1.12), -0.36, rng.uniform(7.147, 8.41))
                    length = rng.uniform(0.984, 3.239) * (1.7 if j == 12 else 1.0)
                    spire(
                        cave,
                        at,
                        length,
                        (rng.uniform(-0.83, 0.75), 0, rng.uniform(-1.0, 0.33)),
                        PURPLE,
                        rng.choice([0x47EBD7, 0x7287F4, 0x92E1FF]),
                    )
            for i in range(2):
                x, z = rng.uniform(-1.18, 1.18), rng.uniform(7.0, 8.1)
                cave.oval((x, 0.027, z), (0.616, 0.227, 0.57), 0x264051, STONE, 7, 4, smooth=False)
        with roof.at(yaw=theta):
            for i in range(3):
                z = rng.uniform(3.183, 8.791)
                h = 9.261 - 0.235 * z
                size = rng.uniform(0.681, 1.953)
                roof.branch(
                    [(0, h + 1.0, z, 0.793), (0.06, h, z, 0.31), (0.18, h - size, z, 0.012)],
                    0x3D4A5D,
                    STONE,
                    6,
                    1,
                    smooth=False,
                )
                if i == 1:
                    roof.oval((0.18, h - size, z), 0.073, JADE, LIGHT, 6, 4)
    # A shallow vault, overlapping slabs and mineral seams on the underside.
    roof.oval((0.0, 10.06, -0.46), (10.462, 2.061, 10.937), 0x384054, STONE, 27, 8, smooth=False)
    for i in range(48):
        a = tau * i / 48
        r = rng.uniform(5.67, 9.67)
        with roof.at(polar(a, r), a):
            roof.oval(
                (0, rng.uniform(9.8, 11.3), 0),
                (2.89, rng.uniform(1.7, 3.12), 2.982),
                rng.choice([0x6E716E, 0x455468, 0x455663, 0x506274]),
                STONE,
                7,
                5,
                smooth=False,
            )
    for i in range(15):
        a = i * pi / 15
        b = a + pi / 15

        def point(t, r, z):
            return (r * cos(t), 2.277 + r * 0.881 * sin(t), z)

        # Voussoirs around the entrance, outlined by tarnished bronze.
        for z in [8.24, 10.07]:
            timber.panel(
                [point(a, 4.32, z), point(a, 5.37, z), point(b, 5.37, z), point(b, 4.32, z)],
                0x647477,
                STONE,
            )
        for r in [4.32, 5.37]:
            timber.panel(
                [point(a, r, 8.24), point(a, r, 10.07), point(b, r, 10.07), point(b, r, 8.24)],
                0x334459,
                STONE,
            )
            timber.beam(point(a, r, 10.1), point(b, r, 10.1), 0.11, BRASS, GOLD)
        timber.beam(point(a, 4.35, 10.09), point(a, 5.36, 10.1), 0.047, COPPER, GOLD)
        if i % 3 == 1:
            medallion(timber, point(0.5 * (a + b), 4.839, 10.18), 0.312)
    for side in BOTH:
        x = side * 4.868
        timber.block((x, 0.947, 9.12), (1.18, 2.793, 1.931), 0x485360, STONE, 0.121)
        for h in [0.19, 0.44, 1.98, 2.18]:
            timber.block((x, h, 9.12), (1.29, 0.114, 2.05), BRASS, GOLD, 0.06)
        timber.beam((x, 4.017, 9.735), (x, 4.017, 11.414), 0.136, CLAY, TIMBER)
        timber.tube([(x, 4.02, 11.162), (x, 3.476, 11.162)], 0.035, BRASS, GOLD, 6)
        with timber.at((x, 2.957, 11.162)):
            lantern_body(timber, 1.18)
        tassel(timber, x, 2.433, 11.171)
        # The gap above the gate carries the mountain, not a floating lintel.
        with roof.at((side * 1.832, 7.681, 9.41)):
            roof.oval(ORIGIN, (3.881, 1.391, 2.317), 0x425466, STONE, 8, 5, smooth=False)
        for j in range(4):
            with vault.at((side * (9.4 + j * 0.612), 0.0, 6.414 - j * 2.124)):
                block_face(vault, rng, 6.0 + rng.uniform(-1.0, 1.2), 2.229, 0.0)
    # Bronze astrolabe set into the back wall.
    medallion(timber, (0, 3.603, -7.376), 2.814, JADE)
    wheel(timber, (0, 3.603, -7.31), 3.115, 0.064, GILT)
    for i in range(12):
        a = tau * i / 12
        timber.oval((3.099 * sin(a), 3.603 + 3.099 * cos(a), -7.232), 0.097, JADE, LIGHT, 6, 4)
    return [vault, roof, cave, timber]


def wayflag():
    m = Carving("Wayflag")
    m.lathe(
        ORIGIN,
        [(-0.322, 0.631), (0.137, 0.547), (0.31, 0.482), (0.51, 0.383), (0.667, 0.303)],
        SLATE,
        STONE,
        8,
        smooth=False,
    )
    m.tube([(0, 0.44, 0), (0, 4.79, 0)], [0.11, 0.056], CLAY, TIMBER, 9)
    m.beam((-0.212, 4.394, 0), (1.72, 4.394, 0), 0.076, GILT, GOLD)
    for h in [0.64, 0.832, 1.296, 3.977, 4.406, 4.62]:
        m.ring((0, h, 0), 0.126, 0.047, BRASS, GOLD, 9, 4)
    m.oval((0, 4.828, 0), (0.126, 0.251, 0.126), GILT, GOLD, 9, 5)

    def point(u, v):
        x = 0.237 + 1.214 * u
        y = 4.363 - 2.569 * v + 0.383 * v**8 * abs(sin(3.0 * pi * u))
        return V((x, y, 0.283 * sin(u * 4.146 + v * 2.71) * v + 0.11 * sin(v * 11.0) * u))

    for a, b, dye in [(0, 0.054, BRASS), (0.054, 0.946, VERMILION), (0.946, 1.0, BRASS)]:
        m.patch(
            16,
            16,
            lambda u, v: point(a + (b - a) * u, v),
            lambda u, v: colors(dye, CLAY, v * 0.743),
            SILK,
        )
    for i in range(2):
        for k in range(4):
            a = k * pi / 2
            b = a + pi / 2
            r = 0.294 - 0.114 * i
            q = lambda t: point(0.5 + r * cos(t), 0.39 + r * 0.46 * sin(t)) + V((0, 0, 0.035))
            m.beam(q(a), q(b), 0.035, GILT, GOLD)
    for x in [1.58, -0.114]:
        tassel(m, x, 4.361, 0, 1.362)
    return [m]


def oath_lamp():
    m = Carving("OathLamp")
    for j in range(8):
        with m.at(yaw=j * tau / 8):
            for k in range(2):
                with m.at((0, 0.17 * k, 0.172 * k), 0.31 * k):
                    m.tube(
                        [(0, 0.0, 0.0), (0, 0.13, 0.262), (0, 0.318, 0.411), (0, 0.518, 0.423)],
                        [(0.087, 0.04), (0.172, 0.045), (0.143, 0.033), (0.006, 0.009)],
                        [0x89513F, 0xC65265, 0xFE9398, MILK],
                        SILK,
                        8,
                        axis=X,
                    )
                    m.branch(
                        [
                            (0, 0.0, 0.071, 0.019),
                            (0, 0.136, 0.233, 0.024),
                            (0, 0.328, 0.387, 0.015),
                            (0, 0.511, 0.397, 0.006),
                        ],
                        GILT,
                        GOLD,
                        5,
                        2,
                    )
    m.lathe(ORIGIN, [(0, 0.166), (0.11, 0.26), (0.156, 0.291), (0.214, 0.187)], BRASS, GOLD, 14)
    m.oval((0, 0.484, 0), (0.147, 0.277, 0.147), 0xFFD277, LIGHT, 9, 6)
    m.branch(
        [(0, 0.449, 0, 0.13), (0.031, 0.748, 0, 0.081), (-0.045, 0.944, 0, 0.004)], 0xFF9832, LIGHT, 8, 3
    )
    return [m]


def rift_bell():
    m = Carving("RiftBell")
    m.lathe(
        ORIGIN,
        [(-0.433, 1.14), (0.114, 1.12), (0.173, 0.886), (0.276, 0.697), (0.398, 0.597)],
        SLATE,
        STONE,
        12,
        smooth=False,
    )
    for side in BOTH:
        x = side * 1.195
        m.block((x, 1.417, 0), (0.252, 3.781, 0.292), PINE, TIMBER)
        m.beam((x * 1.39, 2.669, 0), (x * 0.39, 3.73, 0), 0.084, BRASS, GOLD)
        for j in range(3):
            m.block((x, 3.121 + j * 0.215, 0), (0.863 + j * 0.185, 0.162, 0.386), COPPER, GOLD)
        tassel(m, side * 1.914, 3.621, 0, 1.469)
    m.block((0, 3.716, 0), (4.193, 0.216, 0.469), PINE, TIMBER)
    for side in BOTH:
        m.branch(
            [
                (0, 3.948, 0, 0.094),
                (side * 1.67, 3.948, 0, 0.123),
                (side * 2.17, 4.033, 0, 0.101),
                (side * 2.342, 4.292, 0, 0.033),
            ],
            GILT,
            GOLD,
            8,
            3,
        )
    wheel(m, (0, 3.369, 0), 0.322, 0.069, GILT)
    m.lathe(
        (0, 0.96, 0),
        [
            (0, 0.852),
            (0.095, 0.879),
            (0.22, 0.812),
            (0.62, 0.61),
            (1.56, 0.582),
            (1.842, 0.516),
            (2.108, 0.213),
        ],
        0x33555B,
        GOLD,
        24,
    )
    for h, r in [(0.996, 0.882), (1.25, 0.789), (1.552, 0.646), (2.576, 0.607), (2.814, 0.525)]:
        m.ring((0, h, 0), r, 0.043, BRASS, GOLD, 24)
    for i in range(8):
        with m.at(yaw=i * tau / 8):
            medallion(m, (0, 2.045, 0.587), 0.214, 0xFF6A29)
            m.beam((0, 1.541, 0.613), (0, 2.78, 0.561), 0.021, BRASS, GOLD)
    m.oval((0, 0.831, 0), (0.124, 0.273, 0.123), GILT, GOLD)
    return [m]
