"""The river capital. Footprints, openings and walkable space match wards.gd.
Architecture is in metres. Glowing paper, glazed tiles, stone and gold leaf
use the same in-game daylight and lantern shaders as the old market.
"""

from math import cos, pi, sin, tau
from random import Random

from forge import (
    BOTH,
    GOLD,
    STONE,
    TIMBER,
    TILE,
    LIGHT,
    PAINT,
    SILK,
    GLAZE,
    GLASS,
    Carving,
    colors,
    polar,
    shade,
)
from timbers import roof, lattice, column, brocade, lettering
from vistas import BLACK, EDGE, BEVEL, GILT, BLUE, RED, BEAM, MINT, SLATE, IVORY, lamp, plaque, sill

JADE = 0x1A6867
ROSE = 0xDE4856
INK = 0x241E2A
PLASTER = 0xEDDEBC
PEARL = 0xACBFC4
LAPIS = 0x254964


def board(m, title, y, z, w, h, color=JADE):
    for s in BOTH:
        with m.at((0, y, s * z), pi if s < 0 else 0):
            m.block((0, 0, -0.13), (w + 0.34, h + 0.29, 0.34), BEAM, TIMBER, 0.06)
            m.block((0, 0, 0.04), (w + 0.13, h + 0.13, 0.14), GILT, GOLD, 0.04)
            m.block((0, 0, 0.12), (w - 0.02, h - 0.02, 0.049), color, TILE)
            for t in BOTH:
                m.oval((t * (w * 0.5 - 0.2), 0, 0.16), (0.082, 0.11, 0.051), EDGE, GOLD, 7, 4)
    lettering(m, " ".join(title[::-1]), y, z + 0.154, min(h * 0.96, w / (len(title) * 1.51)))


def masonry(m, x, z, w, d, h):
    with m.at((x, 0, z)):
        m.block((0, h * 0.47 - 0.2, 0), (w, h * 1.06 + 0.26, d), SLATE, STONE, 0.058)
        for y, b, s, c in [
            (0.24, 0.51, 0.34, BLACK),
            (0.61, 0.21, 0.21, PEARL),
            (h - 0.42, 0.19, 0.23, INK),
            (h - 0.26, 0.18, 0.36, SLATE),
            (h - 0.08, 0.21, 0.49, PEARL),
        ]:
            m.block((0, y, 0), (w + s, b, d + s), c, STONE, 0.025)
        # Occasional offset courses leave the wall texture readable at a distance.
        rng = Random(1425)
        for side in BOTH:
            for j in range(1, int((h - 1.28) / 0.56)):
                n = max(2, round(w / 1.68)) + j % 2
                for k in range(n):
                    if rng.random() < 0.47:
                        continue
                    m.block(
                        ((k + 0.5 - n * 0.5) * w / n, 0.72 + j * 0.56, side * d * 0.5),
                        (w / n - 0.023, 0.54, 0.057),
                        shade(SLATE, rng.uniform(0.79, 1.31)),
                        STONE,
                        0.0,
                    )


def wall():
    m = Carving("Battlements")
    masonry(m, 0, 0, 17.6, 2.76, 5.19)
    for s in BOTH:
        for i in range(8):
            x = (i - 3.5) * 2.2
            m.block((x, 5.65, s * 1.21), (1.37, 0.94, 0.42), SLATE, STONE, 0)
            m.block((x, 6.157, s * 1.21), (1.478, 0.127, 0.5), PEARL, STONE, 0)
    m.block((0, 3.03, 0), (0.842, 4.336, 3.1), 0x394453, STONE, 0.038)
    for s in BOTH:
        with m.at((0, 3.7, s * 1.65), pi if s < 0 else 0):
            m.block((0, -0.49, 0), (0.264, 1.3, 0.277), BEAM, TIMBER)
            lamp(m, (0, 0.03, 0.18), 0.69)
    return [m]


