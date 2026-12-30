"""The four wardens of the falling stars.
Articulated actors, in local metres before the in-game encounter scaling.
Each scene is its own kit of bronze, fur, feathers, ceramic and enamel.
"""

from math import tau, pi, sin, cos
from mathutils import Matrix
from forge import (
    Carving,
    V,
    X,
    Y,
    Z,
    BOTH,
    GOLD,
    PAINT,
    GLASS,
    LIGHT,
    GLAZE,
    STONE,
    TILE,
    shade,
    colors,
    polar,
)
from menagerie import gaze, gem, tuft, mane, shard, gradient
from ornaments import ribbon, brooch, drop, bell, studded, ENAMEL
from vistas import lamp, rot, plaque
from terrace import GILT, EDGE, BRONZE
from timbers import roof

JADE = 0x39DAC9
OCEAN = 0x195D66
MINT = 0x72FFD8
CLOUD = 0xE2FCF8
INK = 0x151830
TEAL = 0x288B86
PEARL = 0xFFF5DA
SALMON = 0xE44223
FIRE = 0xFF9D29
DAWN = 0xFFE683
ROSE = 0xA61837
CRIMSON = 0x5B1D3C
ICE = 0x81E0FF
NIGHT = 0x292351
STORM = 0x6742CE
PLUM = 0xA776FF
STEEL = 0x91BEEA
SKIN = 15


def limb(side):
    return "L" if side > 0 else "R"


def arc(m, where, r, w, metal=GILT, n=33, a=0.0, b=tau):
    with m.at(where, rotation=rot(0.5 * pi, "X")):
        m.ring((0, 0, 0), r, w, metal, GOLD, n, 6, a, b)


def tassels(m, where, w, c, tint):
    with m.at(where, scale=w):
        m.oval((0, 0.02, 0), 0.097, GILT, GOLD, 8, 4)
        m.oval((0, -0.119, 0), (0.081, 0.114, 0.084), tint, GLASS, 7, 4)
        m.ring((0, -0.223, 0), 0.051, 0.018, EDGE, GOLD, 10, 4)
        for j in range(7):
            tip = polar(tau * j / 7, 0.162, -0.728 - 0.094 * cos(j * 1.134))
            m.tube(
                [(0, -0.215, 0), tip * 0.5 - Y * 0.092, tip],
                [0.022, 0.051, 0.014],
                gradient(c, tint),
                ENAMEL,
                5,
                caps=False,
            )


def pillar(m, root, length, r, coat, luminous):
    with m.at(root):
        m.lathe(
            (0, 0, 0),
            [
                (0, 0.8 * r),
                (0.122 * length, r),
                (0.756 * length, 0.67 * r),
                (0.846 * length, 0.92 * r),
                (length, 0.82 * r),
            ],
            coat,
            ENAMEL,
            9,
        )
        for y in [0.116, 0.681, 0.858]:
            m.ring((0, y * length, 0), r * (1.0 - 0.23 * y), 0.14 * r, GILT, GOLD, 10, 4)
        m.oval(
            (0, 0.539 * length, 0.838 * r), (0.31 * r, 0.211 * length, 0.16 * r), luminous, GLASS, 6, 4
        )


def tower(m, base, scale, coat, mint):
    with m.at(base, scale=scale):
        m.block((0, -0.041, 0), (1.541, 0.221, 1.377), INK, GLAZE)
        m.block((0, 0.064, 0), (1.583, 0.057, 1.396), GILT, GOLD)
        m.block((0, 0.361, 0), (1.076, 0.569, 0.96), coat, ENAMEL)
        for j in range(4):
            with m.at(yaw=j * pi * 0.5):
                m.block((0.0, 0.378, 0.543), (0.862, 0.411, 0.031), mint, LIGHT, 0)
                for k in range(-3, 4):
                    m.block((k * 0.139, 0.371, 0.562), (0.031, 0.466, 0.039), BRONZE, GOLD, 0)
                m.block((0.0, 0.423, 0.577), (0.92, 0.033, 0.035), INK, ENAMEL, 0)
                pillar(m, (0.591, 0.073, 0.521), 0.612, 0.062, 0x962F28, EDGE)
                lamp(m, (0.864, 0.614, 0.749), 0.231)
        roof(m, (0, 0.76, 0), 1.13, 0.95, 0.431, 0.379, 0.252, False, True)
        m.block((0, 1.124, 0), (0.596, 0.343, 0.593), coat, ENAMEL)
        for s in BOTH:
            m.block((0, 1.173, 0.306 * s), (0.39, 0.139, 0.037), mint, LIGHT)
        roof(m, (0, 1.282, 0), 0.683, 0.658, 0.289, 0.102, 0.173, False, True)
        m.lathe(
            (0, 1.567, 0),
            [(0, 0.169), (0.117, 0.077), (0.158, 0.092), (0.284, 0.053), (0.439, 0.002)],
            GILT,
            GOLD,
            8,
        )


