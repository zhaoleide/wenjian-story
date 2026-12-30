"""Rain-country crests, clan marks and three articulated boss instruments.

Coordinates are in the rest pose of each resident. Claws, ear plumes and
armour move with their original joints. A boss aureole has its own pivot.
"""

from math import cos, sin, tau

from forge import BOTH, Carving, V, X, Y, Z, GLASS, GOLD, LIGHT, colors
from ornaments import brooch, bell, drop, ribbon, SILVER
from terrace import GILT, EDGE


def ray(a):
    return V((cos(a), sin(a), 0))


def hoop(m, p, radius, width, dye, count=40):
    m.tube(
        [p + ray(tau * i / count) * radius for i in range(count + 1)],
        width,
        dye,
        GOLD,
        5,
        axis=Z,
        caps=False,
    )


def charm(meshes, name, coat, dark, light):
    centre, radius, spokes = {
        "TempleLord": ((0, 1.56, -0.59), 1.12, 8),
        "SkyRoc": ((0, 0.34, -0.55), 0.898, 6),
        "TempestWyrm": ((0, 1.67, -0.82), 1.34, 5),
    }[name]
    root = V(centre)
    m = Carving("StormWheel", centre)
    metal = GILT if name == "TempleLord" else SILVER
    hoop(m, root, radius, 0.024, metal)
    hoop(m, root, radius * 0.942, 0.012, EDGE if spokes == 8 else coat)
    for i in range(spokes):
        angle = tau * i / spokes
        v, cross = ray(angle), ray(angle + tau * 0.25)
        p = root + v * radius
        if name == "TempleLord":
            # The eight trigrams are read from the axle outwards.
            for j in range(3):
                base = p + v * (0.08 + j * 0.064)
                if (i >> j) & 1:
                    m.tube([base - cross * 0.124, base + cross * 0.124], 0.018, EDGE, GOLD, 4)
                else:
                    for s in BOTH:
                        m.tube(
                            [base + cross * s * 0.029, base + cross * s * 0.124], 0.018, light, LIGHT, 4
                        )
            brooch(m, p, 0.077, 5, coat, light, GILT)
        elif name == "SkyRoc":
            # Blade-shaped flight feathers fan out from a bright shaft.
            for s in BOTH:
                tip = p + v * 0.501
                ribbon(
                    m,
                    [p - v * 0.064, p + v * 0.224 + cross * (0.14 * s), tip],
                    0.084,
                    cross,
                    dark,
                    light,
                    EDGE,
                )
            m.tube([p, p + v * 0.38], 0.015, light, LIGHT, 4)
            m.oval(p, 0.071, GILT, GOLD, 8, 4)
        else:
            for j in range(3):
                root0 = p + cross * (0.094 * j)
                ribbon(
                    m,
                    [
                        root0,
                        root0 + v * (0.54 - 0.078 * j) + cross * 0.17,
                        root0 + v * (0.19 - 0.085 * j) + cross * 0.76,
                    ],
                    0.13 - 0.022 * j,
                    Z,
                    dark,
                    light,
                    metal,
                )
            m.oval(p, 0.098, light, GLASS, 7, 4)
        for j in range(1, 6):
            k = ray(angle + tau / spokes * (j / 6))
            m.oval(
                root + k * radius + Z * 0.02,
                0.034 if j == 3 else 0.019,
                light,
                LIGHT if j == 3 else GOLD,
                6,
                3,
            )
    meshes.append(m)