def storey(m, y, w, d, h, n, side_color=PLASTER, bay=True):
    with m.at((0, y, 0)):
        m.block((0, h / 2, 0), (2 * w, h, 2 * d), side_color, STONE, 0.061)
        for s in BOTH:
            for width, depth, yaw, count in [(w, d, 0, n), (d, w, pi * 0.5, 3)]:
                with m.at(yaw=yaw + (pi if s < 0 else 0)):
                    span = width * 2 / count
                    for j in range(count + 1):
                        x = j * span - width
                        if j < count:
                            center = x + span * 0.5
                            if j == count // 2 and width == w and bay:
                                for t in BOTH:
                                    m.block(
                                        (center + span * 0.228 * t, h * 0.43, depth + 0.057),
                                        (0.45 * span, h * 0.876, 0.192),
                                        RED,
                                        TIMBER,
                                        0.047,
                                    )
                                    for row in range(3):
                                        for k in range(3):
                                            m.oval(
                                                (
                                                    center + t * (0.09 + 0.134 * k) * span,
                                                    0.61 + row * 0.58,
                                                    depth + 0.154,
                                                ),
                                                0.057,
                                                GILT,
                                                GOLD,
                                                6,
                                                3,
                                            )
                                continue
                            lattice(
                                m,
                                (center, h * 0.537, depth + 0.145),
                                span * 0.76,
                                h * 0.454,
                                6,
                                s < 0 or j % 3 != 1,
                            )
                        m.block((x, h * 0.5, depth + 0.17), (0.226, h, 0.286), BEAM, TIMBER, 0)
                        m.block((x, h - 0.44, depth + 0.235), (0.711, 0.217, 0.473), JADE, TILE, 0)
                    for a, col in [(0.22, INK), (h - 0.32, BEAM), (h - 0.16, GILT), (h - 0.05, RED)]:
                        m.block(
                            (0, a, depth + 0.168),
                            (width * 2 + 0.43, 0.127, 0.24),
                            col,
                            GOLD if col == GILT else TIMBER,
                            0,
                        )


def gate():
    m = Carving("DrumGate")
    for s in BOTH:
        masonry(m, s * 5.74, 0, 3.91, 5.86, 6.262)
        for side in BOTH:
            # A clear central passage below the arch, even with the camera pulled close.
            with m.at((s * 5.74, 0, side * 3.02), pi if side < 0 else 0):
                lamp(m, (0, 4.1, 0.33), 1.17)
                m.block((0, 5.27, 0), (0.19, 0.22, 1.63), BEAM, TIMBER)
        for j in range(5):
            x = s * (3.61 - 0.278 * j)
            m.block(
                (x, 4.36 + j * 0.315, 0), (0.91, 0.396, 5.83), PEARL if j == 0 else SLATE, STONE, 0.034
            )
    m.block((0, 5.937, 0), (15.81, 0.83, 6.08), BLACK, STONE, 0.064)
    board(m, "照水城", 5.967, 3.09, 4.51, 1.12, INK)
    m.block((0, 6.507, 0), (16.17, 0.29, 6.63), RED, TIMBER, 0.047)
    storey(m, 6.61, 5.91, 2.07, 3.31, 5, BEAM, False)
    for side in BOTH:
        with m.at((0, 6.65, side * 3.07), pi if side < 0 else 0):
            sill(m, (0, 0.01, 0), 15.48, 0.837, RED)
            for x in (-7.41, -4.78, -1.62, 1.62, 4.78, 7.41):
                column(m, x, 0, 3.39, 0.178, True)
                lamp(m, (x, 0.2 + 2.13, 0.32), 0.617)
    roof(m, (0, 9.975, 0), 9.77, 4.64, 2.87, 5.62, 1.34, False)
    storey(m, 11.23, 3.86, 1.94, 2.331, 3, JADE, False)
    roof(m, (0, 13.62, 0), 6.17, 3.7, 2.26, 2.62, 1.09, False, True)
    return [m]


