"""The market quarter. A working furnace, sword rack and two feline shopkeepers."""

from math import pi, tau, sin, cos
from random import Random
from forge import (
    Carving,
    V,
    X,
    Y,
    Z,
    BOTH,
    Matrix,
    ORIGIN,
    TIMBER,
    PAINT,
    GLASS,
    STONE,
    GOLD,
    LIGHT,
    polar,
    colors,
)
from timbers import BARK, RED, HEART, COAL, JADE, tassel
from terrace import EDGE, GILT, BRONZE, TEAL, DEEP
from settlement import canopy
from bestiary import blade, INK_BLUE, WINE, ICE, AMBER

IRON = 0x394259
SCARLET = 0xD42C1A
CREAM = 0xFFE8BF
ORANGE = 0xE8792A
SEPIA = 0x76361B
PINK = 0xFB8B72
EMBER = 0xFF3E04
SPARK = 0xFFB123


def strings():
    # Local suspension height matches the hanging pivot of each paper lantern.
    m = Carving("Catenary")
    points = []
    for s in BOTH:
        for i in range(6):
            p = (s * (0.493 + 0.924 * i), 3.926 + 0.027 * i * i, 0)
            points.append(p)
            m.oval(p, (0.048, 0.047, 0.055), GILT, GOLD, 7, 4)
        x = s * 5.83
        m.lathe(
            (x, 0.0, 0),
            [(-0.042, 0.163), (0.284, 0.163), (0.311, 0.093), (5.087, 0.08), (5.182, 0.042)],
            HEART,
            TIMBER,
            9,
        )
        for y in [0.304, 3.982, 4.69, 4.854, 5.095]:
            m.ring((x, y, 0), 0.105, 0.03, GILT, GOLD, 10, 5)
        m.oval((x, 5.163, 0), (0.113, 0.171, 0.113), EDGE, GOLD, 10, 6)
        points.append((x, 4.837, 0))
        m.tube([(x, 4.356, 0), (0.94 * x, 4.67, 0)], 0.038, BRONZE, GOLD, 7)
    m.tube(sorted(points), 0.022, HEART, TIMBER, 6)
    return [m]


def brazier(m):
    rng = Random(97833)
    m.lathe(
        ORIGIN,
        [
            (0.02, 0.454),
            (0.088, 0.511),
            (0.182, 0.511),
            (0.28, 0.424),
            (0.417, 0.384),
            (0.858, 0.451),
            (0.954, 0.503),
            (1.011, 0.505),
            (1.017, 0.441),
            (0.821, 0.373),
        ],
        [COAL, IRON, BRONZE, IRON, ELM, IRON, GILT, IRON, BRONZE, COAL],
        GOLD,
        12,
        smooth=False,
    )
    for y, r in [(0.261, 0.433), (0.404, 0.387), (0.827, 0.461), (0.973, 0.503)]:
        m.ring((0, y, 0), r, 0.021, EDGE, GOLD, 12, 5)
    for i in range(12):
        with m.at(ORIGIN, i * tau / 12):
            m.oval((0, 0.604, 0.422), (0.067, 0.136, 0.022), BRONZE, GOLD, 8, 4)
            m.oval((0, 0.604, 0.441), (0.036, 0.099, 0.011), EMBER, LIGHT, 8, 4)
            m.oval((0, 0.893, 0.467), 0.026, EDGE, GOLD, 7, 4)
    m.oval((0, 0.944, 0), (0.442, 0.069, 0.442), EMBER, LIGHT, 14, 6)
    for i in range(43):
        pos = polar(rng.random() * tau, rng.uniform(0.122, 0.389), 0.954 + rng.random() * 0.069)
        m.oval(
            pos,
            (0.063, 0.049, 0.055),
            rng.choice([EMBER, SPARK, COAL, HEART]),
            LIGHT if i % 4 == 0 else STONE,
            6,
            4,
        )
    for i in range(11):
        with m.at(ORIGIN, i * 2.399):
            d = rng.uniform(0.067, 0.292)
            h = rng.uniform(0.134, 0.484)
            m.branch(
                [
                    (0, 0.992, d, 0.097),
                    (0.033, 1.0 + h * 0.54, d * 0.91, 0.046),
                    (-0.04, 1.0 + h, d * 0.804, 0.002),
                ],
                lambda u, v: colors(SPARK, EMBER, v),
                LIGHT,
                6,
                3,
            )
    for i in range(5):
        with m.at(ORIGIN, tau * i / 5):
            m.tube(
                [(0, 0.31, 0.344), (0.123, 0.659, 0.412), (0.109, 0.863, 0.416)],
                [0.037, 0.016, 0.017],
                BRONZE,
                GOLD,
                5,
            )