def turtle():
    # A shrine-turtle. Its forelimbs are broad sea paddles, the hind
    # paddles have a shorter throw; only the tower assembly pitches.
    body = Carving("Carapace", (0, 1.06, -0.318))
    head = Carving("Head", (0, 1.113, 0.691))
    jaw = Carving("Jaw", (0, 1.041, 1.33))
    shrine = Carving("Temple", (0, 1.853, -0.417))
    tail = Carving("Tail", (0, 0.995, -1.42))
    actors = [body, head, jaw, shrine, tail]
    body.oval((0, 0.938, -0.32), (1.465, 0.664, 1.672), gradient(INK, OCEAN), SKIN, 24, 12)
    body.oval((0, 1.161, -0.36), (1.674, 1.029, 1.726), gradient(INK, TEAL), GLAZE, 28, 14)
    for h, r, w, c in [
        (0.893, 1.588, 0.069, BRONZE),
        (1.112, 1.646, 0.089, GILT),
        (1.24, 1.655, 0.027, EDGE),
        (1.662, 1.388, 0.067, GILT),
        (1.948, 1.037, 0.046, EDGE),
    ]:
        body.ring((0, h, -0.361), r, w, c, GOLD, 38, 6)
    for j in range(16):
        a = tau * j / 16
        with body.at((0, 1.168, -0.361), a):
            body.oval(
                (0, 0.146, 1.576),
                (0.384, 0.283, 0.174),
                OCEAN if j % 2 else TEAL,
                ENAMEL,
                8,
                4,
                smooth=False,
            )
            if j % 2 == 0:
                brooch(body, (0, 0.171, 1.716), 0.141, 8, INK, JADE, GILT)
            else:
                gem(body, (0, 0.149, 1.75), 0.09, MINT)
            for s in BOTH:
                body.tube(
                    [
                        (s * 0.014, 0.493, 1.614),
                        (s * 0.292, 0.341, 1.669),
                        (s * 0.336, 0.072, 1.606),
                        (s * 0.197, -0.216, 1.681),
                    ],
                    0.028,
                    GILT,
                    GOLD,
                    5,
                )
                ribbon(
                    body,
                    [(s * 0.216, 0.344, 1.583), (s * 0.131, 0.712, 1.384), (s * 0.031, 0.892, 0.917)],
                    0.179,
                    X,
                    INK,
                    TEAL,
                    GILT,
                )
            if j in (0, 1, 15):
                continue
            anchor = Carving("TideLamp" + str(j), polar(a, 1.763, 1.017) - Z * 0.361)
            with anchor.at(anchor.pivot, a):
                arm = V((0, 0.31, -0.093))
                studded(anchor, arm, (0, -0.196, 0.147), 0.041, MINT, GILT)
                lamp(anchor, (0, -0.299, 0.167), 0.312)
            actors.append(anchor)
    tower(shrine, (0, 2.084, -0.364), 0.839, OCEAN, 0xFFB561)
    for s in BOTH:
        tower(shrine, (s * 0.886, 1.789, -0.551), 0.411, TEAL, MINT)
        for j in range(5):
            t = j * 0.291
            base = V((s * (0.49 + 0.544 * sin(t)), 1.82, -1.12 - 0.247 * cos(t)))
            shard(
                body,
                base - Y * 0.417,
                base + V((s * 0.294, 0.621 - 0.099 * j, -0.581)),
                0.206,
                TEAL,
                JADE,
                GLASS,
                6,
            )
    tail.branch(
        [
            (0, 0.843, -1.24, 0.289),
            (0.316, 0.671, -2.0, 0.239),
            (0.891, 0.472, -2.212, 0.167),
            (1.241, 0.848, -2.416, 0.023),
        ],
        gradient(OCEAN, JADE),
        SKIN,
        11,
        4,
    )
    for sign in BOTH:
        tuft(tail, (1.0, 0.62, -2.33), (1.0 + 0.32 * sign, 1.13, -2.38), 0.139, TEAL, MINT)
    head.branch(
        [
            (0, 1.013, 0.562, 0.638, 0.57),
            (0, 1.089, 1.028, 0.48, 0.52),
            (0, 1.314, 1.396, 0.57, 0.486),
            (0, 1.206, 1.849, 0.483, 0.337),
            (0, 1.164, 2.267, 0.404, 0.227),
            (0, 1.134, 2.429, 0.181, 0.146),
        ],
        gradient(INK, TEAL),
        SKIN,
        17,
        3,
        axis=X,
    )
    head.oval((0, 1.327, 1.517), (0.644, 0.562, 0.624), gradient(OCEAN, TEAL), SKIN, 18, 10)
    head.oval((0, 1.273, 2.226), (0.417, 0.197, 0.242), 0x2E8680, SKIN, 13, 6)
    jaw.oval((0, 0.939, 1.871), (0.449, 0.167, 0.558), INK, PAINT, 14, 6)
    jaw.oval((0, 0.893, 1.878), (0.455, 0.157, 0.561), 0xC5E5C6, SKIN, 14, 6)
    mane(head, (0, 1.232, 1.366), 0.597, 19, 0.381, 0x6AADA2, CLOUD)
    gem(head, (0, 1.723, 1.967), 0.136, MINT)
    for s in BOTH:
        gaze(head, (s * 0.416, 1.419, 1.973), 0.163, s, DAWN, INK, 0.717)
        tuft(
            head, (s * 0.193, 1.528, 2.051), (s * 0.788, 1.697, 1.476), 0.089, GILT, EDGE, 0.107, GOLD, Y
        )
        head.oval((s * 0.167, 1.36, 2.412), (0.078, 0.044, 0.034), INK, PAINT, 7, 4)
        head.branch(
            [
                (s * 0.378, 1.537, 1.488, 0.168),
                (s * 0.551, 1.949, 1.227, 0.143),
                (s * 0.914, 2.063, 0.832, 0.089),
                (s * 1.021, 2.39, 0.674, 0.001),
            ],
            gradient(BRONZE, EDGE),
            GOLD,
            8,
            3,
        )
        shard(head, (s * 0.592, 1.921, 1.219), (s * 0.552, 2.268, 1.072), 0.091, GILT)
        for j in range(4):
            p = V((s * (0.321 + 0.029 * j), 1.069, 2.194 - 0.109 * j))
            shard(
                head, p, p + V((s * 0.032, -0.135 - 0.186 * (j == 1), -0.024)), 0.052, PEARL, EDGE, PAINT
            )
        for j in range(7):
            tuft(
                jaw,
                (s * 0.066 * j, 0.819, 2.22 - j * 0.057),
                (s * (0.121 + 0.117 * j), 0.318 + 0.061 * j, 1.883 - 0.157 * j),
                0.091,
                0x70BB9A,
                CLOUD,
                0.029,
                SKIN,
            )
        whisker = Carving("Whisker" + limb(s), (s * 0.247, 1.186, 2.356))
        whisker.branch(
            [
                (*whisker.pivot, 0.023),
                (s * 0.711, 1.076, 2.517, 0.033),
                (s * 1.036, 1.143, 2.381, 0.027),
                (s * 1.241, 1.436, 2.132, 0.012),
                (s * 1.334, 1.482, 1.981, 0.001),
            ],
            gradient(GILT, EDGE),
            GOLD,
            6,
        )
        actors.append(whisker)
        for fore in [True, False]:
            pivot = V((s * 0.898, 0.762, 0.46 if fore else -1.116))
            leg = Carving(("Fore" if fore else "Rear") + limb(s), pivot)
            with leg.at(pivot, -0.184 * s if fore else 1.87 * s, 0.98 if fore else 0.867):
                leg.branch(
                    [
                        (0, 0, 0, 0.331),
                        (s * 0.387, -0.119, 0.032, 0.351),
                        (s * 0.645, -0.547, 0.313, 0.272),
                        (s * 0.646, -0.581, 0.717, 0.094),
                    ],
                    gradient(OCEAN, TEAL),
                    SKIN,
                    11,
                    3,
                )
                for i in range(4):
                    toe = V((s * (0.348 + i * 0.189), -0.599, 0.576))
                    leg.oval(toe, (0.16, 0.155, 0.302), OCEAN, SKIN, 8, 4)
                    shard(
                        leg, toe + Z * 0.158, toe + Z * 0.543 - Y * 0.112, 0.119, BRONZE, EDGE, GOLD, 6
                    )
                for j in range(5):
                    end = V((s * (0.437 + j * 0.171), -0.44, 0.633 - j * 0.191))
                    ribbon(
                        leg, [(s * 0.517, -0.013, 0.017), end + Y * 0.164, end], 0.16, X, INK, JADE, GILT
                    )
            actors.append(leg)
    return actors


