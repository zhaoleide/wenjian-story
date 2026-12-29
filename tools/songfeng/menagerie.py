"""Mortal realm bestiary. Articulated models share skeletal conventions but
have authored profiles, ornament, faces and material palettes for each habitat.
Axes in metres with +Y upright and +Z facing the player, as in forge.py.
"""

from math import cos, sin, pi, tau
from functools import partial

from forge import (
    BOTH,
    ORIGIN,
    Y,
    X,
    Z,
    PAINT,
    STONE,
    GOLD,
    LIGHT,
    GLASS,
    INK,
    TIMBER,
    TILE,
    Carving,
    Matrix,
    V,
    polar,
    colors,
    shade,
    mix,
    clamp,
    rgba,
    samples,
)
from terrace import GILT, EDGE, BRONZE
from relief import scales
from spirits import NIGHT, BONE, SNOW
import spirits
import bestiary as heritage

R = Matrix.Rotation
side = heritage.lr
INK_BLUE = 0x142339
IVORY = 0xFFF2CD
SHADOW = 0x1B0D25


def gradient(root, tip, extent=1.0):
    return lambda u, v: colors(root, tip, v**extent)


def rewrite(parts, coat, dark, light):
    """Keep carved gold and bone. Ink existing plumage with the new local palette."""
    for m in parts:
        for i, (c, b) in enumerate(zip(m.dyes, m.inks)):
            kind = round(b[0] * 16)
            if kind == LIGHT:
                m.dyes[i] = rgba(light)
            elif kind in (PAINT, INK, GLASS, TIMBER) and max(c[:3]) > 0.11:
                value = max(c[:3])
                colour = colors(dark, coat, clamp((value - 0.27) * 1.527))
                if min(c[:3]) > 0.736:
                    colour = colors(coat, SNOW, 0.692)
                m.dyes[i] = rgba(shade(colour, 0.725 + 0.193 * value))
    return {m.name: m for m in parts}


def shard(m, start, end, width, c, tip=EDGE, kind=GOLD, sections=6, axis=None):
    a, b = V(start), V(end)
    m.tube(
        [a, a.lerp(b, 0.264), a.lerp(b, 0.59), b],
        [width * 0.7, width, width * 0.67, 0.0006],
        [shade(c, 0.5), c, colors(c, tip, 0.46), tip],
        kind,
        sections,
        axis=axis,
        smooth=False,
        twist=0.218,
    )


def tuft(m, a, b, w, col, tip, bend=0.027, kind=PAINT, axis=X):
    a, b = V(a), V(b)
    p = a.lerp(b, 0.35) + Y * bend
    q = a.lerp(b, 0.76) + Y * (bend * 0.89)
    m.branch(
        [(*a, w * 0.43, w * 0.44), (*p, w, w * 0.74), (*q, w * 0.437, w * 0.333), (*b, 0.001, 0.001)],
        gradient(col, tip, 1.8),
        kind,
        7,
        2,
        axis=axis,
    )


def gem(m, where, r, light, s=1.0):
    with m.at(where, scale=r):
        m.oval((0, 0, 0), (1.0, 1.24 * s, 0.52), GILT, GOLD, 9, 5)
        m.oval((0, 0, 0.234), (0.707, 0.93 * s, 0.473), light, LIGHT, 8, 4, smooth=False)
        m.oval((-0.123, 0.221, 0.696), (0.17, 0.232, 0.061), 0xFFFFEC, LIGHT, 6, 4)


def gaze(m, at, w, sign, light, dark, angle=0.42, pupil=True, slant=0.272):
    with m.at(at, rotation=R(sign * angle, 3, "Y") @ R(sign * slant, 3, "Z"), scale=w):
        m.oval(ORIGIN, (1.29, 0.734, 0.338), dark, PAINT, 13, 6)
        m.oval((0, -0.093, 0.162), (0.987, 0.488, 0.26), light, LIGHT, 12, 6)
        m.branch(
            [
                (-0.963 * sign, 0.253, 0.271, 0.096),
                (0.063 * sign, 0.489, 0.392, 0.155),
                (1.147 * sign, 0.426, 0.204, 0.132),
                (1.539 * sign, 0.519, 0.144, 0.01),
            ],
            SHADOW,
            PAINT,
            6,
            2,
        )
        if pupil:
            m.oval((-0.03, -0.063, 0.412), (0.168, 0.461, 0.079), NIGHT, PAINT, 9, 5)
            m.oval((-0.217, 0.113, 0.449), (0.142, 0.144, 0.077), 0xFFFCF2, LIGHT, 7, 5)


def mane(m, centre, radius, segments, length, body, edge, fur=True):
    for j in range(segments):
        angle = tau * (j + 0.174) / segments
        radial = V((sin(angle), cos(angle), 0))
        base = V(centre) + radial * radius
        end = (
            base
            + radial * length * (0.734 + 0.26 * sin(angle * 4.21))
            - Z * length * (0.924 + 0.2 * cos(j * 2.73))
            - Y * 0.079
        )
        tuft(
            m,
            base,
            end,
            radius * (0.536 if fur else 0.387),
            body,
            edge,
            0.072 if fur else 0.003,
            PAINT if fur else GOLD,
            radial.cross(Z),
        )