def arch():
    m = Carving("FestivalArch")
    for side in BOTH:
        column(m, 5.55 * side, 0, 7.42, 0.36)
        for j in range(3):
            m.beam((side * 5.55, 4.96 + j * 0.564, 0), (side * (4.23 - j * 0.821), 7.36, 0), 0.234, RED)
        for z in BOTH:
            lamp(m, (5.55 * side, 4.73, 0.626 * z), 0.89)
            m.beam((side * 5.55, 5.72, 0), (side * 5.55, 5.67, z * 0.926), 0.136, GILT, GOLD)
    for y, thick, depth, col in [
        (6.32, 0.263, 0.567, RED),
        (6.63, 0.419, 0.371, JADE),
        (7.01, 0.118, 0.623, GILT),
        (7.27, 0.411, 0.757, BEAM),
    ]:
        m.block((0, y, 0), (13.13, thick, depth), col, GOLD if col == GILT else TIMBER)
    roof(m, (0, 7.549, 0), 7.2, 1.77, 1.61, 5.09, 0.913, False, True)
    board(m, "長樂", 6.51, 0.495, 3.1, 1.26)
    pts = [(j * 0.51, 5.11 + 1.068 * (j / 11) ** 2, 0) for j in range(-11, 12)]
    m.tube(pts, 0.032, BEAM, TIMBER, 5)
    for j in range(-5, 6):
        lamp(m, (j * 0.918, 4.72 + 0.704 * (j / 5) ** 2, 0), 0.571 if j % 2 else 0.669)
    return [m]


KIT = {"RiverGate": gate, "WardWall": wall, "LanternArch": arch}


def balcony(m, y, w, d, height, lanterns=True):
    m.block((0, y - 0.19, 0), (2 * w + 0.66, 0.39, 2 * d + 0.61), BEAM, TIMBER, 0.062)
    m.block((0, y - 0.31, 0), (2 * w + 0.82, 0.089, 2 * d + 0.76), BEVEL, GOLD)
    for side in BOTH:
        with m.at((0, y, d * side), pi if side < 0 else 0):
            sill(m, (0, 0.0, 0.0), 2 * w, 0.96, RED)
            for j in range(-2, 3):
                x = j * (w - 0.15) / 2
                column(m, x, 0, height, 0.194, True)
                m.block((x, height - 0.44, 0), (0.847, 0.23, 0.54), JADE, TILE)
                if lanterns and j % 2:
                    lamp(m, (x, height - 1.26, 0.38), 0.983)
        with m.at((w * side, y, 0), pi * side / 2):
            sill(m, (0, 0.0, 0.0), d * 2, 0.96, RED)


def inn():
    m = Carving("MerchantInn")
    m.block((0, -0.95, 0), (15.74, 2.68, 9.43), SLATE, STONE, 0.116)
    m.block((0, 0.36, 0), (16.03, 0.218, 9.86), PEARL, STONE, 0.053)
    storey(m, 0.47, 6.71, 3.26, 4.06, 5, PLASTER)
    for s in BOTH:
        for x in (-7.45, -4.43, -1.74, 1.74, 4.43, 7.45):
            with m.at((x, 0.46, 4.44 * s), pi if s < 0 else 0):
                column(m, 0, 0, 4.22, 0.19, True)
                if abs(x) > 6.0:
                    lamp(m, (0, 2.96, 0.45), 0.83)
                    brocade(m, (0, 3.41, 0.09), 0.676, 2.1, 0.014)
        for k in range(3):
            m.block(
                (0, k * 0.15, 4.26 * s), (3.32 - k * 0.32, 0.22, 1.43 - k * 0.44), PEARL, STONE, 0.04
            )
    balcony(m, 4.82, 8.34, 5.07, 3.53)
    board(m, "聽雨樓", 4.18, 5.286, 4.71, 1.16)
    storey(m, 4.87, 6.81, 3.66, 3.49, 5, 0xB47952, False)
    roof(m, (0, 8.37, 0), 9.91, 6.28, 3.19, 5.17, 1.52, False, True)
    # The small ridge window is glazed turquoise to break up the tile field.
    for s in BOTH:
        with m.at((0, 8.39, s * 3.86), pi if s < 0 else 0):
            m.block((0, 0.84, 0), (4.42, 1.682, 1.39), JADE, TILE)
            lattice(m, (0, 0.95, 0.84), 3.82, 1.18, 11)
            roof(m, (0, 1.7, 0), 3.16, 2.24, 1.22, 1.97, 0.68, False, True)
    return [m]