def bull():
    # A stocky thunder beast. Its horns are a pair of incomplete bronze
    # spirals across the face of the suspended thunder drum.
    body = Carving("Chest", (0, 1.284, -0.23))
    head = Carving("Head", (0, 1.647, 0.712))
    jaw = Carving("Jaw", (0, 1.278, 1.513))
    tail = Carving("Tail", (0, 1.471, -1.179))
    drum = Carving("ThunderWheel", (0, 2.142, -1.023))
    tongue = Carving("Clapper", (0, 1.861, -0.867))
    actors = [head, jaw, tail, body, drum, tongue]
    body.branch(
        [
            (0, 1.269, -1.547, 0.22, 0.32),
            (0, 1.379, -1.057, 0.663, 0.617),
            (0, 1.476, -0.361, 0.794, 0.872),
            (0, 1.673, 0.419, 0.998, 1.071),
            (0, 1.739, 1.023, 0.754, 0.713),
            (0, 1.621, 1.454, 0.32, 0.39),
        ],
        gradient(INK, 0x51427D),
        SKIN,
        24,
        3,
        axis=X,
    )
    mane(body, (0, 1.641, 0.817), 0.936, 32, 0.672, INK, 0x7868B1)
    mane(body, (0, 1.694, 0.619), 1.031, 31, 0.544, STORM, 0x8C98D9)
    for j in range(9):
        z0 = 0.771 - 0.193 * j
        base = V((0, 2.092 - 0.029 * j, z0))
        tuft(body, base, base + V((0, 0.967 - 0.051 * j, -0.636)), 0.207, NIGHT, ICE, 0.13, SKIN)
    tail.branch(
        [
            (0, 1.37, -1.056, 0.161),
            (0.078, 1.287, -1.791, 0.077),
            (0.726, 0.569, -1.91, 0.053),
            (1.281, 1.13, -2.187, 0.027),
        ],
        gradient(INK, STORM),
        SKIN,
        8,
        4,
    )
    for j in range(10):
        end = V((1.53 + 0.233 * sin(j * 2.39), 1.83 - 0.036 * j, -2.28 - 0.177 * cos(j * 2.39)))
        tuft(tail, (1.234, 1.046, -2.146), end, 0.147, STORM, ICE, 0.117, SKIN)
    # A double drumhead, with hammered studs and a ring of lightning inlays.
    for s in BOTH:
        with drum.at(drum.pivot, 0 if s > 0 else pi):
            plaque(drum, (0, 0, 0.117), 1.426, NIGHT, PLUM)
            for j in range(12):
                a = j * tau / 12
                p = V((1.446 * sin(a), 1.446 * cos(a), 0.213))
                drum.oval(p, 0.061, ICE, LIGHT, 7, 4)
                shard(drum, p, p + V((0.338 * sin(a), 0.338 * cos(a), 0)), 0.096, BRONZE)
            arc(drum, (0, 0, 0.221), 1.462, 0.059)
            arc(drum, (0, 0, 0.223), 1.091, 0.028, STEEL)
    with tongue.at(tongue.pivot, rotation=rot(0.39)):
        tongue.tube([(0, -0.769, 0), (0, 1.38, 0)], [0.058, 0.09], GILT, GOLD, 9)
        tongue.oval((0, 1.379, 0), (0.142, 0.181, 0.181), PLUM, GLASS, 9, 5)
    head.oval((0, 1.681, 1.457), (0.752, 0.697, 0.726), gradient(INK, NIGHT), SKIN, 20, 12)
    head.branch(
        [
            (0, 1.479, 1.374, 0.471, 0.441),
            (0, 1.512, 1.816, 0.419, 0.366),
            (0, 1.393, 2.183, 0.51, 0.277),
            (0, 1.437, 2.389, 0.346, 0.136),
        ],
        gradient(0x332442, 0x595070),
        SKIN,
        16,
        3,
        axis=X,
    )
    head.oval((0, 1.389, 2.214), (0.484, 0.273, 0.254), 0x29233B, SKIN, 16, 7)
    jaw.oval((0, 1.124, 1.916), (0.431, 0.246, 0.466), 0x29223C, SKIN, 16, 7)
    arc(head, (0, 1.19, 2.427), 0.211, 0.043, EDGE, 24, 0.612, tau - 0.612)
    gem(head, (0, 2.028, 2.031), 0.174, ICE)
    shard(head, (0, 2.091, 1.849), (0, 2.781, 1.216), 0.163, GILT)
    for s in BOTH:
        gaze(head, (s * 0.482, 1.684, 1.981), 0.187, s, ICE, INK, 0.576, True, 0.342)
        head.oval((s * 0.224, 1.462, 2.404), (0.137, 0.081, 0.034), INK, PAINT, 9, 4)
        head.oval((s * 0.226, 1.478, 2.438), (0.082, 0.021, 0.018), PLUM, LIGHT, 7, 3)
        for j in range(5):
            a = V((0.157 * s, 1.829 + j * 0.064, 2.034 - 0.063 * j))
            b = V(((0.893 + 0.079 * j) * s, 2.017 + 0.113 * j, 1.461 - 0.083 * j))
            tuft(head, a, b, 0.123, 0x7B77D4, CLOUD, 0.067, SKIN, Y)
            ribbon(
                head, [a, a.lerp(b, 0.58) + Z * 0.079, b + X * (s * 0.114)], 0.049, Y, STORM, ICE, GILT
            )
        horn = Carving("Horn" + limb(s), (s * 0.511, 1.871, 1.347))
        actors.append(horn)

        def curl(t):
            a = t * 3.873 - 0.934
            return V(
                (
                    s * (0.981 + 0.766 * sin(a)),
                    2.324 - 0.871 * cos(a),
                    1.169 + 0.32 * sin(t * pi) - 0.584 * t,
                )
            )

        pts = [curl(i / 24) for i in range(25)]
        horn.tube(
            pts,
            [(0.31 * (1.0 - (i / 24) ** 1.54) + 0.002) for i in range(25)],
            lambda u, v: colors(BRONZE, EDGE, v),
            GOLD,
            12,
            axis=Z,
            twist=1.12,
        )
        for j in [4, 6, 8, 11, 14, 17]:
            f = j / 24
            w = 0.32 * (1.0 - f**1.54)
            horn.tube(
                [curl(f - 0.023), curl(f), curl(f + 0.037)],
                [w * 1.055, w * 1.097, w * 0.984],
                NIGHT if j % 4 else PLUM,
                ENAMEL if j % 4 else LIGHT,
                12,
                axis=Z,
                caps=False,
            )
        for j in range(6):
            centre = curl(0.251 + 0.084 * j)
            direction = (centre - V((s * 0.91, 2.344, 1.151))).normalized()
            shard(horn, centre, centre + direction * (0.614 - 0.059 * j), 0.106, STORM, ICE, GLASS)
        tuft(head, (s * 0.49, 1.894, 1.37), (s * 1.14, 1.741, 0.831), 0.24, NIGHT, PLUM, 0.241, SKIN, Y)
        for j in range(5):
            tuft(
                jaw,
                (s * 0.073 * j, 1.082, 2.127 - 0.146 * j),
                (s * (0.077 + 0.136 * j), 0.371 + 0.081 * j, 1.637 - 0.134 * j),
                0.143,
                INK,
                0x816DB5,
                0.073,
                SKIN,
            )
        shard(jaw, (s * 0.332, 1.033, 1.935), (s * 0.536, 1.484, 2.173), 0.091, 0xAC9159, PEARL, PAINT)
        # Discs fixed to the moving shoulders. Hammered radial relief
        # over the cylinder hides joins during a charge.
        for fore in (True, False):
            start = V(
                (s * (0.718 if fore else 0.531), 1.451 if fore else 1.241, 0.69 if fore else -0.957)
            )
            leg = Carving(("Fore" if fore else "Rear") + limb(s), start)
            actors.append(leg)
            lower = start + V((s * 0.092, -0.663, -0.273 if fore else 0.181))
            hock = Carving("Hoof" + leg.name, lower)
            actors.append(hock)
            with leg.at(start, scale=1 if fore else 0.843):
                leg.branch(
                    [
                        (0, 0.391, -0.061, 0.229),
                        (0, 0.0, 0.0, 0.439),
                        (s * 0.143, -0.36, -0.139, 0.381),
                        (*(lower - start), 0.234),
                    ],
                    gradient(NIGHT, INK),
                    SKIN,
                    11,
                    3,
                )
                with leg.at((s * 0.273, 0.073, 0), s * 1.094):
                    plaque(leg, (0, 0, 0), 0.547, 0x433377, ICE, 6)
                for j in range(5):
                    tuft(
                        leg,
                        (0.161 * s, 0.321 - 0.049 * j, 0.062),
                        (s * (0.684 + 0.081 * j), 0.899 - 0.206 * j, -0.537),
                        0.201,
                        NIGHT,
                        0x8674CC,
                        0.276,
                        SKIN,
                        Y,
                    )
            bottom = V((s * (0.871 if fore else 0.637), 0.109, 0.893 if fore else -1.091))
            hock.tube([lower, lower.lerp(bottom, 0.49), bottom], [0.291, 0.224, 0.261], INK, SKIN, 10)
            with hock.at(bottom):
                for d in BOTH:
                    hock.oval((d * 0.152, 0.059, 0.116), (0.164, 0.172, 0.344), INK, GLAZE, 9, 5)
                    ribbon(
                        hock,
                        [(d * 0.152, 0.271, 0.143), (d * 0.152, 0.164, 0.443), (d * 0.152, 0.028, 0.49)],
                        0.08,
                        X,
                        BRONZE,
                        EDGE,
                        EDGE,
                        stripe=True,
                    )
                for j in range(3):
                    hock.ring(
                        (0, 0.226 + 0.071 * j, -0.061),
                        0.283,
                        0.029,
                        EDGE if j == 0 else GILT,
                        GOLD,
                        13,
                        5,
                    )
                brooch(hock, (0, 0.293, 0.229), 0.113, 6, STORM, ICE, EDGE)
        chain = Carving("Seal" + limb(s), (s * 0.816, 1.619, 1.261))
        actors.append(chain)
        studded(chain, chain.pivot, (s * 0.961, 1.016, 1.523), 0.068, ICE, EDGE)
        bell(chain, (s * 0.961, 0.942, 1.521), 0.427, NIGHT, PLUM, EDGE)
    return actors


