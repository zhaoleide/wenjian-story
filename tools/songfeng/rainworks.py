"""Architecture of the storm river, modelled in metres with +Y up and +Z front.
Stone decks match the walking surface. Survey lights and the celestial rings
use independent local pivots so the game can animate them on the play clock.
"""

from math import cos, pi, sin, tau
from random import Random

from forge import (
    V,
    Y,
    LEAF,
    BOTH,
    Carving,
    GOLD,
    TIMBER,
    STONE,
    PAINT,
    LIGHT,
    GLASS,
    SILK,
    TILE,
    polar,
    colors,
)
from vistas import BLACK, EDGE, BEVEL, GILT, BLUE, RED, BEAM, MINT, SLATE, IVORY, lamp, plaque, rot
from timbers import roof, lattice

ICE = 0x87E9FF
LAPIS = 0x365C9D
RUST = 0x822F1F
MOSS = 0x456057
SILVER = 0xBAD9CD


def rain_span():
    m = Carving("Causeway")
    rng = Random(42711)
    # A single flat deck lets the clear space extend all the way through a crossing.
    m.block((0, -0.39, 0), (22.7, 0.41, 7.52), BLACK, STONE, 0.046)
    for i in range(28):
        x = (i - 13.5) * 0.81
        m.block(
            (x, -0.103, 0),
            (0.805, 0.212, 7.29),
            rng.choice([0x883B27, 0x6D3827, 0x75321F]),
            TIMBER,
            0.007,
        )
    for s in BOTH:
        m.block((0, 0.019, s * 2.85), (22.74, 0.086, 0.193), BEVEL, GOLD)
        for h in [-0.22, -0.58]:
            m.block((0, h, 3.73 * s), (22.78, 0.108, 0.218), GILT if h < -0.4 else RED, GOLD)
        for x in [-8.7, -3.1, 3.1, 8.7]:
            m.block((x, -2.65, s * 2.73), (1.1, 4.83, 1.15), SLATE, STONE, 0.124)
            for y, w in [(-0.76, 1.65), (-1.11, 1.42), (-2.1, 1.35)]:
                m.block((x, y, s * 2.73), (w, 0.3, w), BEVEL if y == -1.11 else BLACK, STONE, 0.042)
            for k in BOTH:
                m.beam((x, -1.9, s * 2.73), (x + k * 2.29, -0.31, s * 3.24), 0.346, BEAM)
    r = Carving("VermilionRails")
    for s in BOTH:
        with r.at((0, 0, s * 3.62), 0 if s > 0 else pi):
            for x in range(-10, 11, 2):
                for y, w, h, c in [
                    (0.52, 0.24, 1.32, RED),
                    (0.161, 0.467, 0.29, BLACK),
                    (1.172, 0.34, 0.102, BEVEL),
                    (1.279, 0.275, 0.131, GILT),
                ]:
                    r.block((x, y, 0), (w, h, w), c, GOLD if y > 1 else TIMBER)
                r.oval((x, 1.405, 0), (0.143, 0.181, 0.143), GILT, GOLD, 8, 4)
                if x < 10:
                    for j in BOTH:
                        r.beam((x + 1, 0.23, 0), (x + 1 + j * 0.68, 0.68, 0), 0.069, BEVEL, GOLD)
                        r.beam((x + 1, 0.871, 0), (x + 1 + j * 0.68, 0.68, 0), 0.071, GILT, GOLD)
            for y, w, c in [(0.208, 0.11, BEAM), (0.939, 0.104, EDGE), (1.037, 0.147, RED)]:
                r.block((0, y, 0), (22.44, w, w * 1.52), c, GOLD if c == EDGE else TIMBER)
    # Small lantern towers punctuate the balustrade, with an unobstructed sky above the road.
    for s in BOTH:
        for k in BOTH:
            with r.at((8 * k, 0, 3.62 * s)):
                r.lathe(
                    (0, 0, 0),
                    [(0, 0.33), (0.37, 0.37), (0.44, 0.25), (2.6, 0.177), (2.67, 0.313), (2.99, 0.28)],
                    BLUE,
                    TILE,
                    8,
                )
                for h in [0.54, 1.45, 2.61, 2.94]:
                    r.ring((0, h, 0), 0.251 if h < 2.61 else 0.318, 0.044, GILT, GOLD, 12, 4)
                lamp(r, (0, 3.56, 0), 1.01)
                roof(r, (0, 4.01, 0), 0.916, 0.913, 0.68, 0.021, 0.263, False, True)
    return [m, r]


