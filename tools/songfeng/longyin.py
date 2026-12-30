"""Longyin, the storm serpent of the court. Model the body straight along
-Z so the runtime can bind its continuous surface to an undulating centreline.
The skull is carved in +Z. Jaw, whiskers and forelimbs keep independent pivots.
"""

from math import sin, cos, tau
from forge import Carving, BOTH, GOLD, GLASS, INK, LIGHT, PAINT, V, X, Y, Z, colors, shade
from terrace import EDGE, BRONZE, GILT

NIGHT = 0x0C1635
BLUE = 0x153562
SEA = 0x007A8A
JADE = 0x14BFB7
SKY = 0x5FE5FF
FIRE = 0xFF9E37
IVORY = 0xE6FAFB
FROST = 0x76BFE1
TEETH = 0xFFF7D7
BROWN = 0x692337
BLOOD = 0xB43C2C


def radius(d):
    tail = max(0.0, 1.0 - d / 25.0)
    return (0.106 + 0.734 * tail**0.529) * (0.977 + 0.041 * cos(d * 2.47))


def coat(m):
    line = [(0, 0, -i * 0.25) for i in range(101)]
    m.tube(
        line,
        [radius(-p[2]) for p in line],
        lambda u, v: colors(SEA, NIGHT, 0.5 + 0.49 * cos(tau * u)),
        PAINT,
        20,
        axis=Y,
    )
    # Each scale overlaps the next row. Reverse the rib texture across the
    # belly, and let the gold spinal fins gradually turn to a caudal flame.
    for j in range(46):
        d = j * 0.548
        w = radius(d)
        for k in range(-4, 5):
            a = (k + 0.44 * (j % 2)) * 0.527
            n = V((sin(a), cos(a), 0))
            tangent = V((cos(a), -sin(a), 0))
            p = V((0, 0, -d)) + n * w
            blue = colors(BLUE, SEA, 0.43 + 0.37 * cos(1.73 * k + 0.53 * j))
            rim = GILT if j % 9 == 0 else (JADE if abs(k) > 1 else FROST)
            m.tube(
                [
                    p + 0.23 * Z - 0.098 * n,
                    p + 0.093 * n,
                    p - Z * 0.302 + 0.106 * n,
                    p - Z * 0.594 + 0.042 * n,
                ],
                [(w * 0.122, 0.041), (w * 0.354, w * 0.076), (w * 0.273, 0.063), (0.009, 0.012)],
                [NIGHT, blue, blue, rim],
                GOLD if j % 9 == 0 else PAINT,
                6,
                axis=tangent,
                caps=False,
                smooth=False,
            )
            if k == 0:
                h = 0.494 + 0.257 * cos(0.73 * j) ** 2
                m.tube(
                    [
                        p,
                        p - Z * 0.38 + Y * w * h,
                        p - Z * 1.02 + Y * w * 1.29 * h,
                        p - Z * 1.613 + Y * w * 1.483 * h,
                    ],
                    [(0.18, 0.43), (0.119, 0.306), (0.071, 0.156), 0.001],
                    [SEA, GILT, EDGE, IVORY],
                    GOLD,
                    7,
                    axis=X,
                )
                m.tube(
                    [p + Y * 0.271 * w, p - Z * 0.53 + Y * w * h, p - Z * 1.24 + Y * w * 1.39 * h],
                    [0.067, 0.045, 0.001],
                    SKY,
                    LIGHT,
                    5,
                    axis=X,
                )
            elif abs(k) == 3 and j % 2 == 0:
                m.tube(
                    [p, p - Z * 0.42 + n * w * 0.57, p - Z * 1.39 + n * w * 0.77],
                    [(0.08, 0.286), (0.06, 0.22), 0.002],
                    [NIGHT, JADE, SKY],
                    GLASS,
                    6,
                    axis=tangent,
                )
        for s in BOTH:
            with m.at((0, 0, -d)):
                m.tube(
                    [(s * 0.71 * w, -0.709 * w, 0), (s * 0.363 * w, -w, 0.091), (0, -1.051 * w, 0.129)],
                    [(0.061, 0.21), (0.071, 0.292), (0.071, 0.276)],
                    [BRONZE, GILT, EDGE],
                    GOLD,
                    7,
                    axis=Y,
                    caps=False,
                )
    for j in range(11):
        a = tau * j / 11.0
        n = V((sin(a), cos(a), 0))
        p = V((0, 0, -22.97))
        m.tube(
            [
                p,
                p - Z * 0.8 + n * 0.57,
                p - 1.891 * Z + n * 1.12,
                p - 3.273 * Z + n * (1.738 if j % 2 else 0.738),
            ],
            [(0.11, 0.162), (0.21, 0.096), (0.173, 0.061), 0.002],
            [SEA, JADE, GILT if j % 2 else FROST, IVORY],
            GLASS,
            6,
            axis=V((cos(a), -sin(a), 0)),
        )


