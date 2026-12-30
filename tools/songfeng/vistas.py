"""Hand-built stage pieces for the mortal cities and hinterland.
Entry points return separate local pivots for active water, cloth and bells.
All static detailing for a prop is baked into one draw in Blender.
"""

from math import pi, tau, sin, cos
from mathutils import Matrix
from forge import (
    Carving,
    V,
    X,
    Y,
    Z,
    BOTH,
    TIMBER,
    LIGHT,
    GOLD,
    STONE,
    GLAZE,
    SILK,
    PAINT,
    GLASS,
    TILE,
    shade,
    colors,
    polar,
)
from timbers import roof, lattice

BEAM = 0x452024
RED = 0xAB3122
BLACK = 0x1B2331
BEVEL = 0xC8752D
GILT = 0xEFA944
EDGE = 0xFFE298
ROPE = 0x975D39
MINT = 0x37B8A5
IVORY = 0xFFF0CF
SPARK = 0xFFB352
SLATE = 0x485469
BLUE = 0x254960


def rot(a, axis="Z"):
    return Matrix.Rotation(a, 3, axis)


def lamp(m, pos, amount):
    with m.at(pos, scale=amount):
        # Silk ribs, brass finial and a tassel, all part of the same mesh.
        shape = [(-0.71, 0.11), (-0.46, 0.16), (-0.31, 0.35), (0, 0.428), (0.312, 0.33), (0.46, 0.21)]
        m.lathe((0, 0, 0), shape, lambda u, v: colors(RED, 0xFFA234, 1 - abs(2 * v - 1)), LIGHT, 10)
        for y in [-0.451, 0.423]:
            m.lathe((0, y, 0), [(-0.072, 0.255), (0.0, 0.283), (0.118, 0.216)], BEVEL, GOLD, 8)
        for i in range(5):
            with m.at(yaw=i * tau / 5):
                m.tube([(0, y, z + 0.007) for y, z in shape[1:]], 0.012, BEAM, TIMBER, 4, caps=False)
        m.tube([(0, -0.61, 0), (0, -0.795, 0), (0.031, -1.09, 0)], [0.024, 0.083, 0.063], RED, SILK, 6)
        m.oval((0, -0.71, 0), 0.062, EDGE, GOLD, 6, 3)


def sill(m, p, w, h, tint):
    with m.at(p):
        m.block((0, 0, 0), (w, 0.231, 0.24), BEAM, TIMBER, 0)
        m.block((0, h, 0), (w, 0.163, 0.171), tint, TIMBER, 0)
        n = max(3, round(w / 1.37))
        for i in range(n + 1):
            x = w * (i / n - 0.5)
            m.block((x, h * 0.58, 0), (0.162, h * 1.16, 0.153), tint, TIMBER, 0)
            m.oval((x, h * 1.187, 0), 0.113, BEVEL, GOLD, 6, 3)
            if i < n:
                m.beam((x, h * 0.51, 0), (x + w * 0.5 / n, h * 0.786, 0), 0.052, GILT, GOLD)
                m.beam((x + w * 0.5 / n, h * 0.786, 0), (x + w / n, h * 0.51, 0), 0.052, GILT, GOLD)


def plaque(m, center, r, paint=BLUE, stone=MINT, rays=8):
    with m.at(center, scale=r, rotation=rot(pi * 0.5, "X")):
        m.lathe((0, 0, 0), [(-0.13, 0.91), (0.0, 1.0), (0.113, 0.946)], paint, TILE, 32)
        m.ring((0, 0.109, 0), 0.908, 0.041, GILT)
        m.ring((0, 0.118, 0), 0.539, 0.018, BEVEL)
        m.oval((0, 0.149, 0), (0.232, 0.149, 0.232), stone, LIGHT, 10, 4)
        for j in range(rays):
            with m.at(yaw=tau * j / rays):
                m.branch(
                    [
                        (0, 0.14, 0.211, 0.017),
                        (0.135, 0.159, 0.389, 0.096),
                        (0.085, 0.144, 0.642, 0.072),
                        (0, 0.122, 0.842, 0.001),
                    ],
                    lambda u, v: colors(GILT, EDGE, v),
                    GOLD,
                    5,
                    2,
                    axis=X,
                )
                m.oval((0.261, 0.123, 0.688), 0.047, stone, GLASS, 5, 3)