def hall():
    m = Carving("VermilionHall")
    for y, w, d, b, c in [
        (-1.53, 21.54, 10, 4.1, SLATE),
        (0.45, 22.1, 10.77, 0.22, PEARL),
        (0.73, 21, 10.38, 0.49, SLATE),
        (1.04, 21.41, 10.74, 0.19, IVORY),
    ]:
        m.block((0, y, 0), (w, b, d), c, STONE, 0.083)
    for s in BOTH:
        for i in range(6):
            m.block(
                (0, 0.09 + i * 0.19, (5.85 - 0.47 * i) * s),
                (6.11 - 0.096 * i, 0.224, 0.76),
                PEARL,
                STONE,
                0.032,
            )
        for k in BOTH:
            with m.at((k * 6.81, 1.16, s * 5.03)):
                sill(m, (0, 0, 0), 6.86, 1.0, IVORY)
        for x in [-9.54, -6.48, -3.05, 3.05, 6.48, 9.54]:
            with m.at((x, 1.13, s * 4.75), pi if s < 0 else 0):
                column(m, 0, 0, 6.59, 0.313, True)
                for j in range(3):
                    color = (GILT, JADE, RED)[j]
                    m.block(
                        (0, 5.697 + j * 0.323, 0),
                        (1.35 + j * 0.54, 0.31, 0.86 + j * 0.556),
                        color,
                        GOLD if j == 0 else TIMBER,
                        0.043,
                    )
                if abs(x) < 7.0:
                    lamp(m, (0, 4.22, 0.91), 1.28)
                    m.beam((0, 4.93, 0.91), (0, 5.91, 0.91), 0.071, BEAM)
                else:
                    brocade(m, (0, 5.31, 0.42), 1.403, 4.281, 0.0)
    storey(m, 1.141, 8.93, 3.71, 6.42, 5, 0x701D27)
    roof(m, (0, 7.77, 0), 12.893, 7.71, 3.16, 6.4, 1.966, False)
    board(m, "鳳鳴殿", 7.01, 6.37, 6.732, 1.838, LAPIS)
    storey(m, 9.51, 7.27, 3.47, 3.341, 5, JADE, False)
    balcony(m, 9.68, 8.06, 4.49, 3.19, False)
    roof(m, (0, 12.94, 0), 10.411, 5.971, 4.171, 4.83, 1.833, False)
    # A sun wheel between a pair of rising gilded feathers crowns the hall.
    for side in BOTH:
        with m.at((0, 15.12, 2.74 * side), pi if side < 0 else 0):
            plaque(m, (0, 0, 0), 1.318, JADE, EDGE, 10)
            for sign in BOTH:
                for i in range(7):
                    m.tube(
                        [
                            (sign * (0.68 + 0.07 * i), -0.61 + 0.126 * i, 0),
                            (sign * (1.73 + 0.191 * i), -0.59 + 0.168 * i, 0.094),
                            (sign * (2.87 + 0.288 * i), -0.04 + 0.263 * i, -0.376),
                            (sign * (3.18 + 0.36 * i), 0.49 + 0.392 * i, -0.65),
                        ],
                        [0.18, 0.238, 0.128, 0.018],
                        GILT if i % 2 else BEVEL,
                        GOLD,
                        6,
                    )
    return [m]