def quadruped(form, coat, dark, light):
    bear = form == "bear"
    fanged = form in ("boar", "rhino")
    great = form in ("direwolf", "storm", "stone_lion", "lion", "starwolf")
    lion = form in ("lion", "stone_lion", "tiger", "storm")
    wolf = form in ("direwolf", "wolf", "starwolf")
    width = 1.0 if wolf else 1.498 if (bear or fanged) else 1.19
    belly = colors(coat, IVORY, 0.536)
    chest = Carving("Chest")
    neck = 0.903 if wolf else 0.846 if fanged else 0.98
    chest.branch(
        [
            (0, 0.821, -0.811, 0.087, 0.136),
            (0, 0.816, -0.569, 0.299 * width, 0.321),
            (0, 0.833, -0.21, 0.254 * width, 0.266 * width),
            (0, 0.856, 0.172, 0.308 * width, 0.361 * width),
            (0, 0.927, 0.429, 0.327 * width, 0.421),
            (0, neck + 0.242, 0.592, 0.229 * width, 0.303),
            (0, neck + 0.392, 0.718, 0.177, 0.185),
        ],
        lambda u, v: colors(
            belly, colors(coat, dark, 0.239 + sin(u * tau) * 0.388), clamp((sin(u * tau) + 0.831) * 2.92)
        ),
        PAINT,
        18,
        4,
        axis=X,
    )
    parts = [chest]
    for sign in BOTH:
        for rear in [False, True]:
            leg = ("Rear" if rear else "Fore") + side(sign)
            x = sign * (0.192 if rear else 0.218) * width
            z = -0.511 if rear else 0.384
            hip = V((x, 0.862, z))
            knee = V((x, 0.346, z + (-0.184 if rear else 0.018)))
            toe = V((x, 0.086, z + (0.012 if rear else 0.103)))
            upper = Carving(leg, hip)
            paw = Carving("Paw" + leg, knee)
            size = 1.0 if wolf else 1.51 if bear else 1.269
            upper.branch(
                [
                    (x, 0.987, z, 0.107 * size, 0.144 * size),
                    (x, 0.799, z, 0.164 * size, 0.231 * size),
                    (x, 0.642, z + (0.136 if rear else -0.071), 0.122 * size, 0.16 * size),
                    (x, 0.542, z + (0.107 if rear else -0.064), 0.085 * size, 0.127 * size),
                    (*knee, 0.07 * size, 0.073 * size),
                ],
                gradient(coat, dark, 1.75),
                PAINT,
                10,
                3,
                axis=X,
            )
            upper.oval(knee, 0.087 * size, dark, PAINT, 10, 5)
            paw.tube(
                [knee, knee.lerp(toe, 0.684), toe],
                [0.079 * size, 0.057 * size, 0.088 * size],
                gradient(dark, coat),
                PAINT,
                9,
            )
            paw.oval(toe, (0.103 * size, 0.083, 0.143 * size), dark, PAINT, 11, 6)
            for j in range(-1, 2):
                end = toe + V((j * 0.058 * size, -0.014, (0.114 - 0.019 * abs(j)) * size))
                paw.oval(
                    end, (0.043 * size, 0.061, 0.073 * size), colors(coat, dark, 0.476), PAINT, 8, 5
                )
                shard(paw, end + Z * 0.042, end + Z * 0.131 - Y * 0.053, 0.028, IVORY)
            for j in range(3 if great or bear else 1):
                band = knee.lerp(toe, 0.26 + j * 0.147)
                paw.ring(
                    band,
                    0.086 * size,
                    0.012 if j != 1 else 0.02,
                    EDGE if j != 1 else light,
                    GOLD if j != 1 else LIGHT,
                    10,
                    5,
                )
            if great or bear or form == "rhino":
                for j in range(3):
                    q = hip + V((sign * (0.071 + 0.037 * j), 0.128 - 0.107 * j, -0.018 * j))
                    upper.lathe(
                        q,
                        [
                            (-0.111, (0.13, 0.2)),
                            (-0.096, (0.151, 0.231)),
                            (0.025, (0.154, 0.217)),
                            (0.178, (0.029, 0.101)),
                        ],
                        [EDGE, GILT, dark, coat],
                        GOLD,
                        9,
                        smooth=False,
                    )
                shard(
                    upper, hip + X * (sign * 0.116), hip + V((0.284 * sign, 0.314, -0.329)), 0.119, GILT
                )
            parts.extend([upper, paw])
    # Separately posed lower and upper mane. A dark stripe follows the shoulder line.
    mane(chest, (0, neck + 0.074, 0.449), 0.258 * width, 17, 0.321 * width, dark, coat)
    if lion or bear:
        mane(chest, (0, neck + 0.17, 0.547), 0.267 * width, 16, 0.412 * width, coat, light)
    if fanged or great:
        for j in range(6):
            loc = V((0, 1.216 - 0.048 * j, 0.425 - 0.173 * j))
            shard(chest, loc, loc + V((0, 0.46 - 0.041 * j, -0.2)), 0.117, coat, light, GLASS)
    for sign in BOTH:
        for j in range(5):
            p = V((sign * width * (0.213 if j < 3 else 0.254), 1.102 - 0.034 * j, 0.22 - 0.184 * j))
            chest.branch(
                [
                    (*p, 0.032),
                    (*(p + V((sign * 0.091 * width, -0.108, -0.06))), 0.03),
                    (*(p + V((sign * 0.052 * width, -0.267, -0.176))), 0.001),
                ],
                colors(dark, light, 0.317),
                PAINT,
                6,
                2,
            )
    chest.ring((0, neck, 0.478), 0.312 * width, 0.032, GILT, GOLD, 21, 6)
    gem(chest, (0, neck - 0.029, 0.502 + 0.326 * width), 0.092, light, 1.2)
    head = Carving("Head", (0, neck + 0.158, 0.546))
    center = V((0, neck + 0.231, 0.739))
    with head.at(center, scale=1.19 if bear or fanged else 1.0):
        reach = 0.512 if wolf else 0.451 if fanged else 0.377
        head.branch(
            [
                (0, 0.006, -0.267, 0.141, 0.158),
                (0, 0.021, -0.122, 0.31, 0.29),
                (0, 0.025, 0.05, 0.324, 0.281),
                (0, 0.013, 0.204, 0.251, 0.194),
                (0, -0.036, 0.29, 0.152, 0.119),
                (0, -0.038, reach, 0.098, 0.075),
            ],
            lambda u, v: colors(belly, coat, clamp((sin(u * tau) + 0.436) * 2.19)),
            PAINT,
            19,
            3,
            axis=X,
        )
        head.branch(
            [
                (0, -0.123, 0.05, 0.166, 0.101),
                (0, -0.184, 0.248, 0.141, 0.061),
                (0, -0.167, reach, 0.071, 0.043),
            ],
            gradient(belly, dark),
            PAINT,
            11,
            3,
            axis=X,
        )
        head.oval((0, -0.017, reach), (0.116, 0.074, 0.067), dark, PAINT, 11, 6)
        for sign in BOTH:
            gaze(head, (sign * 0.181, 0.066, 0.235), 0.108, sign, light, SHADOW, 0.631)
            head.oval((sign * 0.049, -0.01, reach + 0.049), (0.02, 0.025, 0.017), SHADOW, INK, 7, 4)
            tuft(
                head,
                (sign * 0.037, 0.067, 0.277),
                (sign * 0.346, 0.196, 0.057),
                0.058,
                dark,
                coat,
                0.028,
            )
            if bear or lion:
                head.oval((sign * 0.246, 0.217, -0.09), (0.108, 0.114, 0.077), dark, PAINT)
                head.oval((sign * 0.244, 0.217, -0.034), (0.074, 0.087, 0.044), belly)
            else:
                a = V((sign * 0.174, 0.185, -0.021))
                b = V((sign * (0.459 if fanged else 0.274), 0.287 if fanged else 0.466, -0.203))
                tuft(head, a, b, 0.132, dark, coat, 0.059)
                tuft(
                    head, a + Z * 0.084, b + Z * 0.043, 0.084, colors(coat, 0xF48981, 0.49), dark, 0.063
                )
            for j in range(3):
                tuft(
                    head,
                    (sign * 0.186, -0.08 + 0.041 * j, 0.122),
                    (sign * (0.332 + j * 0.041), -0.276 + j * 0.089, -0.129),
                    0.106,
                    coat,
                    dark,
                )
            for j in range(2):
                a = V((sign * (0.129 - 0.031 * j), -0.107, reach - 0.164 + j * 0.103))
                shard(
                    head, a, a + V((sign * 0.017, -0.084 - j * 0.04, 0.023)), 0.033, IVORY, IVORY, PAINT
                )
            if fanged:
                head.branch(
                    [
                        (sign * 0.125, -0.174, 0.281, 0.068),
                        (sign * 0.248, -0.089, 0.396, 0.056),
                        (sign * 0.237, 0.085, 0.468, 0.004),
                    ],
                    gradient(0xC59A73, IVORY),
                    PAINT,
                    9,
                    4,
                )
            if great or form == "rhino":
                head.branch(
                    [
                        (sign * 0.133, 0.144, 0.064, 0.089),
                        (sign * 0.293, 0.321, -0.073, 0.083),
                        (sign * 0.291, 0.431, -0.326, 0.048),
                        (sign * 0.361, 0.556, -0.543, 0.002),
                    ],
                    gradient(BRONZE, EDGE),
                    GOLD,
                    9,
                    4,
                )
        gem(head, (0, 0.156, 0.238), 0.045, light)
        for sign in BOTH:
            if form == "direwolf":
                # Silver crescent and three snow-bright splines on the cheek.
                head.branch(
                    [
                        (sign * 0.039, 0.151, 0.214, 0.029),
                        (sign * 0.22, 0.254, 0.168, 0.052),
                        (sign * 0.273, 0.398, 0.081, 0.059),
                        (sign * 0.242, 0.548, 0.04, 0.031),
                        (sign * 0.074, 0.653, 0.063, 0.001),
                    ],
                    gradient(GILT, IVORY),
                    GOLD,
                    8,
                    3,
                )
                for j in range(3):
                    p = V((sign * 0.281, 0.069 - j * 0.051, 0.163))
                    tuft(
                        head,
                        p,
                        p + V((sign * 0.173, 0.096 - j * 0.063, -0.279)),
                        0.046,
                        light,
                        SNOW,
                        0.013,
                        GLASS,
                    )
            if form == "lion":
                for j in range(6):
                    a = pi * (0.031 + 0.128 * j)
                    d = V((sin(a) * sign, cos(a), -0.17))
                    tuft(
                        head,
                        d * 0.19,
                        d * 0.717 + Y * 0.124,
                        0.118,
                        dark,
                        light,
                        0.123,
                        GLASS,
                        d.cross(Z),
                    )
        if form == "direwolf":
            gem(head, (0, 0.344, 0.113), 0.061, light, 1.532)
        if form in ("rhino", "storm"):
            head.branch(
                [
                    (0, 0.081, 0.288, 0.119),
                    (0, 0.262, 0.284, 0.108),
                    (0, 0.413, 0.317, 0.087),
                    (0, 0.781, 0.446, 0.003),
                ],
                gradient(BRONZE, EDGE),
                GOLD,
                9,
                4,
            )
            tuft(head, (0, 0.231, 0.389), (0, 0.734, 0.451), 0.029, light, light, 0.0, LIGHT)
        if form in ("lion", "stone_lion", "direwolf", "starwolf"):
            mane(head, (0, 0.036, -0.051), 0.253, 17, 0.369, coat, light, fur=form != "stone_lion")
    if form == "starwolf":
        for sign in BOTH:
            for j in range(6):
                p = V((0.192 * sign, 1.113 - j * 0.052, 0.239 - 0.114 * j))
                tip = p + V((sign * (0.383 + j * 0.038), 0.697 - 0.031 * j, -1.231 + j * 0.114))
                shard(chest, p, tip, 0.111, coat, light, GLASS)
                shard(chest, p + X * (0.071 * sign), tip + X * (0.026 * sign), 0.021, GILT)
    if form == "stone_lion":
        for sign in BOTH:
            for j in range(9):
                a = j * pi / 8.0
                p = V((sin(a) * sign * 0.382, neck + 0.261 + cos(a) * 0.356, 0.661))
                chest.oval(p, 0.119, colors(dark, coat, 0.72), STONE, 10, 6)
                gem(chest, p + Z * 0.098, 0.051, light)
    parts.append(head)
    tail = Carving("Tail", (0, 0.851, -0.642))
    if wolf or lion:
        curl = 1.0 if wolf else 0.372
        tail.branch(
            [
                (0, 0.86, -0.604, 0.104),
                (0.048, 0.769, -0.926, 0.149 * curl),
                (0.123, 0.536, -1.232, 0.184 * curl),
                (0.198, 0.429, -1.599, 0.151 * curl),
                (0.197, 0.544, -1.826, 0.104 * curl),
                (0.147, 0.729, -1.966, 0.006),
            ],
            gradient(dark, coat),
            PAINT,
            11,
            3,
        )
        for j in range(5):
            a = j * tau / 5
            tuft(
                tail,
                (0.193, 0.5, -1.765),
                (0.158 + sin(a) * 0.18, 0.826 + cos(a) * 0.113, -2.163),
                0.081,
                coat,
                light,
            )
    else:
        tail.oval((0, 0.897, -0.746), (0.122, 0.117, 0.136), coat)
    parts.append(tail)
    return parts