def pavilion(m, where, scale, paint=RED, spire=False, snow=False):
    with m.at(where, scale=scale):
        for h, w, c in [(-0.132, 4.55, SLATE), (0.13, 4.26, BLACK), (0.212, 4.49, GILT)]:
            m.block((0, h, 0), (w, 0.239, w - 0.418), c, STONE if c != GILT else GOLD)
        for d in BOTH:
            for e in BOTH:
                m.lathe(
                    (1.682 * d, 0, 1.531 * e),
                    [
                        (0.281, 0.181),
                        (0.554, 0.179),
                        (0.617, 0.109),
                        (2.613, 0.103),
                        (2.944, 0.176),
                        (3.31, 0.169),
                    ],
                    paint,
                    TIMBER,
                    8,
                )
                m.ring((d * 1.682, 2.53, e * 1.531), 0.114, 0.032, GILT, count=10, sides=4)
                lamp(m, (d * 1.938, 2.784, e * 1.911), 0.511)
        for k in range(4):
            with m.at(yaw=k * pi / 2):
                for y, s, clr in [(3.222, 0.404, paint), (3.403, 0.118, EDGE), (2.947, 0.063, GILT)]:
                    m.block((0, y, 1.491), (3.94, s, 0.227), clr, TIMBER if clr == paint else GOLD, 0)
                if k != 0:
                    lattice(m, (0, 1.66, 1.367), 2.74, 1.792, 8, True)
                for d in BOTH:
                    m.beam((d * 1.502, 2.38, 1.523), (d * 0.77, 3.157, 1.526), 0.125, paint)
                    m.block((1.585 * d, 3.297, 1.692), (0.35, 0.194, 1.327), paint, TIMBER, 0)
        sill(m, (0, 0.37, 1.791), 3.283, 0.69, paint)
        roof(m, (0, 3.449, 0), 2.873, 2.653, 1.573, 0.016 if spire else 1.286, 0.793, False, True)
        if snow:
            for i in range(4):
                with m.at(yaw=pi * 0.5 * i):

                    def bank(u, v):
                        dx = 2 * u - 1
                        return (
                            dx * (2.87 - 0.17 * (i % 2)) * (1 - v),
                            3.56
                            + 1.572 * (0.43 * v + 0.57 * v * v)
                            + 0.793 * (1 - v) ** 1.8 * abs(dx) ** 4.1
                            + 0.071 * sin(6.38 * u + v),
                            (2.653 + 0.17 * (i % 2)) * (1 - v),
                        )

                    m.patch(
                        15,
                        4,
                        lambda u, v: bank(u, v * 0.99),
                        lambda u, v: colors(0x94B5CF, 0xE6F7FF, v + 0.19),
                        PAINT,
                    )
        if spire:
            m.lathe(
                (0, 5.0, 0),
                [
                    (-0.1, 0.164),
                    (0.112, 0.292),
                    (0.3, 0.11),
                    (0.417, 0.233),
                    (0.636, 0.09),
                    (1.328, 0.009),
                ],
                GILT,
                GOLD,
                8,
            )
        else:
            plaque(m, (0, 3.162, 1.691), 0.395)


def mill():
    m = Carving("Mill")
    center = (0, 4.418, 0.846)
    wheel = Carving("Waterwheel", center)
    for side in BOTH:
        for t in BOTH:
            m.beam(
                (side * 2.318, -0.853, center[2] + t * 1.17),
                (0, 4.869, center[2] + t * 1.17),
                0.373,
                BEAM,
            )
            m.block((0, 4.416, center[2] + t * 1.191), (1.32, 0.583, 0.411), RED)
        m.beam((side * 2.83, 0.268, -1.92), (side * 0.49, 4.421, -0.232), 0.272, ROPE)
    m.block((0, -0.445, 0), (6.7, 0.928, 4.36), SLATE, STONE)
    with wheel.at(center, rotation=rot(pi * 0.5, "X")):
        wheel.lathe(
            (0, 0, 0),
            [
                (-1.68, 0.257),
                (-0.53, 0.38),
                (-0.42, 0.721),
                (0.613, 0.721),
                (0.78, 0.421),
                (1.679, 0.269),
            ],
            BEAM,
            TIMBER,
            16,
        )
        for d in BOTH:
            for r, gauge, col in [
                (1.18, 0.093, GILT),
                (3.541, 0.129, BEAM),
                (3.718, 0.051, GILT),
                (3.979, 0.123, ROPE),
            ]:
                wheel.ring((0, d * 0.567, 0), r, gauge, col, GOLD if col == GILT else TIMBER, 48, 6)
        for i in range(32):
            with wheel.at(yaw=tau * i / 32):
                for d in BOTH:
                    if i % 2 == 0:
                        wheel.beam(
                            (0.053, 0.426 * d, 0.412), (-0.117, 0.569 * d, 4.149), 0.149, 0x954432
                        )
                    wheel.beam((0.011, d * 0.571, 3.313), (0.213, d * 0.571, 4.267), 0.105, ROPE)
                    wheel.oval((0.106, d * 0.667, 3.628), 0.076, GILT, GOLD, 5, 3)
                with wheel.at((0.094, 0, 4.041), -0.229):
                    wheel.block((0, 0, 0), (0.183, 1.372, 0.579), 0x754026, TIMBER, 0)
                    wheel.block((0, 0, 0), (0.227, 1.384, 0.046), GILT, GOLD, 0)
    plaque(wheel, (0, center[1], center[2] + 1.67), 0.819)
    pavilion(m, (-6.933, 0.183, -0.551), 1.03, 0x5F3621)
    for x in [-8.11, -5.39, 4.9]:
        for d in BOTH:
            m.block((x, -0.703, 1.31 * d), (0.322, 2.554, 0.341), BEAM, TIMBER, 0)
    for x in [-4.21, 5.519]:
        m.block((x, 0.177, -0.719), (3.598, 0.236, 2.472), BEAM, TIMBER)
        sill(m, (x, 0.372, -1.887), 3.422, 0.802, RED)
    return [m, wheel]