ELM = 0x764638


def smithy():
    m = Carving("Furnace")
    canopy(m, [0x8A2533, 0x6F1E24, 0xDE9A34])
    m.block((0, 0.07, 0.04), (3.57, 0.168, 2.142), HEART, TIMBER)
    for i in range(14):
        m.block((-0.25 * 6.5 + i * 0.25, 0.17, 0.04), (0.24, 0.046, 2.116), BARK, TIMBER)
    for y in [0.4, 1.034, 2.163]:
        m.block((0, y, -0.812), (3.486, 0.081, 0.074), HEART, TIMBER)
    for s in BOTH:
        for j in range(3):
            x = s * (0.829 + 0.331 * j)
            m.block((x, 1.241, -0.768), (0.286, 1.868, 0.039), INK_BLUE if s < 0 else WINE, TIMBER)
            m.block((x, 2.12, -0.734), (0.276, 0.039, 0.032), GILT, GOLD)
    with m.at((-1.146, 0.19, 0.272)):
        brazier(m)
    with m.at((1.149, 0.194, 0.314)):
        m.block((0, 0.224, 0), (0.906, 0.446, 0.641), RED, TIMBER)
        for s in BOTH:
            m.block((s * 0.382, 0.852, -0.02), (0.063, 1.353, 0.072), BARK, TIMBER)
        for y in [0.388, 0.832, 1.372]:
            m.block((0, y, 0), (0.902, 0.092, 0.077), HEART, TIMBER)
            m.block((0, y + 0.041, 0.026), (0.908, 0.019, 0.07), EDGE, GOLD)
        for j in range(3):
            with m.at(
                ((j - 1) * 0.263, 0.821, 0.087),
                scale=0.533,
                rotation=Matrix.Rotation(0.064, 3, "X") @ Matrix.Rotation(0.098 * (j - 1), 3, "Z"),
            ):
                blade(m, [1.633, 1.972, 1.519][j], [ICE, AMBER, 0xFF7474][j])
    # Anvil and hot blade on a strapped hardwood base.
    with m.at((-0.045, 0.187, 0.819)):
        m.lathe(ORIGIN, [(0, 0.37), (0.369, 0.33), (0.406, 0.344)], BARK, TIMBER, 11)
        for y in [0.06, 0.33]:
            m.ring((0, y, 0), 0.35, 0.025, BRONZE, GOLD, 11, 5)
        m.lathe(
            ORIGIN,
            [
                (0.381, (0.391, 0.283)),
                (0.441, (0.36, 0.244)),
                (0.488, (0.271, 0.224)),
                (0.646, (0.251, 0.183)),
                (0.721, (0.422, 0.233)),
                (0.77, (0.471, 0.263)),
                (0.836, (0.471, 0.263)),
            ],
            IRON,
            GOLD,
            8,
            smooth=False,
        )
        m.block((0, 0.818, 0), (0.93, 0.065, 0.445), 0x7B8C9B, GOLD)
        m.tube(
            [(-0.513, 0.877, 0), (-0.291, 0.881, 0), (0.167, 0.881, 0), (0.448, 0.886, 0)],
            [(0.004, 0.004), (0.077, 0.022), (0.061, 0.023), (0.048, 0.023)],
            [SPARK, 0xFF8801, EMBER, RED],
            LIGHT,
            7,
            axis=Z,
        )
    for i in range(4):
        m.block((-1.587, 0.261 + 0.147 * i, -0.497), (0.312, 0.136, 0.71), BARK, TIMBER)
    return [m]