def make_creature(rig, form, coat, dark, light):
    return globals()[rig](form, coat, dark, light)


def beast(form, coat, dark, light):
    deer = form in ("jade", "plume")
    if not deer and form not in ("swift", "peach", "torch", "ninetails"):
        return quadruped(form, coat, dark, light)
    parts = heritage.deer(form == "jade") if deer else spirits.animal(form == "ninetails")
    group = rewrite(parts, coat, dark, light)
    if deer:
        for sign in BOTH:
            for j in range(6 if form == "plume" else 3):
                p = V((sign * 0.272, 1.03, 0.327 - j * 0.082))
                q = p + V((sign * (0.59 - 0.068 * j), 0.451 - 0.116 * j, -0.887 + j * 0.052))
                tuft(group["Chest"], p, q, 0.107, coat, light, 0.29, PAINT, Y)
                shard(group["Chest"], p, q, 0.018, GILT)
        return parts
    if form == "ninetails":
        for part in parts:
            if not part.name.startswith("Tail"):
                continue
            for j, point in enumerate(part.vertices):
                if point[2] > 0.019:
                    tone = colors(
                        colors(dark, coat, 0.588 + 0.35 * point[2]),
                        IVORY,
                        clamp((point[2] - 0.498) * 1.72),
                    )
                    part.dyes[j] = rgba(tone)
        for i in range(4):
            s = (-1) ** i
            tail = Carving("Tail" + str(6 + i), (0, 0.82, -0.664))
            parts.append(tail)
            k = i // 2
            shape = [
                (0, 0.816, -0.623, 0.074),
                (s * 0.32, 1.056, -1.036, 0.118),
                (s * (0.674 - 0.476 * k), 1.644, -1.359, 0.196),
                (s * (1.228 - 0.723 * k), 2.156, -1.511, 0.287),
                (s * (1.491 - 0.97 * k), 2.583 + 0.236 * k, -1.671, 0.224),
                (s * (1.722 - 1.413 * k), 2.834 + 0.417 * k, -1.687, 0.124),
                (s * (2.003 - 1.476 * k), 3.014 + 0.526 * k, -1.853, 0.003),
            ]
            tail.branch(
                shape,
                lambda u, v: colors(colors(dark, coat, v), 0xFFF4D5, clamp((v - 0.614) * 3.1)),
                PAINT,
                14,
                4,
            )
            for j in range(5):
                q = V(shape[-1][:3]) + V((s * (0.024 + 0.093 * j), -0.142 * j, -0.071 * j))
                p = V(shape[4][:3]) + V((s * 0.127, -0.04, 0.053 * j))
                tuft(tail, p, q, 0.114, coat, IVORY, 0.14)
            for j in range(3):
                a = V(shape[2][:3]) + V((-0.118 * s, -0.114 * j, 0.09))
                line = [a, a + V((-0.094 * s, 0.121, 0.121)), a + V((0.161 * s, 0.317, 0.122))]
                tail.tube(line, [0.004, 0.014, 0.004], EDGE, GOLD, 5)
        heritage.diadem(group["Head"], (0, 1.559, 0.468), 0.554, light, 15)
    for sign in BOTH:
        m = group["Head"]
        for j in range(2 if form == "torch" else 4):
            p = V((sign * 0.126, 1.391, 0.738 - j * 0.04))
            q = p + V((sign * (0.117 + 0.051 * j), 0.279 + 0.05 * j, -0.193))
            tuft(m, p, q, 0.069, coat, light)
        gem(m, (sign * 0.263, 1.276, 0.796), 0.039, light)
    return parts


def bird(form, coat, dark, light):
    parts = heritage.phoenix(form == "plume")
    m = rewrite(parts, coat, dark, light)["Head"]
    for s in BOTH:
        for j in range(3):
            a = V((0.091 * s, 0.566, 0.491))
            tuft(m, a, a + V((s * (0.171 + j * 0.042), 0.291 - j * 0.094, -0.468)), 0.071, dark, light)
    return parts