def shell():
    m = Carving("PearlPorch")
    m.lathe(
        (0, 0, 0),
        [(-2.16, 3.48), (0.17, 3.48), (0.33, 3.94), (0.61, 3.94), (0.794, 3.48)],
        [SLATE, PEARL, SLATE, GILT, PEARL],
        STONE,
        8,
        smooth=False,
    )
    for i in range(8):
        with m.at((0, 0.794, 0), i * pi / 4):
            column(m, 0, 2.92, 4.46, 0.166, True)
            m.beam((0, 4.16, 2.92), (2.073, 4.16, 2.073), 0.532, JADE, TIMBER)
            lamp(m, (0, 3.21, 3.286), 0.72)
            if i % 2:
                m.beam((0, 0.756, 2.92), (2.073, 0.756, 2.073), 0.18, BEAM)
            for j in range(3):
                m.tube(
                    [
                        (0, 5.23, 1.17 + j * 1.481),
                        (0, 5.76, 3.61 + j * 0.56),
                        (0, 6.741 + j * 0.084, 4.283 + j * 0.43),
                    ],
                    [0.118, 0.132, 0.037],
                    GILT,
                    GOLD,
                    7,
                )
    roof(m, (0, 5.239, 0), 4.223, 4.223, 2.5, 0.018, 1.101, False, True)
    m.lathe(
        (0, 7.33, 0), [(0, 0.751), (0.55, 0.34), (0.689, 0.63), (0.93, 0.52), (1.31, 0.272)], GILT, GOLD
    )
    m.oval((0, 9.0, 0), 0.582, MINT, LIGHT)
    m.oval((0, 4.33, 0), (0.638, 0.893, 0.638), IVORY, LIGHT)
    for j in range(10):
        with m.at(yaw=tau * j / 10):
            m.tube(
                [(0, 3.57, 0.011), (0, 3.71, 0.624), (0, 4.13, 0.926), (0, 4.71, 0.779)],
                [0.03, 0.197, 0.126, 0.011],
                GILT,
                GOLD,
                7,
            )
    return [m]


def tea():
    m = Carving("TeaCounter")
    m.block((0, 0.546, 0), (5.1, 1.29, 3.05), BEAM, TIMBER, 0.066)
    for s in BOTH:
        for j in range(3):
            x = (j - 1) * 1.66
            m.block((x, 0.62, s * 1.548), (1.51, 0.986, 0.123), JADE, TILE)
            with m.at((x, 0.619, s * 1.647), pi if s < 0 else 0):
                m.beam((-0.51, 0, 0), (0, 0.373, 0), 0.061, GILT, GOLD)
                m.beam((0, 0.373, 0), (0.51, 0, 0), 0.061, GILT, GOLD)
                m.beam((-0.51, 0, 0), (0, -0.373, 0), 0.061, GILT, GOLD)
                m.beam((0, -0.373, 0), (0.51, 0, 0), 0.061, GILT, GOLD)
        for k in BOTH:
            column(m, 2.43 * s, 1.443 * k, 3.617, 0.106, True)
        lamp(m, (2.435 * s, 2.324, 1.839), 0.684)
    m.block((0, 1.192, 0), (5.61, 0.141, 3.61), 0xA36442, TIMBER, 0.043)
    for i in range(5):
        x = (i - 2) * 0.92
        m.lathe(
            (x, 1.26, -0.17),
            [(0.0, 0.213), (0.12, 0.35), (0.513, 0.372), (0.67, 0.218), (0.82, 0.15)],
            [BLUE, IVORY, MINT, BLUE, GILT],
            GLAZE,
            12,
        )
        m.lathe(
            (x, 1.27, 1.1),
            [(0.0, 0.095), (0.04, 0.095), (0.158, 0.161), (0.169, 0.164), (0.126, 0.131)],
            [IVORY, BLUE, IVORY, GILT, 0x98321E],
            GLAZE,
            12,
        )
        m.oval((x, 1.39, 1.1), (0.13, 0.014, 0.13), 0xA13D1A, GLASS, 8, 3)
    m.block((0, 3.551, 0), (5.71, 0.36, 3.459), RED, TIMBER)
    roof(m, (0, 3.702, 0), 3.481, 2.573, 1.272, 1.562, 0.637, False, True)
    board(m, "茗茶", 3.178, 1.891, 2.252, 0.799, RED)
    return [m]


KIT.update({"RiverInn": inn, "PhoenixHall": hall, "ShellPavilion": shell, "TeaBooth": tea})


