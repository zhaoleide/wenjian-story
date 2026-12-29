"""Swept half-up hairstyle with layered cutout fibres, combed centre part,
silk ties, a cloisonné hairpin and jade pendant earrings."""

from math import cos, sin, tau
from random import Random

from rig import PONY
from weave import GOLD, SIDES, V, chain, samples, swatch


def hair(w):
    locks, wisps, ties = w['Locks'], w['Wisps'], w['SilkTie']
    random = Random(683)
    roll = random.uniform

    def lock(path, bind, axis=(1, 0, 0), thick=0.5, steps=3):
        locks.strand(path, 0xFFFFFF, bind, 8, steps, thick, axis)

    def plume(path, bind, axis=(1, 0, 0), steps=3, cols=3, bend=0.26, turn=0, cloth=False):
        rows = samples(path, steps)
        side = V(axis)
        pairs = []
        for i in range(len(rows)):
            t = (V(rows[min(len(rows) - 1, i + 1)][:3]) - V(rows[max(0, i - 1)][:3])).normalized()
            if abs(side.dot(t)) > 0.996:
                side = V((0, 1, 0)) if abs(t.y) < 0.95 else V((0, 0, 1))
            normal = t.cross(side).normalized()
            side = normal.cross(t).normalized()
            pairs.append((side, normal))

        def at(u, v):
            i = round(v * (len(rows) - 1))
            p = V(rows[i][:3])
            size = max(0.00003, rows[i][3])
            side, normal = pairs[i]
            a = turn * v
            dh = u * 2 - 1
            x = dh * size
            y = bend * size * (1 - dh * dh)
            p += side * (x * cos(a) - y * sin(a)) + normal * (y * cos(a) + x * sin(a))
            b = bind(v) if callable(bind) else bind
            uv = swatch('SilkTie', v, u) if cloth else (u, 1 - 0.984 * v)
            return p, 0xFFFFFF, b, uv

        (ties if cloth else wisps).grid(cols, len(rows) - 1, at)
        if cloth:
            links = len(rows) - 1
            w['Ornaments'].line([at(0.98, i / links)[0] for i in range(links + 1)], 0.00086, GOLD, bind, 3)

    # Two long sections fall behind the ears and change direction past the
    # shoulder. The front of the face remains completely open.
    for d, k in SIDES:
        temple = lambda v: chain(v, (0.47, 'Head'), (0.864, 'Tress' + k))
        for j in range(7):
            a = j * 0.009
            off = 0.018 * sin(j * 3)
            line = [
                (d * 0.092, 2.253, -0.054 - a, 0.012),
                (d * 0.118, 2.137, -0.057 - a, 0.021),
                (d * 0.119, 2.082, -0.044 - a, 0.019),
                (d * (0.114 + 0.49 * a), 2.003, -0.041 - a, 0.022),
                (d * (0.117 + a), 1.951, -0.082 - a, 0.024),
                (d * (0.133 + a), 1.909, -0.127 - a, 0.025),
                (d * (0.156 + 1.25 * a), 1.856, -0.175 - a, 0.022),
                (d * (0.229 + off), 1.716 - a, -0.226 - a, 0.021),
                (d * (0.197 + off * 2), 1.579 - a, -0.281 - a, 0.013),
                (d * (0.147 + off), 1.452 - a, -0.337 - a, 0.0001),
            ]
            if j % 2 == 0:
                lock(line, temple, (1, 0, 0), 0.67, 2)
            plume(
                [(x + 0.004 * sin(i * 0.7 + a), y, z + 0.012, r * 1.41) for i, (x, y, z, r) in enumerate(line)],
                temple,
                (1, 0.6 * d, 0),
                3,
                3,
                0.32,
                -0.78 * d,
            )
        # Tapered flyaways outside the main silhouette.
        for j in range(4):
            r = 0.00069 if j < 2 else 0.00181
            side = [
                (d * 0.098, 2.26, -0.08, 0.005),
                (d * (0.146 + 0.004 * j), 2.181, -0.085, r),
                (d * (0.144 + 0.003 * j), 2.065, -0.062, r),
                (d * (0.157 + 0.009 * j), 1.94, -0.078, r * 0.71),
                (d * (0.18 + 0.011 * j), 1.861, -0.145, r * 0.51),
                (d * (0.213 + 0.021 * j), 1.757, -0.273, 0.0001),
            ]
            plume(side, temple, steps=4, cols=2, turn=d * 0.25)
    # Hair loop and knot, pulled back from the face.
    for i in range(6):
        off = (i - 2.5) * 0.018
        path = [
            (off * 0.88, 2.25, -0.016, 0.007),
            (off, 2.366, -0.056, 0.037),
            (off * 1.24, 2.392 - abs(off) * 0.33, -0.112, 0.029),
            (off * 1.1, 2.367, -0.17, 0.027),
            (off * 0.77, 2.261, -0.171, 0.002),
        ]
        lock(path, 'Head', thick=0.77, steps=2)
        plume([(x, y + 0.012, z, r * 1.16) for x, y, z, r in path], 'Head')
    pony = lambda v: chain(
        v,
        (0, 'Head'),
        (0.115, 'Ponytail1'),
        (0.32, 'Ponytail2'),
        (0.55, 'Ponytail3'),
        (0.71, 'Ponytail4'),
        (0.93, 'Ponytail5'),
    )
    for i in range(38):
        a = tau * (i % 12 + roll(-0.13, 0.13)) / 12
        shell = 1 if i < 12 else roll(1.23, 1.68)
        wav = roll(-0.49, 0.39)
        end = roll(-0.13, 0.18)
        path = []
        for j, (x, y, z) in enumerate(PONY):
            phase = a + 0.148 * j + wav * sin(0.87 * j)
            rx = [0.032, 0.059, 0.092, 0.103, 0.105, 0.132][j] * shell
            rz = [0.024, 0.064, 0.071, 0.075, 0.081, 0.111][j] * shell
            r = [0.02, 0.043, 0.046, 0.043, 0.022, 0.00016][j]
            if i >= 12:
                r *= roll(0.48, 0.93)
            path.append(
                (
                    x + rx * sin(phase),
                    y + (0.008 + end * (j / 5) ** 2) * sin(a) + 0.018 * cos(phase),
                    z + rz * cos(phase) - 0.037,
                    r,
                )
            )
        side = (cos(a), 0, -sin(a))
        if i < 12:
            lock(path, pony, side, 0.9, 3)
        plume(path, pony, side, steps=4, cols=3, bend=0.31, turn=roll(-1.3, 1.2))
    for d, k in SIDES:
        bind = lambda v: chain(
            v, (0, 'Head'), (0.11, 'Ribbon1' + k), (0.37, 'Ribbon2' + k), (0.65, 'Ribbon3' + k), (0.91, 'Ribbon4' + k)
        )
        path = [
            (d * 0.018, 2.288, -0.184, 0.031),
            (d * 0.092, 2.288, -0.277, 0.043),
            (d * 0.132, 2.11, -0.345, 0.034),
            (d * 0.146, 1.966, -0.42, 0.029),
            (d * 0.202, 1.792, -0.506, 0.031),
            (d * 0.195, 1.586, -0.59, 0.022),
            (d * 0.213, 1.31, -0.737, 0.028),
            (d * 0.323, 1.103 + d * 0.124, -0.898, 0.019),
            (d * 0.493, 1.121 + d * 0.11, -1.137, 0.001),
        ]
        plume(path, bind, axis=(1, -d * 0.55, 0.3), steps=5, cols=4, bend=0.24, turn=-d * 2.3, cloth=True)
        plume(
            [(x + d * 0.029 * sin(i), y + 0.021 * i, z - 0.027 * i, r * 0.44) for i, (x, y, z, r) in enumerate(path)],
            bind,
            axis=(1, -d * 0.69, 0.21),
            steps=5,
            cols=3,
            bend=0.17,
            turn=-d * 1.13,
            cloth=True,
        )