def quill(m, a, b, c, width, dye, tip, axis=Y, lined=False):
    a, b, c = V(a), V(b), V(c)

    def centre(t):
        return a.lerp(b, t).lerp(b.lerp(c, t), t)

    def vane(u, t):
        x = 2 * u - 1
        spread = width * (0.143 + 0.9 * sin(pi * t) ** 0.672) * (1.0 - t**9 * 0.986)
        f = t**0.79
        shaft = (b.lerp(c, f) - a.lerp(b, f)).normalized()
        face = shaft.cross(axis).normalized()
        span = face.cross(shaft)
        v = centre(f)
        return (
            v
            + span * spread * x
            + face * spread * (0.39 - 0.39 * abs(x) + 0.486 * x * f)
            + shaft * spread * 0.53 * abs(x)
        )

    m.patch(
        4,
        8,
        vane,
        lambda u, t: shade(
            colors(dye, tip, t**1.361), 1.11 - 0.39 * abs(u * 2 - 1) + 0.094 * sin(13 * t + u * 6)
        ),
        SKIN,
    )
    mid = [vane(0.5, j / 8) for j in range(9)]
    m.tube(
        mid,
        [width * (0.109 - 0.098 * j / 8) for j in range(9)],
        gradient(BRONZE, EDGE),
        GOLD,
        4,
        caps=False,
    )
    if lined:
        for j in range(2, 6):
            for side in BOTH:
                m.tube(
                    [
                        mid[j],
                        vane(0.5 + 0.242 * side, (j + 0.816) / 8),
                        vane(0.5 + 0.475 * side, (j + 1.431) / 8),
                    ],
                    [0.013, 0.021, 0.001],
                    tip,
                    ENAMEL,
                    3,
                    caps=False,
                )
        p = mid[6]
        m.oval(p, (width * 0.37, width * 0.33, width * 0.223), ROSE, ENAMEL, 6, 4)
        m.oval(p, (width * 0.209, width * 0.247, width * 0.229), DAWN, LIGHT, 5, 3)