def whiskers(m, smith):
    # Separate forehead tuft, eye highlights and curved whisker pads.
    body = ORANGE if smith else 0x564448
    dark = SEPIA if smith else 0x251C2F
    hair = 0xA8360E if smith else 0xCAC5B7
    iris = 0x299176 if smith else 0xC87C23
    with m.at((0, 1.467, 0.074)):
        m.oval(
            ORIGIN,
            (0.439, 0.375, 0.362),
            lambda u, v: colors(CREAM, body, min(1.0, max(0.0, 5.7 * (v - 0.383)))),
            PAINT,
            30,
            17,
        )
        for s in BOTH:
            with m.at((s * 0.284, 0.214, 0.012), rotation=Matrix.Rotation(-s * 0.229, 3, "Z")):
                m.branch(
                    [
                        (0, -0.049, 0, 0.196, 0.151),
                        (0.026 * s, 0.09, -0.013, 0.149, 0.104),
                        (0.089 * s, 0.267, 0.019, 0.049, 0.046),
                        (0.109 * s, 0.318, 0.042, 0.008, 0.012),
                    ],
                    lambda u, v: colors(body, dark, v * 0.792),
                    PAINT,
                    16,
                    4,
                    axis=X,
                )
                m.branch(
                    [
                        (0, 0.012, 0.111, 0.096, 0.055),
                        (0.057 * s, 0.11, 0.102, 0.091, 0.043),
                        (0.091 * s, 0.258, 0.071, 0.008, 0.011),
                    ],
                    PINK,
                    PAINT,
                    11,
                    4,
                    axis=X,
                )
                m.branch(
                    [
                        (0.007 * s, 0.041, 0.116, 0.069),
                        (0.04 * s, 0.117, 0.135, 0.042),
                        (0.029 * s, 0.17, 0.152, 0.002),
                    ],
                    CREAM,
                    PAINT,
                    8,
                    4,
                )
            with m.at((s * 0.183, 0.014, 0.325), s * 0.328):
                m.oval(ORIGIN, (0.088, 0.112, 0.039), dark, PAINT, 19, 10)
                m.oval((0, -0.007, 0.018), (0.076, 0.092, 0.033), iris, GLASS, 17, 10)
                m.oval((0, 0.003, 0.042), (0.049, 0.078, 0.022), 0x17101D, PAINT, 16, 9)
                m.oval((-0.02, 0.044, 0.064), 0.019, 0xFAFCFF, LIGHT, 9, 5)
                m.oval((0.021, -0.029, 0.065), 0.009, CREAM, LIGHT, 7, 4)
                m.branch(
                    [
                        (-0.071 * s, 0.04, 0.011, 0.009),
                        (0.0, 0.105, 0.021, 0.016),
                        (0.093 * s, 0.071, 0.017, 0.011),
                        (0.111 * s, 0.084, 0.013, 0.002),
                    ],
                    dark,
                    PAINT,
                    7,
                    3,
                )
                m.branch(
                    [
                        (-0.038 * s, 0.144, -0.006, 0.01),
                        (0.012 * s, 0.177, -0.013, 0.021),
                        (0.087 * s, 0.171, -0.029, 0.006),
                    ],
                    CREAM,
                    PAINT,
                    7,
                    3,
                )
            m.oval((s * 0.294, -0.099, 0.239), (0.096, 0.036, 0.026), PINK, PAINT, 12, 6)
            m.oval((s * 0.078, -0.096, 0.319), (0.147, 0.097, 0.064), CREAM, PAINT, 18, 9)
            m.branch(
                [
                    (0, -0.086, 0.391, 0.011),
                    (0.039 * s, -0.127, 0.384, 0.009),
                    (0.078 * s, -0.131, 0.383, 0.007),
                    (0.113 * s, -0.107, 0.382, 0.003),
                ],
                dark,
                PAINT,
                7,
                3,
            )
            for j in range(3):
                m.branch(
                    [
                        (0.194 * s, -0.103 - 0.031 * j, 0.338, 0.005),
                        (0.371 * s, -0.096 - 0.049 * j, 0.356, 0.005),
                        (0.564 * s, -0.033 - 0.076 * j, 0.401, 0.001),
                    ],
                    CREAM,
                    PAINT,
                    5,
                    3,
                )
                m.oval(
                    (s * (0.131 + 0.023 * j), -0.077 - 0.016 * (j % 2), 0.379 - 0.013 * j),
                    0.006,
                    SEPIA,
                    PAINT,
                    6,
                    3,
                )
            for j in range(2):
                m.branch(
                    [
                        (0.339 * s, 0.086 - 0.078 * j, 0.211, 0.009),
                        (0.405 * s, 0.14 - 0.116 * j, 0.129, 0.024),
                        (0.432 * s, 0.172 - 0.123 * j, 0.041, 0.004),
                    ],
                    hair,
                    PAINT,
                    7,
                    4,
                )
            for j in range(3):
                m.branch(
                    [
                        (0.302 * s, -0.164 + 0.053 * j, 0.173, 0.074),
                        (0.413 * s, -0.136 + 0.058 * j, 0.084, 0.062),
                        ((0.483 + 0.02 * j) * s, -0.189 + 0.083 * j, 0.038, 0.003),
                    ],
                    CREAM if j < 2 else body,
                    PAINT,
                    7,
                    4,
                )
        m.oval((0, -0.057, 0.381), (0.057, 0.034, 0.029), 0x682D2D, PAINT, 10, 6)
        m.oval((0, -0.044, 0.411), (0.016, 0.004, 0.003), PINK, LIGHT, 7, 4)
        for j in [-1, 0, 1]:
            x = j * 0.092
            m.branch(
                [
                    (x, 0.314, 0.182, 0.034),
                    (x, 0.238, 0.286, 0.029),
                    (x, 0.124 + abs(j) * 0.041, 0.346, 0.003),
                ],
                hair,
                PAINT,
                7,
                3,
            )
        if smith:
            m.lathe(
                ORIGIN,
                [
                    (0.188, (0.426, 0.342)),
                    (0.221, (0.413, 0.329)),
                    (0.264, (0.368, 0.299)),
                    (0.287, (0.344, 0.281)),
                ],
                [WINE, SCARLET, RED, GILT],
                PAINT,
                28,
            )
            m.oval((0, 0.238, 0.331), (0.068, 0.071, 0.029), EDGE, GOLD, 12, 6)
            m.oval((0, 0.238, 0.359), (0.041, 0.042, 0.011), SCARLET, GLASS, 8, 4)
            for j in range(2):
                m.branch(
                    [
                        (0.332, 0.197, -0.143, 0.053),
                        (0.521, 0.185 + j * 0.114, -0.156, 0.077),
                        (0.716, 0.251 * j + 0.033, -0.377, 0.024),
                    ],
                    RED,
                    PAINT,
                    7,
                    4,
                )
        else:
            m.lathe(
                (0, 0.335, 0.0),
                [(0.012, 0.548), (0.037, 0.571), (0.167, 0.393), (0.25, 0.243), (0.281, 0.068)],
                [GILT, 0xBB5922, 0xD98C31, 0xFFD789, BRONZE],
                TIMBER,
                24,
            )
            for j in range(26):
                a = j * tau / 26
                m.tube(
                    [polar(a, 0.057, 0.627), polar(a, 0.381, 0.503), polar(a, 0.559, 0.379)],
                    0.009,
                    BARK,
                    TIMBER,
                    4,
                )
            tassel(m, 0.479, 0.378, 0.176, 0.617)