def paw(m, s):
    elbow = V((s * 0.687, -0.704, -0.66))
    wrist = V((s * 1.037, -1.31, 0.151))
    m.tube(
        [(0, 0, 0), (s * 0.51, -0.246, -0.26), elbow, (s * 0.784, -1.11, -0.418), wrist],
        [0.223, 0.326, 0.23, 0.271, 0.13],
        [BLUE, JADE, SEA, BLUE, JADE],
        GLASS,
        10,
        axis=X,
    )
    m.oval(wrist, (0.309, 0.161, 0.336), SEA, GLASS, 10, 6)
    for j in [-1, 0, 1]:
        at = wrist + X * j * 0.147
        knuckle = at + V((j * 0.147, 0.04, 0.292))
        m.tube(
            [at, knuckle, knuckle + V((j * 0.061, -0.109, 0.181))], [0.089, 0.12, 0.081], GILT, GOLD, 7
        )
        m.tube(
            [
                knuckle + Z * 0.064,
                knuckle + V((j * 0.061, -0.149, 0.246)),
                knuckle + V((j * 0.149, -0.394, 0.195)),
            ],
            [0.084, 0.114, 0.001],
            IVORY,
            INK,
            8,
        )
        m.tube(
            [elbow, elbow + V((s * 0.28, 0.241 * j, -0.687)), elbow + V((s * 0.476, 0.64 * j, -1.176))],
            [0.14, (0.076, 0.141), 0.004],
            [BRONZE, GILT, IVORY],
            GOLD,
            7,
        )
    for i in range(3):
        m.ring(
            wrist + V((-s * 0.067, 0.147 + 0.084 * i, -0.131 - 0.063 * i)),
            0.255 + 0.024 * i,
            0.041,
            EDGE,
            GOLD,
            10,
            5,
        )


def muzzle(m, jaw):
    m.oval((0, 0.07, 0.249), (1.113, 0.978, 1.294), BLUE, PAINT, 22, 12)
    m.oval((0, -0.04, 0.728), (0.891, 0.769, 0.887), SEA, GLASS, 18, 10)
    # Paired nasal planes, a dark palate and interlocking, recurved fangs.
    m.tube(
        [
            (0, 0.147, 0.451),
            (0, -0.092, 1.173),
            (0, -0.089, 1.858),
            (0, 0.038, 2.347),
            (0, 0.061, 2.476),
        ],
        [(0.823, 0.486), (0.641, 0.461), (0.511, 0.32), (0.647, 0.262), (0.476, 0.191)],
        [BLUE, SEA, JADE, GILT, BRONZE],
        PAINT,
        16,
        axis=X,
    )
    m.oval((0, -0.347, 1.809), (0.607, 0.108, 0.752), BROWN, PAINT, 16, 8)
    jaw.tube(
        [(0, -0.47, 0.664), (0, -0.63, 1.189), (0, -0.643, 2.053), (0, -0.559, 2.347)],
        [(0.682, 0.247), (0.537, 0.257), (0.457, 0.189), (0.319, 0.114)],
        [BLUE, SEA, FROST, IVORY],
        PAINT,
        16,
        axis=X,
    )
    jaw.oval((0, -0.504, 1.716), (0.426, 0.092, 0.637), BLOOD, PAINT, 16, 7)
    jaw.oval((0, -0.473, 1.639), (0.212, 0.098, 0.512), 0xDE6850, PAINT, 12, 6)
    for s in BOTH:
        p = V((s * 0.323, 0.176, 2.384))
        m.oval(p, (0.289, 0.24, 0.214), JADE, GLASS, 12, 8)
        m.oval(p + V((s * 0.091, 0.133, 0.106)), (0.133, 0.101, 0.119), NIGHT, INK, 13, 7)
        m.oval(p + V((s * 0.026, 0.207, 0.101)), (0.109, 0.028, 0.041), SKY, LIGHT, 8, 5)
        m.branch(
            [
                (s * 0.68, -0.282, 0.61, 0.161),
                (s * 0.554, -0.294, 1.413, 0.096),
                (s * 0.542, -0.215, 2.136, 0.073),
                (s * 0.174, -0.073, 2.54, 0.047),
            ],
            EDGE,
            GOLD,
            8,
        )
        for i in range(6):
            at = V((s * (0.542 - i * 0.021), -0.346, 1.003 + i * 0.243))
            long = 0.426 if i == 4 else 0.157
            m.tube(
                [at, at + V((s * 0.036, -long * 0.54, 0.061)), at + V((s * 0.024, -long, -0.061))],
                [0.097, 0.083, 0.003],
                TEETH,
                INK,
                8,
            )
            jaw.tube(
                [at - Y * 0.219 - Z * 0.079, at - Y * 0.121 - Z * 0.082, at - Y * 0.067 - Z * 0.112],
                [0.083, 0.052, 0.002],
                TEETH,
                INK,
                6,
            )
        for i in range(7):
            j = i / 7.0
            jaw.branch(
                [
                    (s * j * 0.374, -0.622, 1.941, 0.113),
                    (s * j * 0.591, -0.871, 2.23, 0.127),
                    (s * j * 0.844, -1.34 + j * 0.31, 2.041, 0.11),
                    (s * j * 0.77, -1.784 + j * 0.719, 1.37, 0.007),
                ],
                lambda u, v: colors(FROST, IVORY, v),
                PAINT,
                6,
                steps=2,
            )