def drowned_house():
    # Ragged rafters, roof sloping into one missing corner, still-lit shutters.
    m = Carving("Tenements")
    rng = Random(229)
    m.block((0, -0.691, 0), (8.5, 2.296, 6.38), SLATE, STONE, 0.092)
    for i in range(5):
        m.block((0, 0.098 * i, 3.92 - i * 0.26), (2.56, 0.204, 0.34), 0x817960, STONE)
    for z in [-2.49, 2.48]:
        for i in range(-2, 3):
            x = 1.91 * i
            h = 3.68 if not (z > 0 and i == 2) else 1.52
            m.lathe(
                (x, 0.3, z), [(0, 0.28), (0.374, 0.27), (0.487, 0.17), (h, 0.142)], 0x632D20, TIMBER, 9
            )
            if h > 2.0:
                for y in [3.39, 3.69]:
                    m.block((x, y, z), (0.53, 0.152, 0.712), BEAM, TIMBER)
        m.block((0, 3.93, z), (8.46, 0.354, 0.443), RUST, TIMBER)
    m.block((0, 2.0, -2.48), (7.66, 3.41, 0.18), 0xACA071, STONE)
    for s in BOTH:
        m.block((s * 3.77, 2.0, 0), (0.19, 3.48, 4.97), 0x969377, STONE)
        with m.at((s * 3.895, 2.0, 0), s * pi / 2):
            lattice(m, (0, 0, 0), 2.95, 1.83, 8, s < 0)
        with m.at((s * 2.465, 2.17, 2.42)):
            m.block((0, -1.213, 0), (2.73, 1.294, 0.21), 0x9C7550, STONE)
            if s < 0:
                lattice(m, (0, 0.17, 0.021), 2.47, 1.51, 9, True)
            else:
                for i in range(7):
                    x = (i - 3) * 0.37
                    m.beam(
                        (x, -0.66, 0),
                        (x + rng.uniform(-0.11, 0.25), rng.uniform(-0.15, 1.71), 0.1),
                        0.228,
                        BEAM,
                    )
                m.beam((-1.36, 1.46, 0.222), (1.94, 0.32, 0.31), 0.254, RUST)
    for i in range(-4, 5):
        m.block((i * 0.227, 1.691, 2.371), (0.22, 2.44, 0.107), BEAM, TIMBER, 0)
    for i in range(2):
        m.block((0, 1.17 + i, 2.49), (2.07, 0.136, 0.171), RUST, TIMBER)
    with m.at((0, 4.0, 0), rotation=rot(-0.094)):
        roof(m, (0, 0, 0), 5.037, 3.83, 1.93, 2.937, 0.682, False)
        for k in [-4, -3, -2, 1, 2]:
            m.beam((k, 0.38, -0.43), (k, -0.18, 3.64), 0.139, BEAM)
    for i in range(9):
        x = rng.uniform(1.29, 4.33)
        m.beam(
            (x, 0.55, 2.55),
            (x + rng.uniform(-1.0, 1.0), 0.11, rng.uniform(3.63, 5.0)),
            rng.uniform(0.093, 0.17),
            RUST,
        )
    lamp(m, (-1.33, 2.913, 3.1), 0.832)
    return [m]


def storm_post():
    m = Carving("Waystone")
    for h, r, c in [
        (-0.45, 0.73, SLATE),
        (0.04, 0.61, BLACK),
        (0.21, 0.526, BEVEL),
        (0.29, 0.488, BLUE),
    ]:
        m.lathe((0, h, 0), [(-0.29, r * 0.94), (0.045, r), (0.199, r * 0.82)], c, STONE, 6)
    m.lathe(
        (0, 0, 0),
        [(0.4, 0.34), (0.59, 0.331), (1.779, 0.249), (1.91, 0.361), (2.14, 0.127)],
        LAPIS,
        TILE,
        6,
    )
    for i in range(6):
        with m.at(yaw=i * tau / 6):
            m.beam((0, 0.49, 0.313), (0, 1.841, 0.261), 0.047, GILT, GOLD)
            m.beam((0, 0.734, 0.323), (0, 1.642, 0.287), 0.026, ICE, LIGHT)
    m.ring((0, 2.039, 0), 0.46, 0.043, GILT)
    core = Carving("SpiritKey", (0, 2.53, 0))
    core.lathe(
        (0, 2.53, 0), [(-0.401, 0.019), (0.071, 0.22), (0.43, 0.007)], ICE, LIGHT, 5, smooth=False
    )
    with core.at((0, 2.53, 0), rotation=rot(pi * 0.5, "X")):
        core.ring((0, 0, 0), 0.542, 0.043, EDGE, GOLD)
        for j in range(4):
            with core.at(yaw=j * pi * 0.5):
                core.lathe(
                    (0, 0, 0.556), [(-0.059, 0.128), (0.052, 0.121), (0.119, 0.071)], GILT, GOLD, 4
                )
    return [m, core]