def barge():
    m = Carving("PaintedHull")

    # A swept rocker with two levels of eaves and a raked stern lantern.
    def side(u, v, d):
        t = 2 * u - 1
        rise = abs(t) ** 3.83
        return (
            t * (8.35 + 0.53 * v),
            0.913 + 0.817 * rise + 1.42 * rise * rise - v * 1.819,
            d * ((2.347 - 0.59 * v) * (1 - 0.976 * rise)),
        )

    for d in BOTH:
        m.patch(
            36,
            6,
            lambda u, v: side(u, v, d),
            lambda u, v: colors(0x923533, 0x211D23, v * 0.96),
            TIMBER,
            flip=d < 0,
        )
        for level, r, tone, paint in [
            (0, 0.154, RED, TIMBER),
            (0.13, 0.052, GILT, GOLD),
            (0.732, 0.061, BEVEL, GOLD),
        ]:
            m.tube([side(i / 40, level, d) for i in range(41)], r, tone, paint, 6)
        for k in range(-6, 7):
            u = 0.5 + k * 0.061
            m.beam(side(u, 0.142, d), side(u, 0.852, d), 0.067, ROPE, TIMBER)
            x, y, z = side(u, 0.39, d)
            m.oval((x, y, z), (0.098, 0.104, 0.096), GILT, GOLD, 6, 3)
        m.tube(
            [(d * 7.4, 2.083, 0), (d * 8.113, 2.71, 0), (d * 8.574, 4.68, 0), (d * 7.539, 4.341, 0)],
            [(0.52, 0.623), (0.369, 0.522), (0.231, 0.308), (0.046, 0.145)],
            BEVEL,
            GOLD,
            8,
        )
        sill(m, (0, 1.04, d * 2.317), 9.18, 0.93, RED)
        lamp(m, (d * 7.63, 4.0, 0), 0.711)
        for j in range(4):
            x = j * 2.18 - 3.26
            with m.at((x, 2.496, d * 1.741), 0 if d > 0 else pi):
                lattice(m, (0, 0, 0), 1.779, 1.572, 7)
                m.lathe(
                    (1.054, -1.451, 0),
                    [(0.0, 0.16), (0.19, 0.117), (2.927, 0.117), (3.191, 0.169)],
                    RED,
                    TIMBER,
                    8,
                )
                lamp(m, (0.0, 3.902 - 2.496, 0.526), 0.583)
        for j in range(4):
            m.beam(
                (d * 4.375, 1.147, -1.31 + j * 0.823), (d * 4.376, 4.146, -1.31 + j * 0.823), 0.172, RED
            )
    m.patch(36, 1, lambda u, v: side(u, 0.0, 2 * v - 1), 0x916048, TIMBER)
    m.patch(36, 1, lambda u, v: side(u, 1.0, 2 * v - 1), BEAM, TIMBER, flip=True)
    m.block((0, 2.62, 0), (8.611, 3.06, 3.271), BEAM, TIMBER)
    roof(m, (0, 4.181, 0), 5.813, 2.824, 1.211, 3.24, 0.633, False, True)
    pavilion(m, (-0.95, 5.017, 0), 0.721, 0x9C2C27)
    for d in BOTH:
        for z in BOTH:
            m.branch(
                [
                    (d * 5.2, 1.142, z * 1.62, 0.083),
                    (d * 5.18, 6.45, z * 1.62, 0.056),
                    (d * 5.18, 7.328, z * 1.62, 0.015),
                ],
                BEAM,
                TIMBER,
                6,
                1,
            )
            m.oval((d * 5.18, 6.821, z * 1.62), 0.146, GILT, GOLD, 8, 4)
            m.patch(
                13,
                6,
                lambda u, v: (
                    d * (5.18 + u * 2.246),
                    6.629 - 0.493 * v - 0.732 * u + 0.13 * sin(u * tau),
                    z * 1.62 + 0.392 * u * cos(u * tau * 1.32 + 0.25 * v),
                ),
                lambda u, v: GILT if v in (0.0, 1.0) else 0xDB4361,
                SILK,
            )
    return [m]


def sunburst(m, p, r, gem, n=12, tint=BLUE):
    # Print both faces of a sun wheel with a hollow centre.
    with m.at(p, scale=r, rotation=rot(pi * 0.5, "X")):
        for z in BOTH:
            m.ring((0, z * 0.038, 0), 1.0, 0.034, BEVEL, GOLD, 48, 5)
            m.ring((0, z * 0.038, 0), 0.851, 0.024, GILT, GOLD, 48, 5)
        for i in range(n * 2):
            with m.at(yaw=tau * i / (n * 2)):
                m.lathe((0, 0, 0.925), [(-0.052, 0.041), (0.016, 0.022), (0.051, 0.036)], gem, LIGHT, 6)
                if i % 2 == 0:
                    m.tube(
                        [(0, 0, 0.925), (0.021, 0, 1.061), (0.08, 0, 1.321)],
                        [0.023, (0.079, 0.043), 0.001],
                        tint,
                        GOLD,
                        6,
                        axis=X,
                    )
                    m.oval((0.021, 0.04, 1.061), 0.023, EDGE, GOLD, 6, 3)
                m.tube(
                    [(0, 0, 0.872), (0.019, 0, 0.772), (0.014, 0, 0.69)],
                    [0.024, 0.038, 0.001],
                    GILT,
                    GOLD,
                    5,
                )


def court():
    m = Carving("StarGallery")
    m.lathe(
        (0, 0, 0),
        [
            (-13, 0.413),
            (-9, 2.008),
            (-7, 2.141),
            (-4.1, 5.161),
            (-1.5, 7.138),
            (-0.531, 7.716),
            (-0.12, 7.318),
        ],
        lambda u, v: shade(colors(0x283549, 0xA79880, v), 0.792 + 0.137 * cos(u * 31)),
        STONE,
        13,
        smooth=False,
        twist=0.17,
    )
    for y, r, c in [
        (-2.2, 6.918, BEVEL),
        (-1.29, 7.312, BLUE),
        (-0.34, 7.737, GILT),
        (0.0, 7.692, SLATE),
    ]:
        m.lathe(
            (0, y, 0),
            [(0, r), (0.22, r + 0.17), (0.387, r)],
            c,
            GOLD if c in [GILT, BEVEL] else STONE,
            36,
        )
    for i in range(16):
        with m.at(yaw=tau * i / 16):
            sill(m, (0, 0.28, 7.414), 2.914, 0.862, BLUE)
            m.lathe(
                (1.456, 0.379, 7.404),
                [(0, 0.206), (0.773, 0.132), (1.28, 0.195), (2.267, 0.017)],
                GILT,
                GOLD,
                8,
            )
            if i % 2 == 0:
                lamp(m, (0, -1.13, 7.89), 0.625)
    for j in range(3):
        pavilion(m, (0, 0.298 + 4.934 * j, 0), 1.921 - 0.33 * j, BLUE, j == 2)
    for side in BOTH:
        for j in range(3):
            with m.at(
                (side * (7.847 + j * 2.11), -0.632 - j * 1.427, -0.438 - j * 1.7),
                rotation=rot(-side * (0.13 + 0.08 * j)),
            ):
                m.lathe(
                    (0, 0, 0),
                    [
                        (-3.42, 0.16),
                        (-1.47, 0.478),
                        (0, 0.884),
                        (0.68, 0.73),
                        (3.791 + 0.642 * j, 0.246),
                        (8.644, 0.029),
                    ],
                    SLATE,
                    STONE,
                    6,
                    smooth=False,
                )
                for h in [0.053, 0.523]:
                    m.ring((0, h, 0), 0.871, 0.084, BEVEL, GOLD, 14, 4)
                m.oval((0, 6.04, 0), 0.257, 0x60EDFA, LIGHT, 8, 4)
    p = (0, 9.0, -4.411)
    n = Carving("Sunwheel", p)
    sunburst(n, p, 11.213, 0x73E5FF, 16, GILT)
    return [m, n]