def merchant(smith):
    head = Carving("Mask", (0, 1.183, 0.02))
    paw = Carving("Hammer", (-0.271, 1.097, 0.048))
    body = Carving("Coat")
    tail = Carving("Brush", (0, 0.51, -0.211))
    whiskers(head, smith)
    hue = INK_BLUE if smith else TEAL
    edge = 0xA44E28 if smith else RED
    for s in BOTH:
        body.oval((s * 0.184, 0.304, 0.076), (0.154, 0.114, 0.206), CREAM, PAINT, 12, 7)
        body.oval((s * 0.179, 0.439, -0.018), (0.136, 0.171, 0.153), hue, PAINT, 12, 6)
    body.lathe(
        ORIGIN,
        [
            (0.411, (0.334, 0.249)),
            (0.483, (0.371, 0.269)),
            (0.794, (0.335, 0.301)),
            (1.047, (0.303, 0.281)),
            (1.141, (0.257, 0.221)),
            (1.214, (0.153, 0.177)),
        ],
        [edge, hue, hue, TEAL, GILT, CREAM],
        PAINT,
        22,
    )
    body.lathe(
        ORIGIN,
        [
            (0.69, (0.371, 0.331)),
            (0.724, (0.378, 0.343)),
            (0.79, (0.369, 0.327)),
            (0.817, (0.352, 0.318)),
        ],
        [BRONZE, edge, GILT, GILT],
        GOLD,
        20,
    )
    for s in BOTH:
        body.branch(
            [
                (0.194 * s, 1.157, 0.061, 0.071),
                (0.184 * s, 1.094, 0.236, 0.061),
                (0.149 * s, 0.828, 0.309, 0.043),
            ],
            edge,
            PAINT,
            8,
            3,
        )
        body.oval((0.157 * s, 0.886, 0.321), 0.036, GILT, GOLD, 8, 5)
        arm = paw if s < 0 else body
        pt = (-0.263, 1.229, 0.499) if s < 0 else (0.327, 1.078, 0.48)
        arm.branch(
            [
                (0.218 * s, 1.086, 0, 0.137),
                (0.353 * s, 1.031, 0.178, 0.146),
                (0.356 * s, 1.093, 0.314, 0.13),
                (*pt, 0.089),
            ],
            hue,
            PAINT,
            12,
            4,
        )
        arm.tube([(0.356 * s, 1.083, 0.294), pt], [0.134, 0.085], BRONZE, GOLD, 12)
        arm.oval(pt, (0.109, 0.107, 0.119), CREAM, PAINT, 13, 7)
    body.block((0, 0.702, 0.306), (0.337, 0.532, 0.061), edge, PAINT, 0.023)
    body.oval((0, 1.092, 0.279), (0.083, 0.087, 0.074), GILT, GOLD, 14, 8)
    body.oval((0, 1.074, 0.351), (0.021, 0.041, 0.008), COAL, PAINT, 7, 5)
    for x, y, r in [(0, 0.701, 0.079), (-0.092, 0.777, 0.029), (0, 0.828, 0.031), (0.092, 0.777, 0.029)]:
        body.oval((x, y, 0.341), (r, r, 0.012), EDGE, GOLD, 10, 6)
    tail.branch(
        [
            (0, 0.512, -0.223, 0.106),
            (-0.45, 0.616, -0.449, 0.112),
            (-0.599, 1.043, -0.286, 0.081),
            (-0.517, 1.227, -0.232, 0.018),
        ],
        lambda u, v: colors(ORANGE if smith else COAL, CREAM, 0.5 - 0.5 * cos(v * 19.32)),
        PAINT,
        10,
        6,
    )
    if smith:
        paw.tube([(-0.28, 1.221, 0.403), (-0.265, 1.235, 0.902)], 0.041, BARK, TIMBER, 9)
        paw.block((-0.244, 1.232, 0.842), (0.217, 0.279, 0.197), IRON, GOLD, 0.023)
        for y in [1.132, 1.331]:
            paw.block((-0.244, y, 0.842), (0.222, 0.047, 0.209), GILT, GOLD, 0.012)
        paw.oval((-0.244, 1.232, 0.944), 0.029, BRONZE, GOLD, 8, 5)
        for i in BOTH:
            body.tube(
                [
                    (0.343 + 0.058 * i, 1.095, 0.49),
                    (0.381 + i * 0.031, 1.017, 0.68),
                    (0.361 + i * 0.036, 0.898, 0.827),
                ],
                0.019,
                IRON,
                GOLD,
                7,
            )
    else:
        paw.oval((-0.262, 1.328, 0.512), 0.109, SCARLET, GLASS, 15, 8)
        paw.oval((-0.207, 1.435, 0.523), (0.062, 0.016, 0.031), JADE, PAINT, 8, 5)
    return [body, head, paw, tail]


def tinker():
    return merchant(True)


def host():
    return merchant(False)