def face(m, s):
    # Lacquer sockets under gold brows. The iris and fang tips catch light
    # even when the storm sky is almost black.
    orb = V((s * 0.746, 0.238, 1.068))
    m.oval(orb, (0.391, 0.31, 0.427), NIGHT, INK, 16, 8)
    m.oval(orb + V((s * 0.11, -0.038, 0.167)), (0.239, 0.141, 0.31), FIRE, LIGHT, 16, 8)
    m.oval(orb + V((s * 0.189, -0.012, 0.439)), (0.044, 0.122, 0.027), NIGHT, INK, 9, 5)
    m.oval(orb + V((s * 0.052, 0.06, 0.409)), 0.046, IVORY, LIGHT, 7, 4)
    m.branch(
        [
            (s * 0.216, 0.207, 1.557, 0.091),
            (s * 0.691, 0.457, 1.47, 0.199),
            (s * 1.116, 0.678, 0.826, 0.239),
            (s * 1.351, 1.049, 0.321, 0.037),
            (s * 1.41, 1.31, 0.217, 0.003),
        ],
        GILT,
        GOLD,
        8,
    )
    m.branch(
        [
            (s * 0.173, 0.241, 1.547, 0.059),
            (s * 0.691, 0.566, 1.558, 0.084),
            (s * 1.117, 0.781, 0.876, 0.087),
            (s * 1.383, 1.17, 0.218, 0.002),
        ],
        EDGE,
        GOLD,
        6,
    )
    m.branch(
        [
            (s * 0.473, -0.061, 1.248, 0.073),
            (s * 0.839, -0.103, 1.446, 0.098),
            (s * 1.174, 0.138, 1.013, 0.132),
            (s * 1.78, 0.53, 0.164, 0.002),
        ],
        FROST,
        PAINT,
        8,
    )
    # Branching deer antlers with banded roots.
    shaft = [
        (s * 0.556, 0.678, 0.051, 0.239),
        (s * 0.859, 1.457, -0.326, 0.19),
        (s * 1.362, 1.84, -1.128, 0.14),
        (s * 1.587, 2.333, -1.736, 0.067),
        (s * 1.834, 2.537, -2.171, 0.004),
    ]
    m.branch(shaft, lambda u, v: colors(GILT, TEETH, v**1.5), GOLD, 9)
    for a, b, c in [
        (shaft[1], (s * 1.326, 1.936, 0.023, 0.091), (s * 1.39, 2.073, 0.322, 0.008)),
        (shaft[2], (s * 1.719, 2.112, -0.869, 0.084), (s * 2.104, 2.417, -0.886, 0.001)),
        (shaft[2], (s * 0.981, 2.37, -1.432, 0.061), (s * 1.053, 2.861, -1.613, 0.001)),
    ]:
        m.branch([(*a[:3], 0.132), b, c], EDGE, GOLD, 8)
    for i in range(4):
        m.ring(
            (s * (0.596 + i * 0.031), 0.826 + i * 0.081, -0.049 * i),
            0.264,
            0.036,
            BRONZE if i % 2 else EDGE,
            GOLD,
            14,
            6,
        )
    # Sweep the cheek and crown tufts backward in overlapping rows.
    for j in range(13):
        u = j / 12.0
        a = -1.13 + u * 2.41
        normal = V((s * cos(a), sin(a), 0))
        start = V((0, 0, 0.462)) + normal * 0.919
        w = 0.866 + 0.396 * sin(14.31 * j)
        middle = start + normal * 0.637 - Z * 0.636
        end = start + normal * w * 0.903 - Z * (1.2 + 0.607 * w)
        tip = start + normal * w * 1.16 - Z * (1.76 + 1.23 * w) + Y * 0.297
        axis = V((-sin(a) * s, cos(a), 0))
        m.tube(
            [start + Z * 0.187, start + normal * 0.417, middle, end, tip],
            [(0.263, 0.213), (0.284, 0.199), (0.217, 0.129), (0.13, 0.091), 0.001],
            [SEA, FROST if j % 2 else JADE, IVORY if j % 3 else GILT, FROST, IVORY],
            PAINT,
            7,
            axis=axis,
        )
        m.tube(
            [start + normal * 0.21 + Z * 0.147, middle + 0.17 * normal, end + 0.104 * normal, tip],
            [0.036, 0.037, 0.026, 0.002],
            EDGE if j % 3 else SKY,
            GOLD if j % 3 else LIGHT,
            5,
            axis=axis,
        )
    m.oval((s * 0.989, -0.134, 0.721), (0.354, 0.315, 0.479), FROST, PAINT, 14, 7)
    for j in range(4):
        p = V((s * 0.932, -0.137 - 0.15 * j, 0.854))
        m.tube(
            [
                p,
                p + V((s * 0.293, -0.174, 0.069)),
                p + V((s * (1.124 - 0.169 * j), -0.273 - 0.129 * j, -0.397)),
            ],
            [0.149, 0.226, 0.003],
            [JADE, GILT, IVORY],
            GOLD,
            7,
        )