def moth(form, coat, dark, light):
    bat = form == "bat"
    queen = form == "queen"
    root = Carving("Chest")
    face = Carving("Head", (0, 0.06, 0.233))
    parts = [root, face]
    root.branch(
        [
            (0, -0.261, -0.682, 0.02),
            (0, -0.136, -0.372, 0.137),
            (0, 0.012, -0.03, 0.168),
            (0, 0.054, 0.106, 0.214),
            (0, 0.091, 0.264, 0.11),
        ],
        gradient(dark, coat),
        PAINT,
        11,
        3,
    )
    face.oval((0, 0.143, 0.268), (0.184, 0.174, 0.171), dark)
    gem(face, (0, 0.231, 0.416), 0.031, light)
    if queen:
        heritage.diadem(face, (0, 0.251, 0.17), 0.344, light, 13)
    for j in range(4):
        r = 0.151 * (1 - 0.141 * j)
        with root.at((0, -0.053 * j, -0.16 - 0.109 * j), rotation=R(1.127, 3, "X")):
            root.ring(
                ORIGIN,
                r,
                0.019 if j % 2 else 0.012,
                GILT if j % 2 else light,
                GOLD if j % 2 else LIGHT,
                13,
                5,
            )
    for s in BOTH:
        gaze(face, (s * 0.089, 0.143, 0.411), 0.067, s, light, dark)
        if bat:
            tuft(face, (s * 0.107, 0.211, 0.179), (s * 0.37, 0.581, 0.114), 0.126, coat, dark)
            tuft(face, (s * 0.109, 0.216, 0.28), (s * 0.349, 0.536, 0.163), 0.07, 0xF78994, dark)
            shard(
                face, (s * 0.063, 0.041, 0.388), (s * 0.062, -0.074, 0.412), 0.027, IVORY, IVORY, PAINT
            )
        else:
            tip = V((s * 0.439, 0.592, 0.269))
            face.branch(
                [
                    (s * 0.089, 0.278, 0.31, 0.024),
                    (s * 0.198, 0.499, 0.287, 0.014),
                    (s * 0.35, 0.614, 0.279, 0.013),
                    (*tip, 0.02),
                ],
                GILT,
                GOLD,
                6,
                4,
            )
            face.oval(tip, (0.044, 0.059, 0.039), light, LIGHT, 8, 5)
        wing = Carving("Wing" + side(s), (s * 0.132, 0.02, 0.067))
        parts.append(wing)
        for j in range(3):
            root.branch(
                [
                    (s * 0.08, 0, 0.091 - j * 0.145, 0.027),
                    (s * 0.274, -0.072, 0.07 - j * 0.096, 0.023),
                    (s * 0.306, -0.14, 0.176 - 0.182 * j, 0.017),
                    (s * 0.379, -0.198, 0.127 - 0.18 * j, 0.004),
                ],
                dark,
                PAINT,
                6,
                2,
            )
        if bat:
            elbow = V((s * 0.693, 0.414, 0.261))
            wing.branch(
                [
                    (s * 0.094, 0.03, 0.046, 0.072),
                    (s * 0.476, 0.146, -0.011, 0.056),
                    (*elbow, 0.047),
                    (s * 1.138, 0.296, 0.091, 0.046),
                    (s * 1.494, 0.174, -0.204, 0.006),
                ],
                gradient(dark, coat),
                PAINT,
                8,
                3,
            )
            shard(wing, elbow, elbow + V((s * 0.137, 0.085, 0.235)), 0.053, IVORY)
            anchors = [
                V((1.49 * s, 0.174, -0.204)),
                V((1.163 * s, -0.114, -0.584)),
                V((0.797 * s, -0.223, -0.706)),
                V((s * 0.427, -0.268, -0.649)),
                V((s * 0.129, -0.073, -0.246)),
                V((s * 0.139, 0.076, 0.044)),
            ]
            for anchor in anchors:
                wing.tube(
                    [elbow, elbow.lerp(anchor, 0.491) + Y * 0.066, anchor],
                    [0.047, 0.028, 0.011],
                    dark,
                    PAINT,
                    7,
                )
            for a, b in zip(anchors, anchors[1:]):

                def skin(u, v):
                    end = a.lerp(b, u).lerp(elbow, 0.196 * sin(pi * u))
                    return elbow.lerp(end, 0.005 + 0.995 * v) + Y * (
                        0.059 * sin(v * pi) + 0.049 * v * sin(u * pi)
                    )

                wing.patch(
                    7,
                    8,
                    skin,
                    lambda u, v: colors(
                        dark, coat, 0.191 + 0.927 * sin(u * pi) ** 0.4 * sin(v * pi) ** 0.25
                    ),
                )
                wing.tube([skin(i / 10.0, 1.0) for i in range(11)], 0.009, coat, GLASS, 5)
            continue

        def panel(u, v, top):
            # Veins radiate from the thorax to a lobed, scalloped outer edge.
            t = 0.004 + 0.996 * v
            if top:
                dx = 0.642 + 0.669 * sin(pi * (0.123 + 0.877 * u)) ** 0.562
                dy = 0.294 + 0.756 * (1.0 - u) + 0.039 * sin(u * 26)
                dz = 0.682 - 1.061 * u
            else:
                dx = 0.441 + 0.658 * sin(pi * u) ** 0.626
                dy = 0.362 - 0.846 * u
                dz = -0.323 - 0.557 * u
            k = t * (1.0 + 0.038 * cos(9 * pi * u))
            return V(
                (
                    s * 0.113 + s * dx * k,
                    dy * k - 0.056 * sin(t * pi) + 0.017 * sin(t * 7 * pi + u * 19),
                    dz * k + 0.089 * cos(t * pi / 2),
                )
            )

        def membranes(u, v):
            col0 = colors(dark, coat, clamp((v - 0.11) * 2.56))
            if v > 0.874:
                return colors(dark, light, 0.178 + (0.731 if v > 0.965 else 0.0))
            return colors(col0, light, 0.326 * sin(u * 19.0 + v * 9.0) ** 2)

        for top in (True, False):
            fun = partial(panel, top=top)
            wing.patch(33, 19, fun, membranes, GLASS, flip=(s > 0) == top)
            for j in range(7):
                wing.tube(
                    [fun(j / 6.0, 0.08 + 0.092 * i) for i in range(11)],
                    0.012 if j in (0, 6) else 0.007,
                    GILT,
                    GOLD,
                    5,
                )
            for r, c, g in [(0.907, GILT, 0.011), (0.99, dark, 0.019), (0.687, light, 0.005)]:
                wing.tube([fun(j / 32, r) for j in range(33)], g, c, LIGHT if c == light else GOLD, 5)
            for j in range(5):
                a = fun(0.1 + 0.192 * j, 0.814)
                wing.oval(a, 0.031, light, LIGHT, 7, 4)
            spot = fun(0.428, 0.581)
            for j, (r, c) in enumerate([(0.164, dark), (0.132, EDGE), (0.095, coat), (0.052, light)]):
                wing.oval(
                    spot + V((0, 0.018 * j, 0.006 * j)),
                    (r, 0.064, r * 0.922),
                    c,
                    LIGHT if j == 3 else PAINT,
                    11,
                    6,
                )
        for j in range(2 if queen else 1):
            end = V((s * (0.688 + 0.276 * j), -0.938, -1.331 - 0.341 * j))
            wing.branch(
                [
                    (*panel(0.718, 0.856, False), 0.064),
                    (s * 0.741, -0.561, -1.077, 0.081),
                    (s * (0.548 + 0.171 * j), -0.844, -1.296 - j * 0.302, 0.046),
                    (*end, 0.014),
                ],
                gradient(coat, dark),
                PAINT,
                7,
                4,
            )
            gem(wing, end, 0.058, light)
    return parts