def phoenix():
    # An ember phoenix. Each fan of primaries follows its elbow. The
    # primaries and tail filaments can trail and flare at independent rates.
    m = Carving("Chest", (0, 1.524, -0.221))
    face = Carving("Head", (0, 2.332, 0.621))
    beak = Carving("Jaw", (0, 2.404, 0.954))
    disc = Carving("SolarSeal", (0, 2.562, -0.409))
    parts = [m, face, beak, disc]
    m.branch(
        [
            (0, 1.31, -1.34, 0.119, 0.127),
            (0, 1.414, -0.714, 0.425, 0.419),
            (0, 1.542, -0.119, 0.669, 0.731),
            (0, 1.694, 0.316, 0.624, 0.666),
            (0, 1.892, 0.628, 0.341, 0.396),
            (0, 2.321, 0.574, 0.261, 0.294),
            (0, 2.619, 0.801, 0.297, 0.292),
        ],
        lambda u, v: colors(CRIMSON, SALMON, v * 0.91 + 0.114 * cos(u * tau * 2)),
        SKIN,
        19,
        4,
        axis=X,
    )
    for i in range(4):
        arc(disc, disc.pivot, 0.683 + 0.054 * i, 0.019 if i != 2 else 0.044, EDGE if i < 2 else GILT, 39)
    for j in range(14):
        a = j * tau / 14
        d = V((cos(a), sin(a), 0))
        t = V((d.y, -d.x, 0))
        base = disc.pivot + d * 0.827
        disc.oval(base, 0.061, DAWN, LIGHT, 6, 3)
        n = 0.343 if j % 2 else 0.519
        ribbon(
            disc,
            [base, base + d * n * 0.741, base + d * n + t * 0.261],
            0.089,
            t,
            ROSE,
            FIRE,
            EDGE,
            stripe=True,
        )
    face.oval((0, 2.581, 0.838), (0.382, 0.31, 0.485), gradient(ROSE, SALMON), SKIN, 17, 9)
    face.branch(
        [
            (0, 2.543, 1.031, 0.266, 0.136),
            (0, 2.581, 1.242, 0.193, 0.136),
            (0, 2.496, 1.545, 0.092, 0.051),
            (0, 2.37, 1.612, 0.003, 0.009),
        ],
        gradient(GILT, DAWN),
        GOLD,
        12,
        4,
        axis=X,
    )
    beak.branch(
        [(0, 2.411, 0.974, 0.23, 0.092), (0, 2.412, 1.28, 0.161, 0.062), (0, 2.451, 1.53, 0.006, 0.006)],
        gradient(BRONZE, EDGE),
        GOLD,
        11,
        4,
        axis=X,
    )
    gem(face, (0, 2.788, 1.151), 0.097, ICE)
    for j in range(7):
        x = 0.073 * (j - 3)
        root = V((x, 2.739, 0.716))
        peak = 0.962 - 0.126 * abs(j - 3)
        middle = root + V((x, 0.31 + peak, -0.183))
        end = root + V((x * 1.23, peak, -0.841))
        quill(face, root, middle, end, 0.127, ROSE, FIRE if j % 2 else DAWN, X, True)
    for side in BOTH:
        s = limb(side)
        gaze(face, (side * 0.281, 2.614, 1.051), 0.105, side, ICE, INK, 0.834)
        for i in range(6):
            root = V((side * 0.247, 2.724 - 0.044 * i, 1.027 - 0.039 * i))
            tip = V((side * (0.626 + 0.076 * i), 2.949 - i * 0.108, 0.144 - 0.097 * i))
            quill(face, root, root.lerp(tip, 0.397) + Y * 0.112, tip, 0.091, SALMON, DAWN)
        for j in range(4):
            for i in range(7):
                p = V((side * (0.026 + 0.141 * j), 2.233 - 0.129 * i, 0.743 - 0.036 * j))
                q = p + V((side * (0.167 + 0.043 * j), -0.397 + 0.027 * j, -0.157 - 0.067 * j))
                quill(
                    m,
                    p,
                    p.lerp(q, 0.5) + Z * 0.184,
                    q,
                    0.158,
                    ROSE if j else 0xEA5C32,
                    FIRE if i % 2 else 0xF5C364,
                    X,
                )
        a = V((side * 0.392, 1.655, -0.054))
        b = V((side * 1.561, 2.276, 0.14))
        left = Carving("Pinion" + s, a)
        w = Carving("Fan" + s, b)
        parts.extend([left, w])
        left.branch(
            [(*a, 0.347), (side * 1.016, 2.018, -0.233, 0.273), (*b, 0.169)],
            gradient(CRIMSON, ROSE),
            SKIN,
            11,
            4,
        )
        left.oval(b, (0.207, 0.201, 0.184), GILT, GOLD, 12, 6)
        w.branch(
            [
                (*b, 0.169),
                (side * 2.576, 2.517, -0.018, 0.131),
                (side * 3.2, 2.946, -0.371, 0.063),
                (side * 3.752, 3.49, -0.74, 0.019),
            ],
            gradient(ROSE, FIRE),
            SKIN,
            11,
            3,
        )
        for layer in range(3):
            for j in range(10 - layer):
                t = j / (10 - layer)
                p = a.lerp(b, t) + Z * (0.072 * layer)
                end = p + V(
                    (
                        side * (0.629 + 0.329 * t - 0.171 * layer),
                        -0.969 + 0.306 * layer,
                        -1.092 + 0.413 * layer,
                    )
                )
                quill(
                    left,
                    p,
                    p.lerp(end, 0.57) + Z * 0.312,
                    end,
                    0.243 - 0.035 * layer,
                    CRIMSON if layer == 0 else SALMON,
                    [ROSE, FIRE, DAWN][layer],
                    X,
                    layer == 0,
                )
        for layer in range(3):
            n = [14, 13, 11][layer]
            for j in range(n):
                t = j / (n - 1)
                p = b + V((side * (0.017 + 1.324 * t), 0.637 * t * t, 0.139 * layer - 0.311 * t))
                end = p + V(
                    (
                        side * (1.462 - 0.376 * layer + 0.34 * t),
                        -1.264 + 2.251 * t + 0.222 * layer,
                        -1.89 + 0.597 * layer - 0.48 * t,
                    )
                )
                mid = p.lerp(end, 0.612) + V((side * 0.241, -0.251 - 0.317 * t, 0.299))
                quill(
                    w,
                    p,
                    mid,
                    end,
                    0.271 - 0.041 * layer,
                    [CRIMSON, ROSE, SALMON][layer],
                    [FIRE, SALMON, DAWN][layer],
                    Y,
                    layer == 0 and j % 2 == 0,
                )
        for j in range(6):
            u = 0.071 + j * 0.141
            p = a.lerp(b, u) + Z * 0.183
            m0 = p + V((0.163 * side, 0.4, 0.13))
            tip = p + V((side * (0.468 + 0.041 * j), 0.51, -0.189))
            ribbon(left, [p, m0, tip], 0.112, X, ROSE, DAWN, EDGE)
        talon = Carving("Talon" + s, (side * 0.256, 1.252, -0.067))
        parts.append(talon)
        talon.branch(
            [
                (*talon.pivot, 0.171),
                (side * 0.341, 0.833, -0.467, 0.134),
                (side * 0.457, 0.46, -0.2, 0.062),
                (side * 0.477, 0.349, 0.108, 0.086),
            ],
            gradient(CRIMSON, GILT),
            GOLD,
            9,
            3,
        )
        for j in range(3):
            talon.branch(
                [
                    (side * 0.471, 0.351, 0.062, 0.063),
                    (side * (0.46 + 0.156 * (j - 1)), 0.352, 0.339, 0.044),
                    (side * (0.45 + 0.23 * (j - 1)), 0.183, 0.542, 0.001),
                ],
                gradient(GILT, INK),
                GOLD,
                6,
                3,
            )
        tassels(m, (side * 0.52, 1.647, 0.541), 0.918, ROSE, DAWN)
    plaque(m, (0, 1.826, 0.854), 0.209, ROSE, ICE, 6)
    for j in range(9):
        side = (j - 4) * 0.25
        p = V((0.317 * side, 1.382, -0.843))
        tail = Carving("Tail" + str(j), p)
        parts.append(tail)
        width = 1.0 - abs(side)
        end = p + V((side * (2.926 + width * 0.619), 1.3 - 3.02 * width, -2.136 - 1.773 * width))
        mid = p.lerp(end, 0.561) - Y * (0.721 - 0.614 * width) + X * (0.847 * side)
        quill(
            tail,
            p,
            mid,
            end,
            0.311,
            CRIMSON if j % 2 else 0x27355C,
            FIRE if j % 2 else 0xF2B46C,
            X,
            True,
        )
        ribbon(tail, [p, mid + X * 0.247, end + Y * 0.211], 0.061, Y, ROSE, DAWN, EDGE, stripe=True)
        drop(tail, end, 0.413, FIRE, EDGE)
    return parts