def regalia(meshes, name, recipe):
    _, _, coat, dark, light = recipe
    by = {m.name: m for m in meshes}
    head = by.get("Head", by.get("Mask"))
    if name in ("TempleLord", "SkyRoc", "TempestWyrm"):
        charm(meshes, name, coat, dark, light)
    if name == "TempleLord":
        brooch(head, (0, 2.063, 0.285), 0.151, 8, dark, light, GILT)
        for j in range(-4, 5):
            p = V((0.071 * j, 2.158, 0.247 - 0.015 * j * j))
            q = p + V((0.012 * j, 0.31 - 0.04 * abs(j), -0.172))
            head.tube([p, q], [0.061, 0.029], GILT, GOLD, 6)
            head.oval(q, 0.036, light, GLASS, 6, 4)
    for s in BOTH:
        sign = "L" if s > 0 else "R"
        if name == "ArcFang":
            root = V((s * 0.19, 1.33, 0.87))
            for j in range(3):
                tip = root + V((s * (0.292 + 0.031 * j), 0.336 - 0.184 * j, -0.389))
                ribbon(
                    head,
                    [root, root + V((s * 0.183, 0.267 - 0.119 * j, -0.063)), tip],
                    0.066,
                    Y,
                    coat,
                    light,
                    SILVER,
                    stripe=True,
                )
        elif name == "VesperOwl":
            p = V((s * 0.095, 0.554, 0.621))
            hoop(head, p, 0.103, 0.018, GILT, 16)
            head.oval(p, (0.078, 0.089, 0.063), light, GLASS, 10, 4)
            head.oval(p + Z * 0.051, (0.039, 0.06, 0.026), dark, GOLD, 8, 4)
            head.oval(p + V((0.011, 0.03, 0.071)), 0.015, SILVER, LIGHT, 6, 3)
            ribbon(
                head,
                [p + Y * 0.072, (s * 0.27, 0.82, 0.51), (s * 0.261, 1.09, 0.226)],
                0.072,
                X,
                coat,
                dark,
            )
        elif name == "AshDoll":
            p = V((s * 0.207, 1.838, 0.193))
            q = p + V((s * 0.228, 0.29, -0.083))
            head.tube([p, q, q + Y * 0.131], [0.088, 0.061, 0.017], GILT, GOLD, 6)
            ribbon(
                head,
                [p, (s * 0.39, 1.67, 0.331), (s * 0.301, 1.242, 0.24)],
                0.083,
                X,
                coat,
                0xFFCD79,
                EDGE,
                stripe=True,
            )
        elif name == "VoltScorpion":
            for j in range(4):
                base = V((s * 0.17, 0.79, 0.171 - 0.134 * j))
                end = base + V((s * (0.32 + 0.06 * j), 0.34 - 0.017 * j, -0.222))
                by["Shell"].tube(
                    [base, base.lerp(end, 0.58) + Y * 0.092, end], [0.064, 0.055, 0.003], light, GLASS, 5
                )
        elif name == "LitMoth":
            wing = by["Wing" + sign]
            p = V((s * 0.21, 0.054, 0.071))
            for i in range(4):
                tip = V((s * (1.056 + 0.136 * sin(i)), 0.818 - 0.295 * i, -0.272))
                wing.tube([p, p.lerp(tip, 0.47) + Z * 0.056, tip], [0.021, 0.012, 0.007], light, GOLD, 4)
                brooch(wing, tip, 0.088 - 0.004 * i, 5, coat, light, SILVER)
        elif name == "BellGuard":
            pos = V((s * 0.61, 1.425, 0.324))
            bell(by["Arm" + sign], pos, 0.319, coat, light, GILT)
            drop(by["Arm" + sign], pos - Y * 0.293, 0.231, light, GILT)
        elif name == "GaleRhino":
            chest = by["Chest"]
            for j in range(5):
                p = V((s * 0.28, 1.172, 0.31 - j * 0.182))
                tip = p + V((s * 0.396, 0.431 - j * 0.045, -0.314))
                ribbon(chest, [p, p + V((s * 0.276, 0.421, -0.02)), tip], 0.136, Z, coat, SILVER, GILT)
                chest.oval(tip, 0.036, light, LIGHT, 6, 3)
        elif name in ("IrisFalcon", "SkyRoc"):
            wing = by["Wing" + sign]
            for i in range(5):
                p = V((s * (0.58 + i * 0.197), 0.19 + 0.079 * i, 0.08 - 0.067 * i))
                tip = p + V((s * (0.377 + i * 0.083), 0.694 + 0.027 * i, -0.415))
                if name == "SkyRoc":
                    tip.y += 0.26
                    tip.x += s * 0.272
                ribbon(
                    wing,
                    [p, p.lerp(tip, 0.582) + Y * 0.206, tip],
                    0.105,
                    Y,
                    dark,
                    light,
                    GILT,
                    stripe=True,
                )
                brooch(wing, p + Z * 0.067, 0.087, 4, dark, light, GILT)
        elif name in ("RimeViper", "TempestWyrm"):
            for j in range(7):
                p = V((s * 0.126, 1.99 - 0.076 * j, -0.042))
                tip = p + V((s * (0.56 + 0.15 * sin(0.69 * j)), 0.367 - j * 0.112, -0.226))
                if name == "TempestWyrm":
                    tip.z -= 0.126
                    tip.x *= 1.34
                ribbon(
                    head,
                    [p, p.lerp(tip, 0.63) + Z * 0.071, tip],
                    0.121,
                    Y,
                    coat,
                    light,
                    SILVER,
                    stripe=True,
                )
                head.oval(tip, 0.024, light, LIGHT, 6, 3)
        elif name == "TempleLord":
            for i in range(3):
                p = V((s * (0.517 + i * 0.172), 1.58 - i * 0.049, 0.076))
                tip = p + V((s * (0.331 + i * 0.046), 0.675 - i * 0.082, -0.456))
                ribbon(
                    by["Arm" + sign],
                    [p, p.lerp(tip, 0.46) + Y * 0.212, tip],
                    0.131,
                    X,
                    coat,
                    light,
                    GILT,
                    stripe=True,
                )
            bell(by["Harness"], (s * 0.39, 1.31, 0.416), 0.427, dark, light, EDGE)