def crawler(form, coat, dark, light):
    crab = form == "crab"
    scorpion = form == "scorpion"
    radius = 0.614 if crab else 0.321
    xwidth = 1.18 if crab else 0.938
    m = Carving("Shell")
    head = Carving("Head", (0, 0.585, 0.369))
    parts = [m, head]
    m.oval((0, 0.598, -0.062), (radius, 0.319, 0.477), gradient(dark, coat), PAINT, 16, 9)
    if crab:
        m.lathe(
            ORIGIN,
            [
                (0.386, (0.412, 0.318)),
                (0.527, (0.667, 0.474)),
                (0.566, (0.72, 0.481)),
                (0.779, (0.651, 0.418)),
                (0.896, (0.287, 0.248)),
                (0.924, 0.036),
            ],
            [dark, coat, GILT, coat, colors(coat, IVORY, 0.27), EDGE],
            GOLD,
            14,
            angle=pi / 14,
        )
        for sign in BOTH:
            for j in range(4):
                start = V((sign * 0.487, 0.697, 0.25 - 0.201 * j))
                shard(m, start, start + V((sign * (0.273 + 0.032 * j), 0.179, 0.054)), 0.103, coat)
    elif scorpion:
        for j in range(5):
            p = V((0, 0.569, -0.167 - j * 0.146))
            m.oval(p, (0.392 - 0.031 * j, 0.255 - 0.024 * j, 0.194), gradient(dark, coat), GOLD, 12, 7)
            m.oval(p + Y * (0.248 - j * 0.022), (0.087, 0.018, 0.046), light, LIGHT, 8, 4)
        # Segmented stinger has its own hinge for a high attack arc.
        tail = Carving("Tail", (0, 0.564, -0.682))
        parts.append(tail)
        curve = samples(
            [
                (0, 0.597, -0.662),
                (0, 0.676, -1.162),
                (0, 1.21, -1.36),
                (0, 1.682, -0.897),
                (0, 1.678, -0.302),
            ],
            3,
        )
        for j, (a, b) in enumerate(zip(curve, curve[1:])):
            v = V(a)
            w = V(b)
            r = 0.094 + 0.019 * cos(j * 0.78)
            tail.tube(
                [v, v.lerp(w, 0.26), v.lerp(w, 0.781), w],
                [r * 0.781, r * 1.36, r * 1.26, r],
                [dark, coat, coat, GILT],
                GLASS,
                9,
            )
            tail.oval(v, r * 0.872, light, LIGHT, 8, 5)
        tail.branch(
            [
                (0, 1.678, -0.372, 0.09),
                (0, 1.68, -0.207, 0.164),
                (0, 1.53, -0.01, 0.11),
                (0, 1.299, 0.142, 0.003),
            ],
            gradient(GILT, light),
            GOLD,
            9,
            3,
        )
    else:
        m.oval((0, 0.778, -0.39), (0.442, 0.426, 0.558), gradient(dark, coat), GLASS, 18, 11)
        # Bright abdomen bands curve along the carapace.
        for j in range(5):
            for sign in BOTH:
                a = 0.69 + 0.38 * j
                pts = []
                for h in range(9):
                    t = h * 0.261
                    pts.append(
                        (
                            sign * 0.45 * sin(a) * sin(t),
                            0.778 + 0.433 * sin(a) * cos(t),
                            -0.39 + 0.562 * cos(a) - 0.128 * sin(t * 0.61),
                        )
                    )
                m.tube(
                    pts,
                    [0.006 + 0.031 * sin(k * pi / 8.0) for k in range(9)],
                    light if j % 2 else dark,
                    LIGHT if j % 2 else PAINT,
                    5,
                )
        for sign in BOTH:
            for j in range(3):
                p = V((sign * 0.246, 0.955, -0.2 - 0.209 * j))
                shard(m, p, p + V((sign * 0.318, 0.403 - j * 0.055, -0.353)), 0.116, dark, light, GLASS)
    head.oval((0, 0.581, 0.328), (0.316, 0.223, 0.271), dark, PAINT, 13, 8)
    for sign in BOTH:
        if crab:
            head.tube(
                [(sign * 0.176, 0.593, 0.318), (sign * 0.228, 0.851, 0.454)],
                [0.077, 0.054],
                dark,
                PAINT,
                9,
            )
            head.oval((sign * 0.228, 0.857, 0.448), 0.122, coat)
            gaze(head, (sign * 0.225, 0.867, 0.552), 0.103, sign, light, dark, 0.107)
        else:
            for j in range(3):
                at = V((sign * (0.099 + 0.067 * j), 0.602 + 0.058 * j, 0.551 - 0.054 * j))
                head.oval(at, 0.083 - 0.014 * j, GILT, GOLD, 9, 5)
                head.oval(at + Z * (0.04 - 0.006 * j), 0.064 - 0.012 * j, light, LIGHT, 9, 5)
            head.branch(
                [
                    (sign * 0.129, 0.528, 0.474, 0.081),
                    (sign * 0.148, 0.445, 0.6, 0.053),
                    (sign * 0.052, 0.338, 0.698, 0.006),
                ],
                gradient(dark, IVORY),
                GOLD,
                8,
                3,
            )
        for j in range(4):
            base = V((sign * (radius * 0.618), 0.556, 0.317 - 0.208 * j))
            knee = V(
                (sign * (xwidth * 0.89 - 0.028 * abs(j - 1)), 0.868 + 0.177 * (j % 2), 0.947 - j * 0.605)
            )
            ankle = V((sign * (xwidth * 1.258 - 0.027 * abs(j - 2)), 0.19, 1.103 - j * 0.741))
            tip = ankle + V((sign * 0.086, -0.181, 0.016))
            leg = Carving("Leg" + side(sign) + str(j), base)
            parts.append(leg)
            leg.tube(
                [base, base.lerp(knee, 0.37), knee],
                [0.082, 0.106, 0.059],
                gradient(dark, coat),
                PAINT,
                9,
            )
            leg.oval(knee, 0.097, GILT, GOLD, 9, 5)
            leg.tube(
                [knee, knee.lerp(ankle, 0.13), knee.lerp(ankle, 0.53), ankle, tip],
                [0.077, 0.104, 0.064, 0.028, 0.003],
                [dark, coat, dark, EDGE, IVORY],
                GOLD,
                9,
            )
            leg.oval(knee + Z * 0.067, 0.046, light, LIGHT, 8, 4)
            shard(leg, knee - Y * 0.151, knee + V((sign * 0.169, 0.096, -0.018)), 0.067, coat)
        if scorpion or crab:
            pivot = V((sign * 0.462, 0.592, 0.173))
            claw = Carving("Claw" + side(sign), pivot)
            parts.append(claw)
            p = V((sign * 0.747, 0.648, 1.037))
            claw.branch(
                [
                    (*pivot, 0.105),
                    (sign * 0.832, 0.517, 0.562, 0.151),
                    (sign * 0.786, 0.562, 0.846, 0.124),
                    (*p, 0.164),
                ],
                gradient(dark, coat),
                GOLD,
                10,
                2,
            )
            claw.oval(p, (0.267, 0.228, 0.35), coat, GLASS, 14, 7)
            for j in BOTH:
                claw.branch(
                    [
                        (*(p + X * (j * 0.11)), 0.158),
                        (*(p + V((j * 0.179, 0.034, 0.311))), 0.111),
                        (*(p + V((j * 0.169, 0.042, 0.557))), 0.082),
                        (*(p + V((j * 0.066, 0.058, 0.701))), 0.007),
                    ],
                    gradient(coat, IVORY),
                    GOLD,
                    8,
                    3,
                )
            gem(claw, p + Y * 0.193 + Z * 0.094, 0.076, light)
    return parts


def wisp(form, coat, dark, light):
    parts = spirits.wick()
    group = rewrite(parts, coat, dark, light)
    m = group["Light"]
    halo = group["Halo"]
    if form in ("crystal", "blades", "pennon", "drum", "case"):
        # Keep the orbit and articulated prayer slips, replace the lantern heart.
        m = Carving("Light")
        parts[0] = m
        if form == "drum":
            with m.at(rotation=R(0.5 * pi, 3, "X")):
                m.lathe(
                    ORIGIN,
                    [(-0.273, 0.467), (-0.224, 0.512), (0.01, 0.541), (0.224, 0.512), (0.274, 0.469)],
                    [GILT, dark, coat, dark, GILT],
                    GOLD,
                    16,
                )
                for j in BOTH:
                    m.ring((0, j * 0.236, 0), 0.486, 0.028, EDGE, GOLD, 21, 6)
                    m.oval((0, j * 0.26, 0), (0.411, 0.033, 0.411), IVORY, PAINT)
            heritage.diadem(m, (0, 0, 0.31), 0.287, light, 12)
            for sign in BOTH:
                a = V((0.611 * sign, 0.421, 0.147))
                b = V((0.217 * sign, -0.173, 0.461))
                m.tube([a, b], 0.026, BRONZE, TIMBER)
                m.oval(b, 0.088, light, LIGHT)
        elif form == "pennon":
            m.beam((-0.47, 0.376, 0), (0.47, 0.376, 0), 0.053, GILT, GOLD)
            for sign in BOTH:
                shard(m, (0.392 * sign, 0.376, 0), (0.631 * sign, 0.441, 0), 0.067, GILT)
            for j in range(-1, 2):
                x = j * 0.215
                for i in range(7):
                    y = 0.299 - 0.126 * i
                    at = V((x, y, 0.047 * cos(i * 1.26)))
                    m.block(at, (0.205, 0.136, 0.046), dark if i % 2 else coat, TIMBER)
                    if abs(j) == 1:
                        m.block(at + Z * 0.027, (0.023, 0.13, 0.021), light, LIGHT)
                shard(m, (x, -0.421, 0), (x, -0.732 + 0.113 * abs(j), 0.076), 0.098, GILT)
            gem(m, (0, 0.169, 0.184), 0.136, light)
        elif form in ("blades", "case"):
            if form == "case":
                m.block((0, -0.013, 0), (0.454, 0.817, 0.317), dark, TIMBER)
                for i in [-1, 0, 1]:
                    m.block((0, 0.29 * i, 0), (0.493, 0.066, 0.357), GILT, GOLD)
                gem(m, (0, 0.0, 0.178), 0.117, light)
            for k in range(-2, 3):
                with m.at((k * 0.091, -0.491, -0.053), rotation=R(k * 0.273, 3, "Z"), scale=0.671):
                    heritage.blade(m, 1.073 - 0.134 * abs(k) + (0.437 if form == "blades" else 0), light)
        else:
            m.oval(ORIGIN, 0.211, light, LIGHT)
            for j in range(6):
                with m.at(rotation=R(j * pi / 3, 3, "Z")):
                    shard(m, (0, 0.077, 0), (0, 0.739, 0), 0.144, coat, light, GLASS)
                    shard(m, (0, 0.162, 0.14), (0, 0.546, 0.113), 0.039, IVORY, light, LIGHT)
                    for side0 in BOTH:
                        shard(m, (0, 0.211, -0.01), (0.21 * side0, 0.395, 0), 0.067, coat, IVORY, GLASS)
    elif form == "leaves":
        for j in range(9):
            with m.at(ORIGIN, j * tau / 9):
                tuft(m, (0, 0.128, 0.223), (0.106, 0.773, 0.814), 0.126, dark, coat, 0.17)
    elif form == "pearl":
        for j in range(8):
            p = polar(j * tau / 8.0, 0.749)
            m.oval(p, 0.11, coat, GLASS)
            m.ring(p, 0.104, 0.019, GILT, GOLD, 11, 5)
        gem(m, (0, 0.481, 0.324), 0.108, light)
    elif form == "fire":
        for j in range(7):
            with m.at(ORIGIN, tau * j / 7):
                tuft(
                    m,
                    (0, 0.33, 0.259),
                    (0.044, 0.781 + 0.271 * sin(j * 3.44), 0.411),
                    0.119,
                    coat,
                    light,
                    0.174,
                    GLASS,
                )
    return parts