def dragon():
    body = Carving("ThunderSpine")
    coat(body)
    head = Carving("CloudMaw")
    jaw = Carving("JadeFang", (0, -0.411, 0.481))
    muzzle(head, jaw)
    head.oval((0, 0.741, 1.046), (0.281, 0.442, 0.227), GILT, GOLD, 12, 8)
    head.oval((0, 0.738, 1.179), (0.184, 0.353, 0.177), SKY, LIGHT, 10, 6)
    for j in range(5):
        head.tube(
            [
                (0, 0.731, 0.692 - 0.314 * j),
                (0, 1.289, 0.382 - 0.406 * j),
                (0, 1.526, -0.317 - 0.452 * j),
                (0.0, 1.49, -1.23 - 0.397 * j),
            ],
            [0.236, (0.153, 0.306), (0.109, 0.217), 0.003],
            [GILT, JADE, FROST, IVORY],
            GLASS,
            9,
        )
    parts = [head, jaw, body]
    for s in BOTH:
        face(head, s)
        side = "L" if s > 0 else "R"
        limb = Carving("Claw" + side)
        paw(limb, s)
        whisker = Carving("Barbel" + side)
        whisker.branch(
            [
                (0, 0, 0, 0.103),
                (s * 0.711, 0.016, 0.219, 0.071),
                (s * 1.682, -0.486, 0.243, 0.053),
                (s * 2.394, -0.329, -0.271, 0.046),
                (s * 2.93, 0.577, -1.238, 0.029),
                (s * 2.71, 1.23, -2.007, 0.002),
            ],
            lambda u, v: colors(EDGE, IVORY, v),
            GOLD,
            8,
            steps=5,
        )
        parts.extend((limb, whisker))
    return parts
