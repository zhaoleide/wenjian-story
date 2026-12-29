"""The travelling sword immortal's three shoulder-height ritual implements."""

from math import pi, tau
from mathutils import Matrix
from forge import Carving, X, BOTH, ORIGIN, GOLD, GLASS, LIGHT, STONE, polar
from landscapes import wheel, BRASS, COPPER, GILT, JADE, BLUE, VIOLET
from timbers import tassel


def mirror():
    m = Carving("TideMirror")
    m.tube([(0, 0, -0.039), (0, 0, 0.031)], 0.164, 0x14716B, GLASS, 24, axis=X)
    for s in BOTH:
        wheel(m, (0, 0, s * 0.031), 0.157, 0.012, BRASS, GOLD, 32)
        wheel(m, (0, 0, s * 0.033), 0.124, 0.006, JADE, LIGHT, 32)
        m.oval((0, 0, s * 0.036), (0.112, 0.112, 0.027), 0x62DACC, GLASS, 18, 6)
        m.oval((0, 0, s * 0.056), (0.036, 0.036, 0.024), 0xFFF2A3, LIGHT, 12, 6)
    for i in range(8):
        with m.at(rotation=Matrix.Rotation(pi * i / 4, 3, "Z")):
            h = 0.221 if i % 2 else 0.253
            m.tube(
                [(0, 0.131, 0), (0, 0.177, 0), (0, h, 0)],
                [0.018, (0.044, 0.026), 0.003],
                [BRASS, GILT, COPPER],
                GOLD,
                6,
                axis=X,
            )
            m.oval((0, 0.178, 0), (0.019, 0.032, 0.033), JADE, LIGHT, 8, 4)
    for x in [-0.164, 0, 0.164]:
        tassel(m, x, -0.188 if x == 0 else -0.042, 0, 0.261)
    return [m]


def seal():
    m = Carving("StormSeal")
    m.block((0, -0.057, 0), (0.315, 0.208, 0.315), 0x452B75, GLASS, 0.022)
    for h in [-0.151, -0.114, 0.016, 0.063]:
        m.block((0, h, 0), (0.344, 0.029, 0.344), BRASS if h < 0 else GILT, GOLD, 0.012)
    for i in range(4):
        with m.at(yaw=i * pi / 2):
            for x in BOTH:
                m.block((0.133 * x, -0.044, 0.151), (0.028, 0.173, 0.028), COPPER, GOLD)
            m.tube(
                [
                    (0.012, 0.034, 0.163),
                    (-0.032, -0.035, 0.163),
                    (0.028, -0.048, 0.163),
                    (-0.014, -0.121, 0.163),
                ],
                [0.01, 0.022, 0.021, 0.006],
                VIOLET,
                LIGHT,
                5,
            )
            m.tube(
                [(0.14, 0.06, 0.14), (0.112, 0.128, 0.117), (0.044, 0.151, 0.034)],
                [0.036, 0.017, 0.007],
                GILT,
                GOLD,
                7,
            )
    m.lathe((0, 0.069, 0), [(0, 0.118), (0.061, 0.091), (0.104, 0.057)], BRASS, GOLD, 10)
    m.oval((0, 0.178, 0), 0.071, VIOLET, LIGHT, 12, 6)
    wheel(m, (0, 0.18, 0), 0.099, 0.009, GILT, GOLD, 18)
    tassel(m, 0.133, -0.141, -0.133, 0.312)
    return [m]


def pearl():
    m = Carving("DeepPearl")
    m.oval(ORIGIN, 0.108, 0x50D6FE, GLASS, 18, 10)
    m.oval((0.013, 0.026, 0.029), 0.092, 0xC4FFFF, LIGHT, 18, 10)
    for i in range(3):
        with m.at(rotation=Matrix.Rotation(tau * i / 3, 3, "Y") @ Matrix.Rotation(0.46, 3, "X")):
            m.ring(ORIGIN, 0.171, 0.009, GILT, GOLD, 32)
            m.oval((0, 0, 0.177), 0.028, BLUE, LIGHT, 9, 5)
    for i in range(6):
        a = tau * i / 6
        m.tube(
            [
                polar(a, 0, -0.19),
                polar(a + 0.413, 0.143, -0.144),
                polar(a + 0.77, 0.218, -0.044),
                polar(a + 0.94, 0.246, 0.068),
            ],
            [0.027, (0.053, 0.021), (0.031, 0.014), 0.002],
            [COPPER, BRASS, GILT, GILT],
            GOLD,
            6,
        )
    for s in BOTH:
        m.lathe(ORIGIN, [(0.134 * s, 0.033), (0.185 * s, 0.063), (0.235 * s, 0.005)], BRASS, GOLD, 8)
    tassel(m, 0, -0.183, 0, 0.234)
    return [m]