def knight(form, coat, dark, light):
    master = form == "master"
    parts = heritage.warden(master)
    obj = rewrite(parts, coat, dark, light)
    armor, mask = obj["Harness"], obj["Mask"]
    # Each corselet carries a different crest, weapon or spirit veil.
    for s in BOTH:
        arm = obj["Arm" + side(s)]
        hand = V((s * 0.716, 0.976, 0.552 if s < 0 else 0.29))
        for i in range(3):
            a = V((s * 0.112, 1.338 - 0.068 * i, 0.216))
            b = V((s * (0.391 + 0.071 * i), 1.485, 0.21))
            armor.branch(
                [(*a, 0.013), (*(a.lerp(b, 0.52) + V((0, -0.038, 0.074))), 0.024), (*b, 0.006)],
                EDGE,
                GOLD,
                6,
                3,
            )
        if form == "wing":
            for k in range(6):
                p = V((s * 0.342, 1.363 - k * 0.074, -0.109))
                q = p + V((s * (1.096 - k * 0.089), 0.776 - 0.173 * k, -0.461))
                tuft(armor, p, q, 0.119, dark, coat, 0.117, GLASS, Y)
                shard(armor, p + Z * 0.046, q, 0.024, light, light, LIGHT)
        elif form in ("wraith", "corpse"):
            for j in range(3):
                root = V((s * (0.211 + 0.084 * j), 1.527, -0.104))
                end = root + V((s * (0.221 + 0.117 * j), -1.442, -0.488))
                armor.branch(
                    [
                        (*root, 0.023, 0.04),
                        (*(root.lerp(end, 0.38) + X * 0.08 * s), 0.089, 0.041),
                        (*(root.lerp(end, 0.781) - X * 0.117 * s), 0.108, 0.017),
                        (*end, 0.008, 0.006),
                    ],
                    gradient(coat, dark),
                    PAINT,
                    9,
                    3,
                    axis=X,
                )
            for i in range(4):
                row = V((0.068 * s, 1.803 - 0.092 * i, 0.238))
                mask.block(row, (0.113, 0.093, 0.036), BONE, TIMBER)
                mask.block(row + Z * 0.019, (0.049 if i % 2 else 0.03, 0.044, 0.007), 0xB6352C, INK)
            if form == "wraith":
                for i in range(3):
                    p = V((s * (0.846 + 0.141 * i), 1.496 + i * 0.256, -0.351))
                    link = V((s * 0.28, 1.506, -0.111))
                    armor.tube([link, link.lerp(p, 0.5) - Y * 0.146, p], 0.013, GILT, GOLD, 5)
                    armor.lathe(
                        p,
                        [(-0.217, 0.061), (-0.139, 0.154), (0.089, 0.161), (0.179, 0.081)],
                        [GILT, light, light, BRONZE],
                        LIGHT,
                        8,
                        smooth=False,
                    )
                    armor.ring(p + Y * 0.122, 0.153, 0.024, GILT, GOLD, 12, 6)
                    shard(armor, p + Y * 0.129, p + Y * 0.298, 0.104, GILT)
                if s == 1:
                    heritage.diadem(armor, (0, 1.665, -0.332), 0.965, light, 21)
        elif form == "spear" and s == 1:
            arm.tube([hand - Y * 0.976, hand + Y * 1.179], 0.04, dark, TIMBER, 9)
            for y in [-0.732, 0.177, 0.816, 1.064]:
                arm.ring(hand + Y * y, 0.051, 0.016, GILT, GOLD, 11, 6)
            shard(arm, hand + Y * 1.071, hand + Y * 1.831, 0.124, EDGE, light)
            for d in BOTH:
                tuft(
                    arm,
                    hand + Y * 1.104,
                    hand + Y * 1.456 + X * d * 0.159,
                    0.072,
                    coat,
                    light,
                    kind=GOLD,
                )
        elif form == "mask":
            tuft(mask, (s * 0.125, 1.827, 0.115), (s * 0.267, 2.232, 0.131), 0.132, coat, BONE)
            mask.oval((0, 1.666, 0.178), (0.188, 0.107, 0.1), BONE, PAINT)
            mask.oval((0, 1.698, 0.281), 0.036, dark, PAINT)
            gaze(mask, (s * 0.098, 1.764, 0.201), 0.091, s, light, dark)
            for k in range(3):
                p = V((s * 0.17, 0.923, -0.148))
                q = p + V((s * (0.597 + k * 0.227), 0.231 + k * 0.411, -1.11))
                tuft(armor, p, q, 0.147, coat, BONE, 0.137)
        elif form == "scale":
            for j in range(5):
                a = V((s * 0.147, 1.949 - 0.247 * j, -0.04))
                tuft(
                    armor,
                    a,
                    a + V((s * (0.516 + 0.044 * j), 0.291, -0.603)),
                    0.162,
                    coat,
                    light,
                    0.093,
                    GLASS,
                )
            shard(mask, (s * 0.116, 1.801, 0.073), (s * 0.622, 2.334, -0.376), 0.078, coat, light, GOLD)
        elif master:
            for i in range(5):
                p = V((s * (0.429 + 0.178 * i), 1.37 - 0.21 * i, -0.327))
                with armor.at(p, rotation=R(-s * (0.366 + 0.188 * i), 3, "Z"), scale=0.677):
                    heritage.blade(armor, 1.252, light)
            tuft(mask, (s * 0.113, 1.852, -0.09), (s * 0.667, 2.657, -0.863), 0.078, dark, light)
    return parts