def lion():
    """A stone guardian with a stylised curly mane and one paw on a pearl."""
    m = Carving("JadeLion")
    slate = 0x677881
    for y, h, w, c in [
        (-0.013, 0.336, 1.986, SLATE),
        (0.206, 0.143, 1.771, PEARL),
        (0.542, 0.523, 1.663, slate),
        (0.871, 0.136, 1.819, PEARL),
        (0.993, 0.15, 1.917, SLATE),
    ]:
        m.block((0, y, 0), (w, h, w), c, STONE, 0.04)
    for s in BOTH:
        with m.at((0, 0.543, s * 0.871), pi if s < 0 else 0):
            plaque(m, (0, 0, 0), 0.241, LAPIS, MINT, 6)
    m.oval((0, 1.86, -0.165), (0.651, 0.973, 0.623), slate, STONE)
    m.oval((0, 2.93, 0.138), (0.761, 0.637, 0.672), PEARL, STONE, 16, 9)
    m.oval((0, 2.681, 0.74), (0.39, 0.207, 0.228), slate, STONE)
    m.oval((0, 2.911, 0.862), (0.177, 0.109, 0.154), BLACK, STONE, 9, 6)
    m.oval((0, 2.512, 0.72), (0.326, 0.119, 0.138), SLATE, STONE, 9, 6)
    for s in BOTH:
        m.oval((s * 0.29, 3.018, 0.739), (0.122, 0.134, 0.071), LAPIS, TILE, 10, 6)
        m.oval((s * 0.28, 3.018, 0.799), 0.058, MINT, GLASS, 8, 4)
        m.oval((s * 0.42, 1.46, -0.354), (0.394, 0.417, 0.456), slate, STONE, 12, 6)
        m.tube(
            [(s * 0.431, 2.293, 0.281), (s * 0.473, 1.822, 0.381), (s * 0.36, 1.167, 0.579)],
            [0.242, 0.217, 0.181],
            PEARL,
            STONE,
            10,
        )
        m.oval((s * 0.361, 1.192, 0.613), (0.221, 0.161, 0.246), slate, STONE)
        for j in range(3):
            m.oval((s * 0.353 + (j - 1) * 0.12, 1.187, 0.825), (0.07, 0.074, 0.105), PEARL, STONE, 7, 4)
        m.tube(
            [(s * 0.124, 3.12, 0.834), (s * 0.37, 3.223, 0.721), (s * 0.56, 3.32, 0.46)],
            [0.086, 0.108, 0.032],
            SLATE,
            STONE,
            8,
        )
        m.oval((s * 0.6, 3.431, -0.111), (0.172, 0.262, 0.107), SLATE, STONE, 9, 7)
    for i in range(18):
        a = i * tau / 18
        u, v = cos(a), sin(a)
        m.oval((u * 0.711, 2.921 + v * 0.661, 0.127), 0.191, slate, STONE, 8, 5)
        m.tube(
            [
                (
                    0.71 * u + 0.152 * cos(t * 0.56) * (1 - t / 15),
                    2.93 + 0.663 * v + 0.151 * sin(t * 0.56) * (1 - t / 15),
                    0.301,
                )
                for t in range(14)
            ],
            0.032,
            PEARL,
            STONE,
            5,
        )
    m.ring((0, 2.29, 0), 0.62, 0.081, GILT)
    m.oval((0, 2.203, 0.719), 0.141, BEVEL, GOLD)
    m.oval((0, 1.314, 0.725), 0.218, MINT, GLAZE, 11, 8)
    return [m]