def summit_dial():
    base = Carving("Altar")
    base.lathe((0, 0, 0), [(-1.321, 16.4), (-0.16, 16.24), (0.005, 15.891)], SLATE, STONE, 96)
    for r, h, g, col in [
        (3, 0.014, 0.031, GILT),
        (7, 0.024, 0.027, BEVEL),
        (10.83, 0.019, 0.052, EDGE),
        (11.16, 0.023, 0.041, BEVEL),
        (15.4, 0.023, 0.074, EDGE),
    ]:
        base.ring((0, h, 0), r, g, col, GOLD, 128, 4)
    for i in range(24):
        with base.at(yaw=tau * i / 24):
            base.block((0, 0.026, 13.1), (0.117, 0.064, 3.7), BEVEL, GOLD, 0)
            base.block((0.32, 0.028, 11.7), (0.062, 0.061, 1.1), ICE, LIGHT, 0)
            if i % 3 == 0:
                for x in [-0.34, 0, 0.34]:
                    base.block((x, 0.052, 9.0), (0.164, 0.044, 1.144 if x else 2.18), GILT, GOLD, 0)
    core = Carving("Meridian", (0, 10.0, 0))
    for s in BOTH:
        with core.at((0, 10.0, 0), rotation=rot(s * 0.78, "X")):
            core.ring((0, 0, 0), 7.63, 0.139, BEVEL, GOLD, 72, 6)
            core.ring((0, 0, 0), 7.819, 0.038, ICE, LIGHT, 72, 4)
            core.ring((0, 0, 0), 7.33, 0.065, EDGE, GOLD, 72, 5)
            for i in range(36):
                with core.at(yaw=tau * i / 36):
                    core.block(
                        (0, 0, 7.557), (0.13, 0.241, 0.917 if i % 3 == 0 else 0.503), GILT, GOLD, 0.028
                    )
                    if i % 6 == 0:
                        core.oval((0, 0, 7.64), 0.322, ICE, LIGHT, 8, 4)
    pearl = Carving("Lodestar", (0, 10, 0))
    with pearl.at((0, 10, 0)):
        pearl.oval((0, 0, 0), 1.021, ICE, LIGHT, 16, 8)
        for i in range(8):
            with pearl.at(yaw=tau * i / 8):
                for s in BOTH:
                    pearl.tube(
                        [
                            (0, s * 0.26, 1.18),
                            (0.43, s * 0.71, 1.85),
                            (0.21, s * 1.29, 2.58),
                            (0, s * 2.7, 1.443),
                        ],
                        [0.027, 0.351, 0.291, 0.0],
                        lambda u, v: colors(LAPIS, EDGE, v),
                        GOLD,
                        6,
                        smooth=False,
                    )
    return [base, core, pearl]