def abbey():
    m = Carving("SnowHall")
    for x, y, w in [(0, -2.1, 22.41), (0, 0.082, 18.7), (0, 0.72, 16.0)]:
        m.block((x, y - 1.978, 0), (w, 4.0, 10.41), 0x41536F, STONE, 0.317)
        m.block((x, y, 0), (w + 0.21, 0.261, 10.78), 0xB2D0E4, STONE)
    for i in range(10):
        m.block((0, 0.71 - 0.119 * i, 5.39 + 0.361 * i), (5.8, 0.179, 0.412), 0xA2C3DC, STONE, 0.029)
    for d in BOTH:
        pavilion(m, (d * 7.729, 0.231, 0.416), 1.212, RED, True, True)
        for n in range(3):
            for j in range(1, 4):
                with m.at((d * (5.91 + j * 1.2), 1.317, n * 0.912 - 3)):
                    m.lathe(
                        (0, 0, 0),
                        [(-0.27, 0.47), (0.24, 0.46), (2.671, 0.139), (4.87, 0.008)],
                        0x7193B9,
                        GLASS,
                        5,
                    )
    for i in range(2):
        pavilion(m, (0, 0.877 + 6.669 * i, -0.523), 2.024 - 0.256 * i, BLUE, True, True)
    # Deer antlers rise from the shoulders of the sanctuary.
    for d in BOTH:
        with m.at((d * 6.49, 4.71, -0.53), scale=1.66):
            m.branch(
                [
                    (0, 0, 0, 0.251),
                    (1.1 * d, 2.84, 0.19, 0.263),
                    (2.13 * d, 3.519, 0.318, 0.203),
                    (5.38 * d, 4.59, 0, 0.139),
                    (6.31 * d, 6.498, 0.0, 0.014),
                ],
                GILT,
                GOLD,
                7,
            )
            for j in range(4):
                x = 1.483 + j * 1.087
                y = 3.33 + j * 0.341
                m.branch(
                    [
                        (d * x, y, 0, 0.175),
                        (d * (x + 0.591), y + 0.88, 0.174, 0.166),
                        (d * (x + 0.069), y + 2.739 - 0.213 * j, 0.562, 0.019),
                    ],
                    lambda u, v: colors(GILT, IVORY, v),
                    GOLD,
                    7,
                )
                m.oval((d * (x + 0.592), y + 0.918, 0.212), 0.169, 0x9AF5FF, LIGHT, 7, 4)
                lamp(m, (d * (x + 0.402), y - 0.45, 0.085), 0.823)
    return [m]