def judge():
    # The astrologer. An ivory diviner's mask under a black court crown,
    # two constellations in the hands and a working brass armillary.
    body = Carving("Harness", (0, 1.792, 0))
    head = Carving("Mask", (0, 2.391, 0))
    chart = Carving("Clock", (0, 2.097, -0.798))
    orbit = Carving("Epicycle", chart.pivot + Z * 0.183)
    parts = [body, head, chart, orbit]
    body.lathe(
        (0, 0, 0),
        [
            (0.18, 0.446),
            (0.81, 0.581),
            (1.384, 0.409),
            (1.667, 0.346),
            (2.003, 0.576),
            (2.232, 0.649),
            (2.391, 0.38),
            (2.683, 0.142),
        ],
        gradient(INK, 0x334068),
        SKIN,
        17,
    )
    for j in range(18):
        angle = tau * j / 18
        with body.at((0, 1.743, 0), angle):
            length = 1.281 + 0.214 * cos(angle * 4.0)
            ribbon(
                body,
                [(0, 0, 0.25), (-0.051, -0.421, 0.523), (0.0, -length, 0.796)],
                0.214,
                X,
                INK,
                STORM if j % 3 == 0 else 0x33648B,
                STEEL,
            )
            for k in range(3):
                h = -0.084 - 0.13 * k
                with body.at((0, h, 0.391 + 0.036 * k)):
                    body.oval(
                        (0, 0, 0),
                        (0.108, 0.191, 0.076),
                        0x203459 if k % 2 else 0x426895,
                        ENAMEL,
                        7,
                        4,
                        smooth=False,
                    )
                    body.oval((0, 0.006, 0.063), (0.024, 0.083, 0.023), GILT, GOLD, 5, 3)
    for i in range(4):
        body.ring((0, 1.684 + 0.047 * i, 0), 0.438, 0.028, EDGE if i == 2 else GILT, GOLD, 22)
    brooch(body, (0, 1.761, 0.442), 0.164, 8, NIGHT, ICE, EDGE)
    for s in BOTH:
        for j in range(6):
            p = V((s * (0.067 + 0.056 * j), 1.78 + 0.067 * j, 0.43))
            mid = p + V((s * (0.41 + 0.033 * j), 0.094, 0.182))
            end = p + V((s * (0.332 + 0.086 * j), 0.433, -0.472))
            ribbon(body, [p, mid, end], 0.123, Y, NIGHT, STEEL if j % 2 else PEARL, EDGE)
        scroll = Carving("Sash" + limb(s), (s * 0.283, 1.731, 0.341))
        parts.append(scroll)
        for i in range(2):
            mid = V((s * (0.68 + 0.226 * i), 0.222 - 0.193 * i, 0.374))
            tip = V((s * (1.674 + 0.341 * i), 0.423 + 0.084 * i, -0.749 - i * 0.083))
            ribbon(
                scroll,
                [scroll.pivot, mid, tip],
                0.189 - i * 0.056,
                X,
                NIGHT if i else 0x234BA5,
                ICE if i else 0x98B1E6,
                EDGE,
            )
            tassels(scroll, tip, 0.472, NIGHT, ICE)
    gem(body, (0, 2.212, 0.601), 0.167, ICE)
    # Folded ivory mask over a dark under-hood.
    head.oval((0, 2.633, 0.0), (0.354, 0.436, 0.361), INK, SKIN, 17, 9)
    head.branch(
        [
            (0, 2.267, 0.211, 0.069, 0.053),
            (0, 2.496, 0.199, 0.267, 0.156),
            (0, 2.683, 0.19, 0.314, 0.161),
            (0, 2.91, 0.18, 0.246, 0.101),
            (0, 3.041, 0.116, 0.041, 0.03),
        ],
        gradient(0xA28B6E, PEARL),
        ENAMEL,
        14,
        3,
        axis=X,
    )
    head.oval((0, 2.424, 0.341), (0.116, 0.017, 0.021), 0x773447, PAINT, 8, 4)
    for s in BOTH:
        gaze(head, (s * 0.147, 2.641, 0.324), 0.102, s, ICE, NIGHT, 0.317, False, 0.239)
        for j in range(5):
            start = V((s * 0.212, 2.612 + 0.067 * j, 0.296 - 0.013 * j))
            end = V((s * (0.384 + 0.113 * j), 2.336 + 0.19 * j, -0.287 - 0.14 * j))
            ribbon(
                head,
                [start, start.lerp(end, 0.38) + X * (0.19 * s) + Y * 0.083, end],
                0.107,
                Y,
                INK,
                STEEL if j > 1 else STORM,
                EDGE,
            )
        drop(head, (s * 0.328, 2.34, 0.159), 0.389, ICE, EDGE)
        with head.at((s * 0.292, 2.894, 0.073), s * 0.391):
            for i in range(4):
                end = V((s * (0.057 + 0.116 * i), 0.715 - 0.149 * i, -0.243))
                ribbon(head, [(0, 0, 0), end * 0.61 + Y * 0.149, end], 0.082, X, NIGHT, PEARL, EDGE)
        line = Carving("Veil" + limb(s), (s * 0.161, 2.686, -0.193))
        parts.append(line)
        for j in range(7):
            a = line.pivot + X * (s * 0.041 * j)
            b = a + V((s * (0.51 + 0.149 * j), -0.392 + 0.031 * j, -0.541))
            end = V((s * (0.417 + 0.166 * j), 0.364 + 0.291 * j, -1.336))
            ribbon(line, [a, b, end], 0.161, X, INK, 0x4363B7 if j % 2 else NIGHT, STEEL, stripe=True)
    gem(head, (0, 2.836, 0.329), 0.077, PLUM)
    head.lathe(
        (0, 2.847, 0),
        [
            (0, 0.363),
            (0.149, 0.434),
            (0.186, 0.424),
            (0.231, 0.336),
            (0.551, 0.213),
            (0.618, 0.114),
            (0.726, 0.04),
        ],
        NIGHT,
        ENAMEL,
        13,
    )
    for i in range(3):
        head.ring((0, 2.913 + 0.074 * i, 0), 0.404, 0.017, EDGE, GOLD, 20, 5)
    for j in range(9):
        with head.at(yaw=tau * j / 9):
            shard(head, (0, 3.032, 0.371), (0, 3.73, 0.312), 0.073, GILT, STEEL, GOLD)
    for q in range(6):
        a = q * tau / 6
        with chart.at(chart.pivot, rotation=rot(a)):
            for s in BOTH:
                chart.tube(
                    [
                        (0.0, 1.192, 0.08),
                        (0.216 * s, 1.361, 0.069),
                        (0.203 * s, 1.731, 0.048),
                        (0, 1.834, 0.096),
                    ],
                    0.031,
                    EDGE,
                    GOLD,
                    5,
                )
            plaque(chart, (0, 1.624, 0.098), 0.219, INK, PLUM, 5)
            shard(chart, (0, 1.853, 0.113), (0, 2.153, 0.083), 0.103, GILT, EDGE)
        with orbit.at(orbit.pivot, rotation=rot(a + pi / 6)):
            orbit.tube(
                [(0, 0.82, 0.0), (0, 1.113, 0.0), (0, 1.537, 0.0), (0, 2.479, 0.0)],
                [0.021, 0.196, 0.126, 0.002],
                gradient(INK, ICE),
                GLASS,
                5,
                axis=X,
                smooth=False,
            )
            for s in BOTH:
                ribbon(
                    orbit,
                    [(0.0, 1.26, 0.107), (s * 0.27, 1.184, 0.041), (s * 0.301, 1.672, 0.078)],
                    0.091,
                    X,
                    BRONZE,
                    EDGE,
                    EDGE,
                    stripe=True,
                )
            gem(orbit, (0, 1.271, 0.186), 0.081, ICE)
    for r, w, c in [
        (1.236, 0.049, GILT),
        (1.43, 0.019, EDGE),
        (1.471, 0.017, STEEL),
        (1.814, 0.047, GILT),
        (1.85, 0.013, EDGE),
    ]:
        arc(chart, chart.pivot, r, w, c, 49)
    for k in range(66):
        with chart.at(chart.pivot, rotation=rot(tau * k / 66)):
            chart.block((0, 1.388, 0.019), (0.019, 0.094 + 0.054 * (k % 3 == 0), 0.029), EDGE, GOLD, 0)
    arc(orbit, orbit.pivot, 1.027, 0.023, STEEL, 44)
    for s in BOTH:
        shoulder = V((0.538 * s, 2.231, 0.008))
        hand = V((s * 1.193, 1.97, 0.746))
        sleeve = Carving("Sleeve" + limb(s), shoulder)
        body.oval(shoulder, 0.283, NIGHT, ENAMEL, 12, 6)
        parts.append(sleeve)
        sleeve.branch(
            [
                (*shoulder, 0.237),
                (0.874 * s, 2.004, 0.141, 0.289),
                (s * 1.047, 1.824, 0.316, 0.277),
                (*hand, 0.137),
            ],
            gradient(INK, STORM),
            ENAMEL,
            11,
            3,
        )
        for j in range(8):
            a = shoulder + V((s * 0.019 * j, -0.032 * j, 0.036 * j))
            end = V((s * (0.791 + 0.184 * j), 0.431 + 0.157 * j, 0.033 - 0.082 * j))
            ribbon(
                sleeve,
                [a, V((s * (1.357 + 0.047 * j), 1.651, 0.347)), end],
                0.239,
                X,
                0x372470,
                STEEL if j % 3 == 0 else 0x35557D,
                EDGE,
            )
        sleeve.oval(hand, (0.168, 0.131, 0.223), 0xD8BA93, SKIN, 10, 6)
        for j in range(5):
            p = hand + V((s * (j - 2) * 0.057, 0.0, 0.116))
            sleeve.branch(
                [
                    (*p, 0.042),
                    (*(p + V((s * 0.056, 0.071, 0.161))), 0.032),
                    (*(p + V((s * 0.083, 0.211, 0.193))), 0.011),
                ],
                gradient(GILT, EDGE),
                GOLD,
                6,
                3,
            )
        token = Carving("Sun" + limb(s), hand + Y * 0.614 + Z * 0.103)
        parts.append(token)
        tone = ICE if s == 1 else FIRE
        arc(token, token.pivot, 0.314, 0.019, EDGE, 23)
        for j in range(7):
            a = tau * j / 7
            d = V((sin(a), cos(a), 0))
            token.oval(token.pivot + d * 0.314, 0.031, tone, LIGHT, 6, 4)
        token.oval(token.pivot, 0.149, tone, LIGHT, 11, 6)
        with token.at(token.pivot, rotation=rot(0.71)):
            token.ring((0, 0, 0), 0.238, 0.022, GILT, GOLD, 21, 5)
    return parts


KIT = {"Islet": turtle, "Drummer": bull, "Cinnabar": phoenix, "Astrologer": judge}