def rock():
    """Bands of wind-cut red sandstone, including the cool undersides."""
    m = Carving("Windstone")
    rng = Random(1741)
    for j in range(4):
        x = 0 if j == 0 else sin(j * 2.094) * 1.12
        z = 0 if j == 0 else cos(j * 2.094) * 1.12
        with m.at((x, -0.791, z), rng.uniform(0, tau), 1 if j == 0 else rng.uniform(0.29, 0.61)):
            y = 0.0
            for i in range(9):
                w = (1.174 - 0.061 * i) * rng.uniform(0.916, 1.114)
                h = rng.uniform(0.326, 0.731)
                tint = rng.choice([0xB74B2D, 0xBB623F, 0x8D4034, 0xD67242])
                m.lathe(
                    (0, y, 0),
                    [(0, w * 0.76), (0.13, w), (h * 0.921, w * 1.037), (h, w * 0.923)],
                    [0x522A31, tint, shade(tint, 1.12), 0xED9D5E],
                    STONE,
                    7,
                    smooth=False,
                )
                y += h * 0.946
    return [m]


KIT.update({"LionPlinth": lion, "OchreStack": rock})


def row():
    """Whitewashed two-family shophouse with a continuous arcade."""
    m = Carving("Waterside")
    m.block((0, 0.131, 0), (17.12, 0.412, 6.19), SLATE, STONE, 0.073)
    storey(m, 0.34, 8.25, 2.58, 3.426, 7, PLASTER, True)
    for s in BOTH:
        with m.at((0, 0, s * 3.06), pi if s < 0 else 0):
            m.block((0, 3.91, 0.731), (17.25, 0.131, 2.69), JADE, TILE, 0.03)
            m.block((0, 3.846, 1.984), (17.51, 0.219, 0.133), BEAM, TIMBER, 0.025)
            for j in range(-3, 4):
                with m.at((j * 2.701, 0.0, 1.476)):
                    m.block((0, 1.93, 0), (0.19, 3.95, 0.19), RED, TIMBER, 0)
                    m.block((0, 0.23, 0), (0.45, 0.491, 0.45), PEARL, STONE, 0.061)
                    if j % 2:
                        lamp(m, (0, 3.12, 0.25), 0.613)
                        m.beam((0, 3.751, 0), (0, 3.681, 0.51), 0.107, BEAM)
        m.block((s * 4.31, 5.47, 0.0), (8.09, 3.14, 5.63), PLASTER, STONE, 0.042)
        for side in BOTH:
            with m.at((s * 4.31, 5.351, side * 2.94), pi if side < 0 else 0):
                lattice(m, (0, 0.067, 0), 5.8, 1.73, 14, s == side)
                for k in BOTH:
                    m.block((k * 3.62, 0.21, 0), (0.287, 3.08, 0.231), BEAM, TIMBER, 0.016)
                sill(m, (0, -1.335, 0.571), 7.71, 0.576, BEAM)
        roof(m, (s * 4.32, 7.06, 0.0), 4.626, 3.836, 1.916, 2.113, 0.62, False, True)
    return [m]


def revetment():
    m = Carving("Wharf")
    m.block((0, -1.565, 0), (17.44, 3.13, 0.89), SLATE, STONE, 0.02)
    m.block((0, -0.097, 0), (17.45, 0.211, 1.02), PEARL, STONE)
    for j in range(8):
        x = (j - 3.5) * 2.18
        m.block((x, 0.517, 0), (0.246, 1.11, 0.23), 0xB3B6A8, STONE, 0)
        m.block((x, 0.192, 0), (0.413, 0.397, 0.386), PEARL, STONE, 0)
        m.oval((x, 1.13, 0), (0.161, 0.223, 0.156), PEARL, STONE, 6, 4)
        m.block((x, -0.797, 0.466), (1.89, 0.142, 0.117), BLACK, STONE, 0)
    for y, h, c in [(0.24, 0.181, SLATE), (0.816, 0.16, PEARL), (0.91, 0.047, IVORY)]:
        m.block((0, y, 0), (17.49, h, 0.193), c, STONE, 0)
    return [m]


def light_rope():
    """Light chains pass in front of both markets and the festival stage."""
    m = Carving("TempleFair")
    for s in BOTH:
        column(m, 16.8 * s, 0, 6.56, 0.178, True)
        m.oval((s * 16.8, 6.61, 0), (0.197, 0.326, 0.197), GILT, GOLD, 8, 6)
    m.tube([(1.2 * j, 4.72 + 0.009 * j * j, 0) for j in range(-14, 15)], 0.037, BEAM, TIMBER, 5)
    for j in range(-6, 7):
        lamp(m, (j * 2.4, 4.344 + 0.036 * j * j, 0), 0.739 if j % 2 else 0.928)
    return [m]