def mountain_pass():
    m = Carving("TempleSeal")
    for s in BOTH:
        with m.at((s * 6.0, 0, 0)):
            for i in range(4):
                m.block(
                    (0, -1.33 + 0.741 * i, 0),
                    (3.331 - 0.24 * i, 0.758, 3.11 - 0.26 * i),
                    BLACK if i % 2 else SLATE,
                    STONE,
                    0.091,
                )
            m.lathe(
                (0, 0, 0),
                [(1, 0.961), (2, 0.818), (7.146, 0.767), (7.522, 1.114), (7.947, 1.26)],
                RUST,
                TIMBER,
                12,
            )
            for h, r in [(1.45, 1.046), (1.86, 0.91), (6.74, 0.855), (7.58, 1.226)]:
                m.ring((0, h, 0), r, 0.111, GILT)
            for j in range(8):
                with m.at(yaw=j * tau / 8):
                    m.tube(
                        [
                            (0, y, z)
                            for y, z in [(1.82, 0.847), (3.0, 0.822), (5.91, 0.789), (6.67, 0.778)]
                        ],
                        0.039,
                        BEVEL,
                        GOLD,
                        5,
                    )
            lamp(m, (-s * 1.784, 5.95, 1.21), 1.619)
            for j in range(4):
                m.beam((0, 6.531 + j * 0.29, 0), (-s * (2.167 + 0.493 * j), 8.717, 0), 0.289, BEAM)
        with m.at(yaw=0 if s > 0 else pi):
            plaque(m, (0, 8.0, 0.969), 1.95, BLUE, ICE)
    for y, c in [(7.443, BEAM), (8.3, RED), (8.867, GILT)]:
        m.block((0, y, 0), (15.0, 0.658, 1.819), c, TIMBER)
    roof(m, (0, 9.3, 0), 9.761, 3.886, 3.4, 5.301, 1.29, True)
    for i in range(-3, 4):
        with m.at((i * 1.328, 0, 0)):
            m.lathe(
                (0, 0, 0),
                [(12.64, 0.223), (12.92, 0.267), (13.14, 0.134), (13.58 - 0.084 * abs(i), 0.001)],
                GILT,
                GOLD,
                6,
            )
    return [m]


def mist_cedar():
    """Bent river pines. Solid boughs carry the silhouette at long distance."""
    m = Carving("CloudPine")
    rng = Random(387)
    trunk = [
        (0, -0.716, 0, 0.42),
        (-0.174, 0.49, 0.082, 0.371),
        (0.18, 1.88, 0.156, 0.296),
        (0.273, 2.413, 0.046, 0.246),
        (-0.226, 3.36, -0.017, 0.186),
        (-0.414, 4.632, -0.192, 0.117),
        (-0.269, 5.146, -0.399, 0.062),
        (0.107, 5.58, -0.488, 0.019),
    ]
    m.branch(trunk, 0x493E41, TIMBER, 10, 4)
    for i in range(6):
        v = polar(i * tau / 6, 1.17)
        m.tube(
            [(0, 0.82, 0), v * 0.36 + Y * 0.188, v * 0.746 - Y * 0.061, v - Y * 0.39],
            [0.152, 0.176, 0.1, 0.016],
            0x382B29,
            TIMBER,
            6,
        )
    for i in range(19):
        j = 2 + i // 4
        a = i * 2.397 + 1.0
        at = V(trunk[j][:3]).lerp(V(trunk[j + 1][:3]), 0.18 + 0.205 * (i % 4))
        length = (2.59 - 0.092 * i) * rng.uniform(0.76, 1.21)
        tip = at + polar(a, length, 0.367 + 0.58 * rng.random())
        bend = at.lerp(tip, 0.61) - Y * 0.247
        m.branch([(*at, 0.117), (*bend, 0.079), (*tip, 0.027)], 0x443535, TIMBER, 6, 3)
        for j in range(3):
            mid = tip + polar(a - 1.43 + 1.31 * j, 0.41, 0.137 * rng.random())
            size = (1.13 - 0.01 * i) * rng.uniform(0.721, 1.0)
            if j != 1:
                mid -= Y * 0.26
            m.tube(
                [bend, bend.lerp(mid, 0.6) - Y * 0.07, mid], [0.053, 0.054, 0.009], 0x342933, TIMBER, 5
            )
            for n in range(9):
                t = n * tau / 9 + 0.23 * j
                hue = colors(0x103F3C, 0x529771, 0.376 * rng.random() + i * 0.022)
                sun = colors(0x347263, 0x86AF77, 0.62 * rng.random() + i * 0.013)
                end = mid + polar(t, size * rng.uniform(0.82, 1.21), rng.uniform(-0.12, 0.15))
                p = mid.lerp(end, 0.52) + Y * (0.22 + 0.083 * rng.random())
                m.tube(
                    [mid - Y * 0.13, p, end],
                    [size * 0.129, (size * 0.348, 0.225), 0.01],
                    lambda u, v: colors(hue, sun, v * v),
                    LEAF,
                    5,
                    axis=polar(t + pi / 2, 1),
                    caps=False,
                )
    return [m]


KIT = {
    "MistCedar": mist_cedar,
    "RainSpan": rain_span,
    "DrownedHouse": drowned_house,
    "StormPost": storm_post,
    "SummitDial": summit_dial,
    "TempestGate": mountain_pass,
}