def titan(form, coat, dark, light):
    ape = form == "ape"
    giant = form in ("magma", "frost", "stone")
    frost = form == "frost"
    body = Carving("Harness", (0, 0.931, 0))
    mask = Carving("Mask", (0, 1.624, 0.138))
    parts = [body, mask]
    kind = STONE if giant else PAINT if ape else GOLD
    body.lathe(
        ORIGIN,
        [
            (0.561, (0.281, 0.263)),
            (0.811, (0.36, 0.281)),
            (1.06, (0.316, 0.279)),
            (1.411, (0.672, 0.379)),
            (1.583, (0.711, 0.37)),
            (1.746, (0.441, 0.27)),
            (1.747, (0.326, 0.213)),
        ],
        [dark, coat, dark, coat, coat, dark, coat],
        kind,
        14,
        smooth=ape,
    )
    for i in range(3):
        body.lathe(
            (0, 0.921 + 0.076 * i, 0),
            [(-0.041, (0.412, 0.338)), (0.042, (0.423, 0.343))],
            GILT if i != 1 else dark,
            GOLD,
            16,
        )
    for i in range(4):
        body.lathe(
            (0, 1.016 + 0.131 * i, 0),
            [
                (0.01, (0.34 + 0.07 * i, 0.322 + 0.03 * i)),
                (0.049, (0.466 + 0.071 * i, 0.343 + 0.03 * i)),
                (0.14, (0.386 + 0.074 * i, 0.331 + 0.026 * i)),
            ],
            [dark, coat, shade(coat, 0.686)],
            kind,
            10,
            smooth=False,
        )
    heritage.diadem(body, (0, 1.368, 0.419), 0.213, light, 9)
    gem(body, (0, 1.366, 0.426), 0.122, light)
    mask.oval((0, 1.857, 0.184), (0.312, 0.343, 0.282), dark, kind, 12, 8, smooth=ape)
    mask.oval((0, 1.713, 0.387), (0.229, 0.118, 0.124), coat, kind, 11, 6)
    mask.oval((0, 1.763, 0.452), (0.087, 0.063, 0.063), dark)
    gem(mask, (0, 2.029, 0.431), 0.053, light)
    if ape:
        mane(mask, (0, 1.878, 0.148), 0.279, 18, 0.36, coat, IVORY)
        body.branch(
            [
                (0, 0.817, -0.181, 0.071),
                (0.169, 0.757, -0.776, 0.063),
                (0.361, 1.371, -1.124, 0.049),
                (0.54, 1.162, -1.432, 0.009),
            ],
            gradient(dark, coat),
            PAINT,
            9,
            4,
        )
    for sign in BOTH:
        gaze(mask, (sign * 0.139, 1.904, 0.423), 0.129, sign, light, dark)
        shard(mask, (sign * 0.184, 1.663, 0.444), (sign * 0.17, 1.84, 0.537), 0.054, IVORY, IVORY)
        if ape:
            mask.oval((sign * 0.319, 1.884, 0.135), (0.123, 0.139, 0.069), coat)
        else:
            mask.branch(
                [
                    (sign * 0.137, 2.071, 0.177, 0.094),
                    (sign * 0.344, 2.139, 0.084, 0.116),
                    (sign * 0.493, 2.327, 0.166, 0.071),
                    (sign * (0.462 if frost else 0.659), 2.643, 0.057, 0.004),
                ],
                gradient(coat, light),
                GLASS if giant else GOLD,
                9,
                3,
            )
            for j in range(3 if frost else 1):
                p = V((sign * (0.403 + j * 0.026), 2.291 + j * 0.076, 0.118))
                shard(
                    mask,
                    p,
                    p + V((sign * (0.296 - 0.047 * j), 0.167 + 0.056 * j, -0.063)),
                    0.058,
                    coat,
                    light,
                )
        leg = Carving("Leg" + side(sign), (0.267 * sign, 0.764, 0))
        arm = Carving("Arm" + side(sign), (0.627 * sign, 1.451, 0))
        parts.extend([leg, arm])
        foot = V((0.439 * sign, 0.147, 0.109))
        knee = V((0.436 * sign, 0.494, 0.092))
        leg.tube([leg.pivot + Y * 0.107, knee, foot], [0.231, 0.189, 0.148], dark, kind, 10)
        leg.oval(foot, (0.249, 0.157, 0.341), coat, kind, 10, 5, smooth=False)
        for i in range(3):
            p = foot + V((0.129 * (i - 1), -0.02, 0.197))
            leg.oval(p, (0.083, 0.099, 0.166), dark, kind, 8, 5)
            shard(leg, p + Z * 0.127, p + Z * 0.236 - Y * 0.091, 0.049, GILT)
        leg.oval(knee + Z * 0.049, (0.222, 0.183, 0.222), coat, kind, 9, 6, smooth=False)
        leg.ring(foot + Y * 0.103, 0.234, 0.026, GILT, GOLD, 12, 6)
        gem(leg, knee + Z * 0.246, 0.073, light)
        elbow = V((s := sign * 1.02, 0.947, 0.032))
        fist = V((s, 0.623 if ape else 0.819, 0.58))
        arm.tube([arm.pivot, elbow, fist], [0.271, 0.201, 0.178], dark, kind, 11)
        fill = arm.pivot + V((sign * 0.116, 0.125, -0.009))
        arm.oval(fill, (0.458, 0.357, 0.441), coat, kind, 11, 7, smooth=ape)
        for j in range(4):
            p = fill + V((0.11 * j * sign, 0.139 - j * 0.029, 0.03))
            if ape:
                tuft(arm, p, p + V((sign * 0.268, -0.261, -0.312)), 0.139, dark, coat)
            else:
                shard(
                    arm,
                    p,
                    p + V((sign * 0.376, 0.66 - j * 0.079, -0.214)),
                    0.166,
                    coat,
                    light,
                    GLASS if giant else GOLD,
                )
        for j in range(3):
            p = elbow.lerp(fist, 0.215 + j * 0.156)
            arm.tube(
                [p, p.lerp(fist, 0.216)],
                [0.291 - j * 0.022, 0.261 - j * 0.022],
                GILT if j == 1 else coat,
                kind,
                9,
                smooth=False,
            )
        arm.oval(fist, (0.269, 0.278, 0.268), coat, kind, 10, 7, smooth=ape)
        for j in range(4):
            p = fist + V(((j - 1.5) * 0.124, -0.117, 0.145))
            arm.oval(p, (0.074, 0.173, 0.132), dark, kind, 8, 5)
            shard(arm, p + Z * 0.031, p + V((0, -0.194, 0.227)), 0.072, GILT, IVORY)
        for j in range(3):
            a = arm.pivot + V((sign * (0.024 + 0.14 * j), 0.201 - 0.018 * j, 0.351))
            gem(arm, a, 0.056 if j != 1 else 0.08, light)
        if form == "drum":
            # Rain drums face forward above the shoulders.
            for j in range(3):
                p = V((sign * (0.693 + j * 0.319), 2.164 - j * 0.292, -0.417))
                with body.at(p, rotation=R(pi * 0.5, 3, "X")):
                    body.lathe(
                        ORIGIN,
                        [(-0.153, 0.226), (0, 0.257), (0.146, 0.219), (0.176, 0.216)],
                        [GILT, dark, EDGE, IVORY],
                        GOLD,
                        16,
                    )
                gem(body, p + Z * 0.174, 0.092, light)
            if sign == 1:
                arm.tube([fist - Y * 0.544, fist + Y * 1.192], 0.049, dark, GOLD)
                arm.block(fist + Y * 1.077, (0.49, 0.676, 0.481), coat, GOLD, 0.053)
                gem(arm, fist + Y * 1.062 + Z * 0.246, 0.161, light)
        if form in ("magma", "frost"):
            for j in range(5):
                start = V((sign * (0.427 + j * 0.142), 1.62, -0.172))
                shard(
                    body,
                    start,
                    start + V((sign * 0.42, 1.023 - j * 0.167, -0.702)),
                    0.176,
                    coat,
                    light,
                    GLASS,
                )
    return parts