def rack():
    m = Carving("SwordRack")
    m.block((0, 0.14, 0), (4.56, 0.357, 1.12), SLATE, STONE, 0.047)
    for x in [-1.87, 1.87]:
        column(m, x, 0, 2.24, 0.119, True)
        m.oval((x, 2.324, 0), (0.126, 0.26, 0.126), GILT, GOLD, 7, 4)
    for h in [0.41, 1.37, 1.91]:
        m.block((0, h, 0), (4.39, 0.162, 0.353), BEAM, TIMBER, 0.031)
        m.block((0, h + 0.081, 0.177), (4.26, 0.043, 0.068), GILT, GOLD)
    for j in range(-3, 4):
        with m.at((j * 0.534, 0, 0.24)):
            m.lathe(
                (0, 0.497, 0), [(0, 0.021), (0.236, 0.091), (1.37, 0.104)], PEARL, GOLD, 4, smooth=False
            )
            m.block((0, 1.896, 0), (0.372, 0.087, 0.146), GILT, GOLD, 0.027)
            m.lathe(
                (0, 1.89, 0),
                [(0, 0.062), (0.436, 0.043), (0.46, 0.087), (0.521, 0.051)],
                [INK, JADE, GILT, MINT],
                TILE,
                7,
            )
            m.tube(
                [(0.071, 2.378, 0), (0.157, 2.06, 0.017), (0.158, 1.761, 0.053)],
                [0.024, 0.051, 0.041],
                RED,
                SILK,
                6,
            )
    return [m]


KIT.update({"WaterRow": row, "QuayRail": revetment, "LightRope": light_rope, "JianStand": rack})


def target():
    """A banded training post. The crossed arms and target rotate about a pin."""
    base = Carving("PracticePost")
    base.lathe(
        (0, 0, 0),
        [(0, 0.592), (0.128, 0.613), (0.238, 0.432), (0.337, 0.493), (0.389, 0.316)],
        [BLACK, PEARL, SLATE, BEVEL, BEAM],
        STONE,
        12,
        smooth=False,
    )
    base.lathe((0, 0, 0), [(0.385, 0.236), (0.773, 0.199), (1.276, 0.172), (2.087, 0.163)], BEAM, TIMBER)
    base.ring((0, 0.541, 0), 0.211, 0.037, GILT)
    body = Carving("WindingArms", (0, 1.32, 0))
    body.lathe(
        (0, 0, 0),
        [(0.71, 0.22), (0.79, 0.36), (1.39, 0.381), (1.82, 0.327), (1.94, 0.188)],
        [BEAM, RED, 0xA5532F, BEAM, BLACK],
        TIMBER,
    )
    for y in [0.793, 1.734, 1.821]:
        body.ring((0, y, 0), 0.351, 0.037, BEVEL)
    for s in BOTH:
        body.beam((s * 0.16, 1.53, 0), (s * 0.873, 1.231, 0.171), 0.151, BEAM)
        body.oval((s * 0.826, 1.228, 0.159), (0.14, 0.162, 0.142), GILT, GOLD, 8, 4)
        with body.at(yaw=pi if s < 0 else 0):
            plaque(body, (0, 1.313, 0.421), 0.452, RED, MINT, 8)
    body.oval((0, 2.066, 0), (0.233, 0.262, 0.233), 0xA06A47, TIMBER, 12, 6)
    body.lathe(
        (0, 2.141, 0),
        [(0, 0.263), (0.03, 0.507), (0.12, 0.371), (0.281, 0.109), (0.35, 0.069)],
        JADE,
        TILE,
    )
    body.oval((0, 2.49, 0), 0.091, GILT, GOLD, 7, 4)
    return [base, body]


KIT["WillowPost"] = target