def forge():
    # A basalt casting terrace. Molten ore drains from the paired furnaces.
    m = Carving("Ironworks")
    for d in BOTH:
        with m.at((d * 6.21, 0, 0), -0.311 * d):
            for i in range(4):
                h = [7.43, 11.39, 9.41, 6.139][i]
                with m.at(
                    (3.17 * d * (i % 2), -0.521, -4.42 * (i // 2)), scale=0.87 + 0.209 * sin(0.61 * i)
                ):
                    m.lathe(
                        (0, 0, 0),
                        [
                            (-4.81, 2.1),
                            (-0.38, 2.41),
                            (0.79, 2.11),
                            (h * 0.49, 1.42),
                            (h, 1.17),
                            (h + 0.46, 1.37),
                        ],
                        lambda u, v: shade(colors(BLACK, 0x793126, v), 0.812 + 0.139 * sin(tau * u * 4)),
                        STONE,
                        10,
                        smooth=False,
                    )
                    for v, r in [(0.54, 1.51), (0.944, 1.363), (0.829, 1.316)]:
                        m.lathe(
                            (0, h * v, 0),
                            [(-0.39, r), (0.098, r), (0.187, r * 0.916)],
                            BEVEL,
                            GOLD,
                            10,
                            smooth=False,
                        )
                        m.ring((0, h * v - 0.371, 0), r, 0.102, 0xFF6819, LIGHT, 16, 4)
                    for j in range(5):
                        with m.at(yaw=tau * j / 5):
                            m.tube(
                                [(0, 0.53, 1.999), (0, h * 0.471, 1.561), (0, 0.874 * h, 1.274)],
                                [0.195, 0.129, 0.071],
                                0xFB4E09,
                                LIGHT,
                                5,
                            )
                            m.branch(
                                [
                                    (0, h - 0.71, 0.961, 0.299),
                                    (0, h + 0.213, 1.624, 0.184),
                                    (0, h + 1.882, 1.401, 0.014),
                                ],
                                BEVEL,
                                GOLD,
                                5,
                            )
                    m.oval((0, h + 0.473, 0), (0.911, 0.579, 0.911), 0xFF8115, LIGHT, 12, 5)
    for d in BOTH:
        with m.at((d * 5.61, 0.82, 0.6)):
            m.block((0, 1.892, 0), (2.292, 2.136, 4.37), SLATE, STONE)
            m.block((0, 2.109, 2.392), (1.432, 0.791, 0.39), 0xFF6112, LIGHT)
            for x in BOTH:
                m.beam((x * 0.792, 1.868, 2.119), (x * 0.791, 1.24, 5.92), 0.383, BLACK, STONE)
            m.tube(
                [(0, 1.873, 2.167), (0, 1.261, 5.927), (0, 0.811, 6.267), (0, -3.38, 6.382)],
                [(0.718, 0.251), (0.726, 0.237), (0.666, 0.176), (0.644, 0.14)],
                lambda u, v: colors(0xFF3C04, 0xFF9422, 0.518 + cos(u * 12) * 0.42),
                LIGHT,
                9,
                axis=X,
            )
    m.block((0, 3.389, -0.69), (13.06, 0.769, 2.57), BLACK, STONE)
    sill(m, (0, 3.823, 0.29), 11.681, 1.122, BEAM)
    for j in range(3):
        for side in BOTH:
            path = [
                (
                    side * (4.61 + t * 0.122),
                    4.081 + j * 1.91 + 0.171 * t * t - 0.817 * t,
                    1.782 + j * 0.116,
                )
                for t in range(10)
            ]
            m.tube(path, 0.088, BLACK, TIMBER, 5)
    return [m]


def yue():
    m = Carving("MoonWatch")
    # Cloister whose lit roof follows the ridgeline. Cloud cut-outs line
    # the eaves. The horn is hollow at its base and tapered to two points.
    m.block((0, -1.36, 0), (12.0, 4.17, 6.8), SLATE, STONE)
    m.block((0, 0.696, 0), (12.29, 0.481, 7.1), 0x536171, STONE)
    for d in BOTH:
        pavilion(m, (d * 4.66, 0.921, -0.447), 0.868, 0x952C24, True)
        for j in range(3):
            with m.at((d * (5.43 - 1.51 * j), 1.018, 3.138)):
                m.lathe((0, 0, 0), [(-0.22, 0.239), (4, 0.086), (5.32, 0.026)], BEAM, TIMBER, 7)
                lamp(m, (0, 4.97, 0), 0.767)
                m.patch(
                    9,
                    11,
                    lambda u, v: (
                        d * u * 1.297,
                        4.488 - 2.79 * v + 0.429 * u * v,
                        0.123 * sin(7 * u - v * 2.46),
                    ),
                    lambda u, v: (
                        GILT
                        if min(1 - u, 1 - v, v) < 0.081
                        else 0xB1352B if abs(u - 0.52) + abs(v - 0.43) < 0.36 else BLUE
                    ),
                    SILK,
                )
        sill(m, (d * 3.519, 1.0, 2.659), 4.311, 0.793, BEAM)
        if d == 1:
            continue
        for i in range(7):
            m.block(
                (0, 0.801 - 0.217 * i, 3.297 + 0.557 * i), (2.734, 0.284, 0.647), 0x7E838C, STONE, 0.027
            )
    m.lathe((0, 0.837, 0), [(0, 0.986), (0.541, 0.671), (2.77, 0.439), (3.612, 0.988)], BLUE, STONE, 9)
    moon = (0, 7.393, 0.819)
    with m.at(moon, rotation=rot(pi * 0.5, "X")):
        for r in [3.21, 3.489]:
            m.ring((0, 0, 0), r, 0.058, GILT, GOLD, 52)
        path = [polar((0.14 + 0.721 * j / 37) * tau, 2.74) for j in range(38)]
        m.tube(
            path,
            [(0.078 + 0.527 * sin(pi * j / 37), 0.392 * sin(pi * j / 37)) for j in range(38)],
            lambda u, v: colors(EDGE, 0x40959E, 0.5 + 0.47 * sin(v * 11)),
            GOLD,
            9,
            axis=Y,
        )
        for j in range(28):
            m.oval(polar(j * tau / 28, 3.348), 0.113, 0x9CFFFF, LIGHT, 6, 3)
    plaque(m, moon, 0.874, BLUE, MINT)
    return [m]


def bell_part(m, position, size, paint):
    with m.at(position, scale=size):
        m.lathe(
            (0, 0, 0),
            [
                (-0.632, 0.861),
                (-0.578, 0.921),
                (-0.499, 0.813),
                (-0.281, 0.718),
                (0.394, 0.573),
                (0.772, 0.473),
                (0.882, 0.313),
                (0.914, 0.139),
            ],
            paint,
            GLAZE,
            20,
        )
        for h, r in [(-0.57, 0.916), (-0.441, 0.792), (0.217, 0.628), (0.669, 0.509)]:
            m.ring((0, h, 0), r, 0.036, GILT, GOLD, 20, 5)
        for k in range(10):
            with m.at(yaw=k * tau / 10):
                m.oval((0, -0.071, 0.718), (0.073, 0.109, 0.03), BEVEL, GOLD, 6, 3)
                m.beam((0, 0.16, 0.636), (0, 0.607, 0.515), 0.044, BEVEL, GOLD)
        m.oval((0, -0.673, 0), 0.185, BEVEL, GOLD, 9, 5)
        m.lathe(
            (0, -1.0, 0), [(-1.0, 0.139), (-0.517, 0.121), (-0.416, 0.038), (0.418, 0.038)], RED, SILK, 7
        )


def chime():
    m = Carving("Eaves")
    n = Carving("StormBells", (0, 5.941, 0))
    for side in BOTH:
        with m.at((side * 3.411, 0, 0.0)):
            m.lathe(
                (0, 0, 0),
                [
                    (-2.198, 0.516),
                    (0.311, 0.58),
                    (0.834, 0.377),
                    (5.167, 0.199),
                    (6.151, 0.383),
                    (7.893, 0.021),
                ],
                BLUE,
                STONE,
                8,
            )
            m.ring((0, 1.121, 0), 0.429, 0.066, BEVEL, GOLD, 10, 4)
            m.oval((0, 6.173, 0), 0.391, 0x75E4FF, LIGHT, 8, 6)
            m.beam((0, 4.269, 0), (-side * 1.611, 6.358, 0), 0.217, BEVEL, GOLD)
    with m.at((0, 6.431, 0.0)):
        roof(m, (0, 0, 0), 4.81, 1.331, 0.796, 3.57, 0.432, False, True)
        m.block((0, -0.218, 0), (9.04, 0.492, 0.46), BEAM, TIMBER)
    for j in range(-2, 3):
        u = 1.277 * j
        h = 3.589 + abs(j) * 0.631
        n.tube([(u, h, 0), (u, 5.997, 0)], 0.052, GILT, GOLD, 5)
        bell_part(n, (u, h, 0), 0.833 - 0.103 * abs(j), BLUE)
    return [m, n]


def fan():
    m = Carving("LanternFan")
    for k in range(3):
        top = 5.961 + 0.918 * k
        span = 5.892 + 0.251 * k
        line = []
        for j in range(11):
            t = j / 5 - 1.0
            p = (t * span, top - 1.437 * (1 - t * t), 0.439 * k)
            line.append(p)
            if j and j < 10 and (k < 2 or j % 2 == 1):
                lamp(m, (p[0], p[1] - 0.387, p[2]), 0.521 + 0.243 * ((j + k) % 2))
        m.tube(line, 0.052, BEAM, TIMBER, 5)
        for d in BOTH:
            m.beam((d * 4.67, 0, 0), (d * span, top, 0.439 * k), 0.189, RED)
    for side in BOTH:
        with m.at((side * 4.67, 0, 0)):
            m.lathe(
                (0, 0, 0),
                [(-0.562, 0.473), (0.144, 0.473), (0.522, 0.286), (1.88, 0.231)],
                SLATE,
                STONE,
                8,
            )
            plaque(m, (0, 1.31, 0.217), 0.358)
    return [m]


def bell():
    m = Carving("ScarletBelfry")
    n = Carving("CopperBell", (0, 5.137, 0))
    for side in BOTH:
        for z in BOTH:
            m.lathe(
                (side * 1.913, 0, z * 1.181),
                [(-2.632, 0.343), (0.26, 0.351), (0.651, 0.218), (4.682, 0.177), (5.411, 0.327)],
                RED,
                TIMBER,
                10,
            )
            lamp(m, (side * 2.527, 4.981, z * 1.964), 0.751)
            m.beam((side * 1.919, 3.773, z * 1.176), (side * 0.68, 5.533, z * 1.181), 0.212, GILT, GOLD)
        m.block((0, 5.182, side * 1.15), (4.812, 0.733, 0.42), BEAM, TIMBER)
    roof(m, (0, 5.651, 0), 3.356, 2.339, 1.59, 1.182, 0.709, False, True)
    m.block((0, 5.182, 0), (0.43, 0.316, 2.983), GILT, GOLD)
    m.block((0, -0.518, 0), (5.643, 1.0, 3.816), SLATE, STONE)
    with n.at((0, 3.372, 0.0), scale=1.724):
        bell_part(n, (0, 0, 0), 1.0, 0x634336)
        plaque(n, (0, -0.07, 0.719), 0.341)
    return [m, n]


def fin(m, path, broad, tone, tip, axis=Z):
    m.branch(
        [(*p, sz * broad, sz * broad * 0.41) for p, sz in path],
        lambda u, v: shade(colors(tone, tip, v**1.68), 0.746 + 0.24 * sin(tau * u)),
        GOLD,
        8,
        3,
        axis=axis,
        twist=0.276,
    )


def kite():
    m = Carving("SilkFinch")
    # The paper tails move on a separate pivot.
    stream = Carving("PaperRibbons")
    m.oval((0, 0, 0), (0.16, 1.187, 0.154), 0x488D91, SILK, 8, 6)
    m.oval((0, 0.876, 0.031), 0.257, RED, LIGHT, 8, 4)
    for d in BOTH:
        for j in range(7):

            def sail(u, v):
                t = (j + u) / 7.0
                a = t * 1.82 - 1.123
                x = d * (0.154 + v * (1.78 + 0.221 * (j % 2)) * cos(a))
                y = 0.561 - 0.829 * t - v * 1.896 * sin(a)
                return (x, y, 0.13 * sin(u * pi) + v * v * 0.537)

            m.patch(
                4,
                8,
                sail,
                lambda u, v: (
                    GILT
                    if u in [0.0, 1.0]
                    else colors([0xEA5564, 0xAE2B53, 0x1B7696][j % 3], EDGE, 0.86 * v**3)
                ),
                SILK,
            )
            m.tube([sail(0.094, l / 6) for l in range(7)], 0.03, BEAM, TIMBER, 5)
        for k in range(2):
            stream.patch(
                3,
                28,
                lambda u, v: (
                    d * (0.012 + 0.933 * v + 0.489 * sin(v * 11.721 + k * 0.826 + 0.116 * u) + 0.13 * u),
                    -0.97 - v * (5.59 - 0.61 * k),
                    0.593 * sin(v * 8.913 + 0.861 * d),
                ),
                lambda u, v: EDGE if u in [0.0, 1.0] else [RED, MINT][k],
                SILK,
            )
        m.oval((d * 0.149, 0.925, 0.204), 0.052, BLACK, PAINT, 6, 4)
    return [m, stream]


def foxtail():
    m = Carving("FoxFires")
    for j in range(9):
        t = (j - 4) / 4
        with m.at((t * 1.44, -0.411, abs(t) * 0.56), rotation=rot(-t * 1.314)):
            h = 6.51 + 1.17 * (j % 2)
            sweep = t * 1.64 + 0.385
            path = [
                (0, 0, 0, 0.189),
                (-0.316 * sweep, h * 0.35, 0, 0.509),
                (0.331 * sweep, h * 0.569, 0.216, 0.996),
                (0.612 * sweep, h * 0.771, 0.017, 0.612),
                (-0.07 * sweep, h * 0.903, 0.368, 0.337),
                (-0.351 * sweep, h, 0.077, 0.012),
            ]
            for i in [-1, 0, 1]:
                m.branch(
                    [
                        (
                            x + i * w * 0.518,
                            y,
                            z + 0.162 * abs(i),
                            w * (0.873 if not i else 0.429),
                            w * 0.537,
                        )
                        for x, y, z, w in path
                    ],
                    lambda u, v: colors(
                        0x641B30 if not i else 0xD63719, EDGE if i else 0xFF9B3C, v**2.1
                    ),
                    GLAZE,
                    8,
                    3,
                    axis=X,
                )
            m.branch([(x, y, z + w * 0.626, 0.023 + w * 0.043) for x, y, z, w in path], EDGE, GOLD, 5, 2)
            m.oval((-0.351 * sweep, h + 0.39, 0.128), (0.166, 0.366, 0.18), SPARK, LIGHT, 8, 5)
    plaque(m, (0, 1.113, 1.07), 1.746, 0x681B24, 0xFF9617)
    return [m]


def sentinel():
    m = Carving("StoneWarden")
    # Pair of weathered tomb wardens seated on stepped plinths.
    m.lathe(
        (0, 0, 0),
        [(-6.0, 3.72), (0.11, 3.214), (0.63, 3.146), (0.823, 2.84), (1.413, 2.84), (1.532, 2.995)],
        SLATE,
        STONE,
        8,
        smooth=False,
    )
    m.lathe(
        (0, 1.53, 0),
        [
            (0, 2.19),
            (0.67, 2.111),
            (2.772, 1.261),
            (3.391, 1.322),
            (5.476, 2.196),
            (6.241, 2.614),
            (6.922, 1.171),
        ],
        0x38525D,
        STONE,
        12,
        smooth=False,
    )
    for j in range(5):
        y = 4.551 + j * 0.463
        m.ring((0, y, 0), 1.79 + j * 0.18, 0.124, 0x776854, GOLD, 12, 5)
    m.oval((0, 9.02, 0.267), (1.834, 2.257, 1.613), 0x43585E, STONE, 14, 7)
    m.lathe(
        (0, 10.0, 0.14),
        [(0, 1.999), (0.314, 2.041), (1.17, 1.626), (1.77, 0.69), (2.742, 0.439), (3.412, 0.017)],
        BEVEL,
        GOLD,
        10,
        smooth=False,
    )
    for d in BOTH:
        fin(
            m,
            [
                ((1.16 * d, 10.014, 0.0), 0.59),
                ((2.42 * d, 11.492, -0.149), 1.0),
                ((2.967 * d, 13.427, -1.0), 0.017),
            ],
            0.54,
            SLATE,
            GILT,
        )
        m.oval((0.713 * d, 9.42, 1.631), (0.52, 0.154, 0.179), 0x81FFF9, LIGHT, 7, 4)
        m.beam((0.071 * d, 9.418, 1.845), (1.616 * d, 10.093, 1.483), 0.314, SLATE, STONE)
        m.beam((1.284 * d, 8.911, 1.568), (0.399 * d, 7.811, 1.624), 0.399, 0x515664, STONE)
        m.oval((2.467 * d, 7.019, 0), (1.374, 1.391, 1.701), SLATE, STONE, 9, 6)
        m.tube(
            [(2.473 * d, 6.712, 0), (3.441 * d, 4.383, 0.75), (1.148 * d, 4.896, 2.798)],
            [(1.06, 0.974), (0.819, 0.797), (0.931, 0.712)],
            0x324349,
            STONE,
            9,
        )
        m.oval((0.893 * d, 5.149, 2.951), (0.816, 0.756, 0.721), 0x5F6C6B, STONE, 8, 5)
        plaque(m, (2.712 * d, 6.875, 1.493), 0.79, SLATE, 0x6FFFE3)
        for k in range(4):
            m.oval((1.017 * d, 4.697 + k * 0.227, 3.632), (0.484, 0.173, 0.227), 0x5F6C6B, STONE, 7, 3)
    plaque(m, (0.0, 10.623, 2.051), 0.622, BLUE, MINT)
    m.lathe(
        (0, 0, 3.16),
        [(0.17, 0.27), (2.26, 0.532), (4.19, 0.634), (4.671, 0.127), (5.81, 0.127), (6.82, 0.31)],
        GILT,
        GOLD,
        7,
    )
    m.ring((0, 4.136, 3.16), 0.863, 0.247, 0x9D8357, GOLD, 8, 4)
    m.oval((0, 6.603, 3.16), 0.327, MINT, LIGHT, 8, 6)
    return [m]


def cage():
    m = Carving("ThunderFrame")
    stone = Carving("Capacitor", (0, 4.713, 0))
    for k in range(5):
        with m.at(yaw=tau * k / 5):
            m.branch(
                [
                    (0, -2.0, 1.04, 0.31),
                    (0, 0.371, 1.25, 0.28),
                    (0.91, 3.276, 2.812, 0.179),
                    (0.94, 5.761, 2.667, 0.19),
                    (0.61, 6.625, 1.656, 0.22),
                    (0.0, 8.702, 0.59, 0.054),
                ],
                GILT,
                GOLD,
                7,
            )
            m.oval((0.94, 5.761, 2.667), 0.312, 0x85DFFF, LIGHT, 8, 4)
            m.tube(
                [(0.931, 5.732, 2.663), (1.131, 3.763, 2.518), (0.913, 1.644, 2.291)],
                [0.214, 0.296, 0.012],
                BLUE,
                GLAZE,
                6,
            )
    for y, r in [(0, 1.47), (1.32, 2.128), (6.81, 1.89), (8.326, 0.93)]:
        m.ring((0, y, 0), r, 0.162, BEVEL)
    stone.lathe(
        (0, 4.713, 0),
        [(-2.681, 0.017), (-1.329, 0.793), (0, 1.091), (1.61, 0.864), (2.8, 0.019)],
        lambda u, v: colors(0x303694, 0x7EE9FF, 0.45 + 0.437 * sin(u * 21 + v * 4)),
        GLASS,
        6,
        smooth=False,
    )
    for j in range(6):
        with stone.at((0, 4.713, 0), tau * j / 6):
            stone.tube(
                [(0, -1.622, 0.623), (0.467, -0.13, 0.97), (0, 1.311, 0.848)], 0.091, 0x73D3FF, LIGHT, 5
            )
    return [m, stone]


def carousel():
    m = Carving("SwordOrbit", (0, 7.17, 0))
    p = (0, 7.17, 0)
    sunburst(m, p, 5.236, 0x9ACBFF, 12)
    with m.at(p):
        for i in range(12):
            with m.at(rotation=rot(tau * i / 12)):
                h = 2.847 + 1.342 * (i % 2)
                m.tube(
                    [(0, 5.79, 0), (0, 6.269, 0), (0, 6.0 + h, 0), (0, 6.71 + h, 0)],
                    [(0.151, 0.105), (0.314, 0.104), (0.119, 0.074), (0.003, 0.003)],
                    lambda u, v: colors(BLUE, IVORY, v**0.51),
                    GLAZE,
                    5,
                    axis=X,
                    smooth=False,
                )
                m.beam((0, 4.671, 0), (0, 6.16, 0), 0.153, BEAM)
                m.tube(
                    [
                        (-0.823, 5.683, 0),
                        (-0.347, 6.081, 0),
                        (0, 6.19, 0),
                        (0.347, 6.081, 0),
                        (0.823, 5.683, 0),
                    ],
                    [0.022, 0.14, 0.237, 0.14, 0.022],
                    GILT,
                    GOLD,
                    6,
                )
                m.oval((0, 6.162, 0.168), 0.147, 0xA9DFFF, LIGHT, 6, 4)
                m.oval((0, 4.691, 0), 0.156, BEVEL, GOLD, 7, 4)
                m.tube([(0, 6.32, 0.106), (0, 6.202 + h, 0.074)], 0.033, 0x7CD6FF, LIGHT, 4)
    return [m]


def current():
    m = Carving("ReedSerpents")
    for d in BOTH:
        with m.at((d * 1.54, -1.47, 0)):

            def curve(t):
                return V(
                    (
                        d * (2.99 * sin(5.97 * t + 0.86) + 2.976 * t),
                        t * 13.0,
                        1.53 * cos(7.26 * t + 0.27),
                    )
                )

            m.tube(
                [curve(i / 40) for i in range(41)],
                [0.32 + 0.553 * sin(i * pi / 52.0) for i in range(41)],
                lambda u, v: colors(BLUE, 0x179079, 0.59 + 0.346 * sin(u * 7.41 + v * 21)),
                GLAZE,
                9,
            )
            for j in range(19):
                p = curve((j + 0.223) / 20.0)
                h = 0.53 + 0.461 * sin(j * 0.169)
                for e in BOTH:
                    fin(
                        m,
                        [
                            (p + V((0.14 * e, 0, 0)), 0.281),
                            (p + V((0.831 * e, -0.107, 0.04)), 0.831),
                            (p + V((e * 1.54, -1.517, 0.16)), 0.007),
                        ],
                        h * 0.523,
                        BEVEL,
                        EDGE,
                        Y,
                    )
                m.oval(p + Z * (0.26 + h * 0.573), (0.19, 0.36, 0.133), GILT, GOLD, 7, 4)
            with m.at(curve(1.0), d * -0.473):
                m.oval((0, 0, 0), (1.3, 1.1, 1.6), BLUE, GLAZE, 13, 7)
                m.oval((0, -0.39, 1.332), (1.086, 0.465, 1.622), 0x207D70, GLAZE, 12, 5)
                for e in BOTH:
                    m.oval((e * 0.96, 0.174, 1.124), (0.242, 0.227, 0.35), 0xFFF077, LIGHT, 9, 4)
                    m.branch(
                        [
                            (e * 0.71, 0.59, 0.0, 0.217),
                            (e * 1.119, 1.531, -1.28, 0.123),
                            (e * 1.761, 2.554, -2.0, 0.009),
                        ],
                        GILT,
                        GOLD,
                        7,
                    )
                    m.branch(
                        [
                            (e * 0.47, -0.48, 2.662, 0.124),
                            (e * 1.739, 0.266, 2.834, 0.062),
                            (e * 2.113, -0.377, 1.0, 0.022),
                        ],
                        EDGE,
                        GOLD,
                        5,
                    )
                m.oval((0, -1.511, 1.642), 0.671, SPARK, LIGHT, 12, 6)
    return [m]


KIT = {
    "MoonKite": kite,
    "Foxtail": foxtail,
    "WardenStatue": sentinel,
    "HangingSeal": cage,
    "SwordHalo": carousel,
    "PearlCurrent": current,
    "Brazier": forge,
    "MoonShrine": yue,
    "WindChime": chime,
    "PearlScreen": fan,
    "AutumnBell": bell,
    "SilkBarge": barge,
    "StarCourt": court,
    "FrostAbbey": abbey,
    "FallsMill": mill,
}
