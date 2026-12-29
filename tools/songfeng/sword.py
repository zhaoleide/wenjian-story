"""A rideable jade-and-bronze Jian. Foot positions follow the Fly animation."""

from forge import Carving, GOLD, PAINT, LIGHT, GLASS, BOTH
from terrace import TEAL, DEEP, BRONZE, GILT, EDGE


def cloud():
    s = Carving("Xuan")
    tip = 0xC1FFF8
    ice = 0x67D5EC
    steel = 0xCCE4E7
    prev = []
    for j, (z, r, h) in enumerate(
        [
            (-0.914, 0.172, 0.036),
            (-0.727, 0.201, 0.035),
            (-0.19, 0.184, 0.031),
            (0.74, 0.14, 0.026),
            (1.293, 0.108, 0.021),
            (1.781, 0.042, 0.009),
            (1.992, 0.002, 0.002),
        ]
    ):
        ring = []
        for i, (x, y, c, k) in enumerate(
            [
                (0, 1, 0xD9F4F6, PAINT),
                (0.831, 0.46, ice, GLASS),
                (1, 0, tip, LIGHT),
                (0.809, -0.53, 0x527393, GLASS),
                (0, -1, 0x425F8D, PAINT),
                (-0.809, -0.53, 0x6377A2, GLASS),
                (-1, 0, tip, LIGHT),
                (-0.831, 0.46, steel, GLASS),
            ]
        ):
            ring.append(s.point((x * r, y * h, z), c, k if j < 6 else LIGHT, (x * 0.5 + 0.5, z)))
        if j:
            s.stitch(prev, ring, True, False)
        prev = ring
    s.tube(
        [(0, 0, -1.828), (0, 0, -1.73), (0, 0, -1.639), (0, 0, -1.019), (0, 0, -0.91)],
        [0.034, 0.086, 0.063, 0.065, 0.133],
        [EDGE, BRONZE, DEEP, TEAL, GILT],
        GOLD,
        12,
    )
    for i in range(13):
        z = -1.067 - 0.0432 * i
        s.tube([(0, 0, z), (0, 0, z - 0.021)], 0.068, BRONZE if i % 3 else GILT, GOLD, 10)
    for side in BOTH:
        s.branch(
            [
                (0, 0, -0.963, 0.153),
                (0.137 * side, 0, -0.953, 0.117),
                (0.315 * side, 0, -0.826, 0.087),
                (0.512 * side, 0, -0.776, 0.069),
                (0.677 * side, 0.06, -0.636, 0.006),
            ],
            GILT,
            GOLD,
            9,
            3,
        )
        for j in range(3):
            f = 0.055 * j
            s.branch(
                [
                    (0.132 * side, 0.041, -0.928, 0.04),
                    ((0.245 + f) * side, 0.076, -0.855 - f, 0.047),
                    ((0.39 + f) * side, 0.081, -0.783 - f, 0.038),
                    ((0.532 + f) * side, 0.087, -0.591 - f, 0.004),
                ],
                [TEAL, 0x58B3AB, TEAL, ice][j],
                GLASS,
                8,
                3,
            )
        s.branch(
            [
                (0.129 * side, 0.009, -0.997, 0.08),
                (0.21 * side, 0.01, -1.142, 0.059),
                (0.332 * side, 0.013, -1.163, 0.052),
                (0.39 * side, 0.027, -1.269, 0.004),
            ],
            EDGE,
            GOLD,
            7,
            3,
        )
        s.tube(
            [
                (0.167 * side, 0.029, -0.749),
                (0.109 * side, 0.039, -0.478),
                (0.077 * side, 0.025, 0.097),
                (0.048 * side, 0.023, 0.89),
                (0, 0.019, 1.418),
            ],
            [0.023, 0.021, 0.016, 0.009, 0.001],
            GILT,
            GOLD,
            6,
        )
        for i in range(5):
            z = -0.701 + i * 0.283
            s.tube(
                [
                    (0.112 * side, 0.042, z - 0.093),
                    (0.068 * side, 0.049, z),
                    (0.036 * side, 0.038, z + 0.116),
                ],
                [0.003, 0.013, 0.002],
                EDGE,
                GOLD,
                5,
            )
    s.oval((0, 0, -0.889), (0.165, 0.11, 0.238), BRONZE, GOLD, 12, 8)
    s.oval((0, 0.086, -0.898), (0.116, 0.071, 0.191), 0x50F5F2, LIGHT, 14, 6)
    s.oval((0, 0, -1.787), (0.083, 0.079, 0.163), GILT, GOLD, 10, 6)
    s.oval((0, 0, -1.946), (0.042, 0.041, 0.13), 0x69EFF3, LIGHT, 10, 5)
    return [s]