def wyrm(form, coat, dark, light):
    dragon = form in ("dragon", "drake")
    great = form == "dragon"
    serpent = form == "serpent"
    chest = Carving("Chest")
    head = Carving("Head", (0, 1.916, 0.056))
    tail = Carving("Tail", (-0.945, 0.224, -0.708))
    parts = [chest, head, tail]
    pale = colors(IVORY, coat, 0.185)
    upper = [
        (-0.945, 0.224, -0.708, 0.178),
        (-1.142, 0.241, 0.191, 0.211),
        (-0.513, 0.246, 0.842, 0.223),
        (0.394, 0.267, 0.772, 0.253),
        (0.894, 0.423, 0.124, 0.279),
        (0.732, 0.636, -0.766, 0.279),
        (0.107, 0.901, -1.03, 0.278),
        (-0.32, 1.313, -0.874, 0.244),
        (-0.321, 1.771, -0.534, 0.21),
        (-0.129, 1.927, -0.213, 0.227),
        (0, 1.948, 0.18, 0.253),
    ]

    # A scale seam and graded ventral plates follow every bend in the spine.
    def body(m, path):
        seq = samples(path, 6)
        prev = None
        last = X
        n = 20
        for i, row in enumerate(seq):
            p = V(row[:3])
            r = row[3]
            tangent = (V(seq[min(i + 1, len(seq) - 1)][:3]) - V(seq[max(i - 1, 0)][:3])).normalized()
            right = (last - tangent * tangent.dot(last)).normalized()
            down = tangent.cross(right)
            last = right
            scales(m, p, tangent, right, down, r, i, coat, dark, light)
            ring = []
            for j in range(n):
                a = tau * j / n
                d = cos(a) * right + sin(a) * down
                pattern = sin(pi * i * 0.711 + 2.41 * cos(a * 6.0))
                edge = 0.941 + 0.036 * pattern
                color0 = colors(coat, dark, 0.071 + 0.24 * (1.0 + pattern))
                if d.z > 0.581 and p.y > 0.68 or d.y < -0.344 and p.y <= 0.68:
                    color0 = colors(pale, coat, 0.088 + 0.43 * (i % 3 == 0))
                if j % 10 == 2:
                    color0 = colors(GILT, coat, 0.147)
                ring.append(
                    m.point(p + d * r * edge, color0, GLASS if dragon else PAINT, (j / n, i / len(seq)))
                )
            if prev:
                m.stitch(prev, ring, True, True)
            else:
                m.face(ring, reverse=True)
            prev = ring
            if i % 3 == 0 and i < len(seq) - 2:
                outward = Y if p.y < 0.898 else V((0, 0.352, -0.877))
                outward = (outward - tangent * tangent.dot(outward)).normalized()
                at = p + outward * r * 0.736
                shard(
                    m, at, at + outward * r * 1.199 - tangent * r * 0.673, r * 0.432, coat, light, GLASS
                )
                if dragon:
                    for s in BOTH:
                        q = p + outward.cross(tangent) * s * r * 0.704
                        tuft(
                            m,
                            q,
                            q - tangent * r * 1.266 + outward * r * 0.796,
                            r * 0.513,
                            dark,
                            coat,
                            0.038,
                        )
        m.face(prev)

    body(chest, upper)
    body(
        tail,
        [
            upper[0],
            (-0.313, 0.214, -1.357, 0.165),
            (0.914, 0.241, -1.287, 0.122),
            (1.621, 0.439, -0.672, 0.099),
            (1.713, 0.939, -0.753, 0.084),
            (1.571, 1.286, -1.039, 0.051),
            (1.663, 1.539, -1.275, 0.013),
        ],
    )
    for j in range(5):
        tuft(
            tail,
            (1.64, 0.919, -0.756),
            (1.886 - 0.187 * j, 1.617 + 0.113 * sin(j), -1.317 - j * 0.091),
            0.129,
            coat,
            light,
            0.137,
        )
    nose = 0.819 if dragon else 0.616
    head.branch(
        [
            (0, 1.927, -0.17, 0.142, 0.118),
            (0, 2.031, 0.086, 0.356, 0.319),
            (0, 2.022, 0.309, 0.389, 0.306),
            (0, 1.997, 0.468, 0.289, 0.192),
            (0, 1.94, nose - 0.05, 0.226, 0.144),
            (0, 1.941, nose + 0.141, 0.126, 0.114),
        ],
        gradient(dark, coat, 0.64),
        PAINT,
        20,
        4,
        axis=X,
    )
    jaw = Carving("Jaw", (0, 1.831, 0.138))
    parts.append(jaw)
    jaw.branch(
        [
            (0, 1.839, 0.123, 0.136, 0.081),
            (0, 1.764, 0.273, 0.247, 0.131),
            (0, 1.69, nose - 0.144, 0.181, 0.063),
            (0, 1.694, nose + 0.114, 0.116, 0.053),
        ],
        gradient(coat, IVORY),
        PAINT,
        14,
        3,
        axis=X,
    )
    jaw.oval((0, 1.759, nose - 0.133), (0.143, 0.047, 0.247), 0x9F2542)
    head.oval((0, 1.982, nose + 0.095), (0.171, 0.095, 0.11), dark, GOLD, 11, 6)
    gem(head, (0, 2.248, 0.485), 0.069, light, 1.516)
    for s in BOTH:
        head.oval((s * 0.083, 2.009, nose + 0.177), (0.047, 0.029, 0.034), SHADOW, PAINT)
        gaze(head, (s * 0.247, 2.104, 0.492), 0.121, s, light, NIGHT, 0.571)
        tuft(head, (s * 0.077, 2.13, 0.512), (s * 0.53, 2.326, 0.092), 0.098, coat, pale, 0.107)
        for j in range(5):
            a = V((s * (0.153 + 0.069 * j), 2.143 - 0.031 * j, 0.266 - 0.059 * j))
            tuft(
                head,
                a,
                a + V((s * (0.301 + j * 0.039), 0.446 - 0.135 * j, -0.653)),
                0.13,
                coat,
                light,
                0.127,
            )
        for j in range(5):
            tooth = V((s * (0.183 + 0.041 * cos(j * 0.612)), 1.846, 0.339 + (nose - 0.313) * j / 5))
            shard(
                head,
                tooth,
                tooth - Z * 0.038 - Y * (0.188 if j == 4 else 0.093),
                0.039,
                IVORY,
                IVORY,
                PAINT,
            )
        if dragon:
            horn = V((s * 0.251, 2.241, 0.011))
            with head.at(horn, scale=1 if great else 0.614):
                head.branch(
                    [
                        (0, 0, 0, 0.111),
                        (s * 0.139, 0.257, -0.089, 0.084),
                        (s * 0.303, 0.398, -0.23, 0.06),
                        (s * 0.381, 0.578, -0.511, 0.041),
                        (s * 0.541, 0.836, -0.69, 0.005),
                    ],
                    gradient(BRONZE, EDGE),
                    GOLD,
                    9,
                    4,
                )
                for j in range(3):
                    a = V((s * (0.118 + 0.11 * j), 0.253 + 0.122 * j, -0.065 - 0.14 * j))
                    head.branch(
                        [
                            (*a, 0.062),
                            (*(a + V((s * 0.071, 0.147, 0.023))), 0.039),
                            (*(a + V((s * 0.031, 0.351, -0.047))), 0.004),
                        ],
                        gradient(GILT, IVORY),
                        GOLD,
                        8,
                        4,
                    )
            for j in range(3):
                tuft(
                    jaw,
                    (s * 0.107, 1.72, 0.59),
                    (s * (0.201 + 0.141 * j), 1.272 - 0.127 * j, 0.681 - 0.207 * j),
                    0.077,
                    coat,
                    IVORY,
                )
        mane0 = Carving("Mane" + side(s), (s * 0.139, 1.947, nose))
        parts.append(mane0)
        if dragon:
            mane0.branch(
                [
                    (*mane0.pivot, 0.027),
                    (s * 0.436, 1.862, 0.926, 0.028),
                    (s * 0.882, 1.724, 0.681, 0.026),
                    (s * 1.146, 2.073, 0.076, 0.023),
                    (s * 1.213, 2.258, -0.244, 0.017),
                    (s * 1.051, 2.118, -0.472, 0.007),
                ],
                gradient(EDGE, light),
                GOLD,
                7,
                5,
            )
        else:
            for j in range(7):
                p = V((s * 0.268, 1.748, 0.031))
                q = p + V((s * (0.431 + 0.281 * sin(pi * j / 6)), 0.972 - 0.218 * j, -0.557 - 0.083 * j))
                tuft(mane0, p, q, 0.174, coat, light, 0.022, GLASS, Y)
                shard(mane0, p + Z * 0.129, q, 0.022, GILT)
        if great:
            arm = Carving("Arm" + side(s), (-0.214 + s * 0.176, 1.386, -0.713))
            parts.append(arm)
            hand = V((s * 0.911, 1.164, 0.288))
            arm.branch(
                [
                    (*arm.pivot, 0.124),
                    (s * 0.731, 1.432, -0.648, 0.161),
                    (s * 0.782, 1.17, -0.312, 0.107),
                    (s * 0.681, 1.039, 0.041, 0.096),
                    (*hand, 0.143),
                ],
                gradient(dark, coat),
                PAINT,
                10,
                3,
            )
            for j in range(4):
                mid = hand + V((s * (0.136 * j - 0.122), 0.06, 0.177))
                arm.branch(
                    [(*hand, 0.048), (*mid, 0.062), (*(mid + V((s * 0.011, -0.143, 0.122))), 0.003)],
                    gradient(GILT, IVORY),
                    GOLD,
                    8,
                    4,
                )
        if serpent:
            for j in range(5):
                a = V((s * 0.231, 1.207 + 0.107 * j, -0.467))
                shard(chest, a, a + V((s * 0.714, 0.372, -0.127)), 0.157, dark, coat, GOLD)
    return parts
