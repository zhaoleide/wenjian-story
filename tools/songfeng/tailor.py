"""Eight full costumes for Yun. Surface coordinates are in metres at bind pose.

Paint stores three one-bit channels naming the material of a complete face.
Silk UV addresses the hand-drawn two-dimensional embroidery on that panel.
Blender files are recoloured to a wearable palette after the glTF is written.
"""

from math import cos, sin, pi, tau, sqrt
from pathlib import Path
import sys

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/songfeng"))
from wardrobe import OUT, SIDES, skeleton, pack
from weave import Surface, chain, clamp, mix, curve, samples, rgba
from attire import arm_bind, bodice, BODY, trunk
import bpy

SILK = 0xFF0000
SECOND = 0x00FF00
LINING = 0x0000FF
PEARL = 0xFFFFFF
THREAD = 0xFFFF00
STONE = 0x00FFFF
BINDING = 0xFF00FF
SOLE = 0
THEMES = [
    (0x144E55, 0x183040, 0xAACDBB, 0xE9C486, 0x62E0CD),
    (0xE96A8D, 0x87234C, 0xFFE9D1, 0xF8C882, 0xAAEFD1),
    (0xDAF0FF, 0x283F64, 0x7EA9D4, 0xD4E5FF, 0x53DFFF),
    (0x231D43, 0x5E4CBA, 0x111328, 0xC6CDFF, 0x5DDEFF),
    (0xB02428, 0x5D1429, 0xFFD3AA, 0xF8CA62, 0xE78657),
    (0x3094AD, 0x274173, 0xE5FAEB, 0xFFF5CB, 0xA7FFEB),
    (0xC52C36, 0x35142B, 0xFFE7C4, 0xFFBD64, 0xFF8546),
    (0x1C234E, 0x5C4C9F, 0xACDAED, 0xFFE2A8, 0x74E8FF),
    (0xFFAD82, 0xB73D49, 0xFFEBD0, 0xFFCE72, 0x85FCE7),
    (0xE0F2FF, 0x16364B, 0x5796AC, 0xD2E9FF, 0x72EEFF),
    (0x392653, 0x5946B2, 0x181C44, 0xECB6FB, 0x56EEFF),
    (0xFCF6EB, 0x116365, 0xB6262B, 0xF1BB64, 0x72D9C1),
]


class Cut(Surface):
    def __init__(self, name):
        super().__init__(name)
        self.threads = []

    def grid(self, u, v, vertex, closed=False, flip=False):
        # Unembroidered panels still need a UV derivative on each triangle
        # for tangent generation and anisotropic sampling in the renderer.
        def stitch(a, b):
            item = vertex(a, b)
            if len(item) == 3:
                return (*item, (0.002 + 0.018 * a, 0.002 + 0.018 * b))
            return item

        super().grid(u, v, stitch, closed, flip)

    def vert(self, pos, c, bind, uv=None):
        self.threads.append(uv or (0.0, 0.0))
        role = sum(255 << i for i in (0, 8, 16) if (c >> i) & 128)
        return super().vert(pos, role, bind)

    def emit(self, arm):
        obj = super().emit(arm)
        layer = obj.data.uv_layers.new(name="Silk")
        for loop in obj.data.loops:
            u, v = self.threads[loop.vertex_index]
            layer.data[loop.index].uv = (u, 1 - v)
        return obj


def line(p, fn, color, bind, width=0.0025, count=23, n=5):
    p.line([fn(i / count) for i in range(count + 1)], width, color, bind, n)


def spot(p, at, r, tone, bone, elongate=1.0):
    p.bead(at, (r, r * elongate, r * 0.83), tone, bone, 9, 5)


def flower(p, at, r, bone, number=6, offset=0, style=False):
    x, y, z = at
    for n0 in range(number):
        a = offset + tau * n0 / number

        def petal(u, v):
            s = (2 * u - 1) * (0.386 * max(0.001, sin(pi * v)) ** 0.65 + 0.006)
            h = r * (0.38 * v + 0.23 * sin(pi * v) - 0.12 * abs(s))
            t = 0.13 + v * 0.887
            return (x + r * (sin(a) * t + cos(a) * s), y + r * (cos(a) * t - sin(a) * s), z + h)

        p.grid(4, 6, lambda u, v: (petal(u, v), SECOND if style else PEARL, bone))
        for edge in (0, 1):
            line(p, lambda v: petal(edge, v), THREAD, bone, r * 0.027, 6, 4)
    spot(p, (x, y, z + r * 0.29), r * 0.32, THREAD, bone)
    spot(p, (x, y, z + r * 0.433), r * 0.228, STONE, bone)


def chain_drop(p, a, b, bone, n=6, rad=0.004):
    def path(t):
        return tuple(mix(i, j, t) for i, j in zip(a, b))

    line(p, path, THREAD, bone, rad * 0.35, n, 4)
    for i in range(n):
        t = i / n
        spot(
            p,
            path(t),
            rad * (0.65 + 0.5 * t),
            PEARL if i % 2 else THREAD,
            bone(t) if callable(bone) else bone,
        )
    spot(p, b, rad * 1.82, STONE, bone(1) if callable(bone) else bone, 1.76)


def seam(p, coords, bind, axis, amount, tone=THREAD, width=0.0024, n=32):
    # Follow a panel edge with the same arc length and control points.
    def uv(t):
        return (amount, t) if axis == 0 else (t, amount)

    line(p, lambda t: coords(*uv(t)), tone, lambda t: bind(*uv(t)), width, n, 4)


def tunic(p, k):
    def trunk_at(u, v):
        y, rx, rz, cz = BODY[round((1 - v) * (len(BODY) - 1))]
        a = tau * (u - 0.5)
        fold = 1 + 0.015 * sin(a * 15 + 6 * v) + 0.008 * cos(a * 19 + 9 * v)
        return rx * sin(a) * fold, y, cz + rz * cos(a) * fold

    def panel(u, v):
        q = trunk_at(u, v)
        return q, (SECOND if k in (0, 3) else SILK), trunk(q[1]), (u * 2 % 1 if u != 1 else 1, v * 0.89)

    p.grid(56, len(BODY) - 1, panel, flip=True)
    # High standing neck and a thin inner collar. Close the shoulder seam
    # above the clavicle, beneath the character's existing neck and head.
    for i, (top, radius) in enumerate(((1.923 if k in (0, 2, 3) else 1.889, 0.069), (1.875, 0.078))):

        def neck(u, v):
            a = u * tau
            return radius * sin(a), mix(top - 0.009 * cos(a), 1.833, v), -0.004 + radius * 0.982 * cos(a)

        def root(u, v):
            return chain(neck(u, v)[1], (1.838, "Chest"), (1.925, "Neck"))

        p.grid(30, 5, lambda u, v: (neck(u, v), LINING if i == 0 else SECOND, root(u, v)), True, True)
        seam(p, neck, root, 1, 0.0, THREAD, 0.0021, 30)
    for d, side in SIDES:
        # Bias-cut wrap. Both pieces follow the profile of the rib cage.
        def lap(u, v):
            tilt = 0.166 if k in (1, 4) else 0.201
            y = mix(1.856 if k not in (0, 3) else 1.828, 1.39, v)
            rx, rz, cz = bodice(y)
            x = d * (0.075 - tilt * v**1.35 + 0.044 * (u - 0.33) + 0.033 * sin(v * pi * 1.69))
            x = max(-0.985 * rx, min(0.985 * rx, x))
            z = cz + rz * sqrt(max(0.025, 1 - (x / rx) ** 2)) + 0.009 + 0.004 * d + 0.005 * sin(u * pi)
            return x, y, z

        def root(u, v):
            return trunk(lap(u, v)[1])

        if k not in (2, 3):
            p.grid(
                9,
                29,
                lambda u, v: (
                    lap(u, v),
                    LINING if d < 0 else SECOND,
                    root(u, v),
                    (0.32 + 0.38 * u, 0.25 + 0.739 * v),
                ),
                flip=d > 0,
            )
            for edge in (0, 1):
                seam(p, lap, root, 0, edge, THREAD, 0.00245, 29)
    # Broad obi over both layers. The second cord is angled across it.
    for i in range(2 if k in (2, 5) else 3):

        def ribbon(u, v):
            a = (u - 0.5) * tau
            top = [1.494, 1.421, 1.447][i]
            bottom = [1.354, 1.386, 1.382][i]
            y = mix(top, bottom, v) + sin(a + 0.14) * [0.012, 0.053, -0.071][i] + 0.009 * cos(3 * a)
            rx, rz, cz = bodice(y)
            return (rx + 0.016 + i * 0.009) * sin(a), y, cz + (rz + 0.02 + i * 0.009) * cos(a)

        def root(u, v):
            return trunk(ribbon(u, v)[1])

        p.grid(
            52,
            7,
            lambda u, v: (ribbon(u, v), [SECOND, LINING, SILK][i], root(u, v), (abs(2 * u - 1), v)),
            flip=True,
        )
        for edge in (0.0, 1.0):
            seam(p, ribbon, root, 1, edge, THREAD, 0.0032, 52)
    flower(p, (0, 1.418, 0.16), 0.067, "Hips", 8 if k in (2, 3) else 6, pi / 8, k in (0, 3, 4))
    for d, side in SIDES:

        def necklace(t):
            a = 0.15 + 1.198 * t
            return d * 0.188 * sin(a), 1.366 - 0.078 * sin(t * pi) + 0.025 * t, 0.183 * cos(a)

        line(p, necklace, THREAD, "Hips", 0.0024)
        for j in range(9):
            spot(p, necklace(j / 9), 0.0054, PEARL if j % 3 else STONE, "Hips")


def boots(p, k):
    for d, side in SIDES:

        def root(y):
            return chain(
                y,
                (0.092, "Foot" + side),
                (0.162, "Calf" + side),
                (0.556, "Calf" + side),
                (0.68, "Thigh" + side),
                (1.05, "Thigh" + side),
                (1.192, "Hips"),
            )

        # Tailored trousers, a pointed cuff and a turned-up shoe.
        rows = [
            (1.309, 0.081, 0.111, d * 0.073, -0.001),
            (1.161, 0.09, 0.108, d * 0.089, 0),
            (1.033, 0.086, 0.10, d * 0.098, 0.006),
            (0.836, 0.079, 0.092, d * 0.118, 0.024),
            (0.710, 0.067, 0.08, d * 0.12, 0.035),
            (0.638, 0.066, 0.077, d * 0.123, 0.032),
            (0.575, 0.067, 0.076, d * 0.128, 0.019),
            (0.491, 0.064, 0.071, d * 0.133, 0.009),
            (0.422, 0.058, 0.065, d * 0.136, 0),
        ]
        p.loft(samples(rows, 2), BINDING if k in (0, 3, 4) else SECOND, root, 20, 0.027)
        calf = [
            (0.079, 0.052, 0.056, d * 0.15, 0.002),
            (0.141, 0.049, 0.054, d * 0.15, -0.006),
            (0.204, 0.045, 0.054, d * 0.148, -0.009),
            (0.291, 0.055, 0.061, d * 0.143, -0.014),
            (0.415, 0.067, 0.075, d * 0.136, -0.006),
            (0.48, 0.068, 0.078, d * 0.133, 0.011),
            (0.536, 0.071, 0.082, d * 0.131, 0.016),
        ]
        p.loft(samples(calf, 3), SECOND if k != 2 else SILK, root, 20)
        for j in range(3):
            y = 0.504 + j * 0.015
            p.loft(
                [(y, 0.072, 0.086, d * 0.132, 0.016), (y + 0.008, 0.072, 0.085, d * 0.132, 0.016)],
                LINING if j == 1 else THREAD,
                root,
                20,
            )
        bone = "Foot" + side

        def foot(u, v):
            a = (u - 0.5) * tau
            x, y, z = curve(
                [
                    (0.034, 0.062, -0.076),
                    (0.057, 0.07, -0.022),
                    (0.049, 0.061, 0.026),
                    (0.058, 0.05, 0.096),
                    (0.051, 0.05, 0.158),
                    (0.018, 0.094, 0.208),
                ],
                v,
            )
            return d * 0.15 + x * sin(a), y + cos(a) * (0.039 + 0.012 * cos(pi * v)), z

        p.grid(20, 15, lambda u, v: (foot(u, v), SECOND, bone), flip=True)
        for j in [-1, 1]:
            line(p, lambda t: foot(0.5 + j * 0.168, t), THREAD, bone, 0.0024)
        spot(p, (d * 0.15, 0.109, 0.195), 0.012, STONE, bone)
        p.loft(
            [
                (0.008, 0.059, 0.139, d * 0.15, 0.06),
                (0.024, 0.061, 0.14, d * 0.15, 0.06),
                (0.043, 0.057, 0.127, d * 0.15, 0.055),
            ],
            SOLE,
            bone,
            25,
        )
        p.loft(
            [(0.023, 0.062, 0.14, d * 0.15, 0.06), (0.029, 0.061, 0.139, d * 0.15, 0.06)],
            THREAD,
            bone,
            25,
        )
        line(
            p,
            lambda t: (
                d * (0.13 + 0.019 * t),
                0.511 - t * 0.389,
                0.107 - 0.07 * t - 0.008 * sin(pi * t),
            ),
            THREAD,
            "Calf" + side,
            0.0033,
        )


def sleeves(p, k, *, free_wrist=False):
    for d, side in SIDES:
        cuff = [0, 0.076, 0.022, 0, 0.128, 0.061][k]
        rows = [
            (1.83, 0.026, 0.043, 0.157, -0.007),
            (1.813, 0.069, 0.084, 0.183, -0.009),
            (1.77, 0.082, 0.089, 0.203, -0.011),
            (1.711, 0.075, 0.08, 0.224, -0.01),
            (1.616, 0.066, 0.074, 0.245, -0.014),
            (1.506, 0.058, 0.066, 0.278, -0.018),
            (1.439, 0.063, 0.071, 0.293, -0.019),
            (1.332, 0.06, 0.073, 0.321, -0.014),
            (1.198, 0.049, 0.052, 0.352, 0.03),
            (1.103, 0.041, 0.044, 0.376, 0.058),
            (1.082, 0.038, 0.04, 0.378, 0.061),
        ]

        def sleeve(u, v, outer=False, pad=0):
            y, rx, rz, cx, cz = curve(rows, v)
            a = (u - 0.5) * tau
            spread = 0.5 - 0.5 * cos(a)
            fold = 1 + 0.032 * sin(8 * a + v * 11) + 0.018 * cos(13 * a - 13 * v)
            add = (0.018 + cuff * (0.32 * spread + 0.68) * v**2.64 if outer else 0) + pad
            x = d * cx + (rx + add) * sin(a) * fold
            z = cz + (rz + add) * cos(a) * fold
            y -= 0.022 * sin(pi * v) * spread
            if outer:
                y -= cuff * 2.05 * spread * v**3
                z -= cuff * 1.64 * v**3 * spread
                x += d * cuff * v**2 * 0.537 * spread
            return x, y, z

        def root(u, v):
            return arm_bind(curve(rows, v)[0], side)

        p.grid(
            30,
            30,
            lambda u, v: (sleeve(u, v), SECOND if k in [1, 4] else SILK, root(u, v), (u, v)),
            flip=True,
        )
        for j in range(2):
            band = 0.71 + 0.188 * j

            def brace(u, v):
                return sleeve(u, band + 0.083 * v, False, 0.006)

            def join(u, v):
                return root(u, band + 0.083 * v)

            p.grid(
                30,
                3,
                lambda u, v: (brace(u, v), BINDING if k in (0, 3) else LINING, join(u, v)),
                flip=True,
            )
            for end in [0, 1]:
                seam(p, brace, join, 1, end, THREAD, 0.0026, 30)
        if k in [0, 3]:
            for j in range(5):
                line(
                    p,
                    lambda t: sleeve(
                        0.5 + 0.222 * d * sin(t * pi), 0.72 + j * 0.04 + 0.113 * t, False, 0.008
                    ),
                    LINING if j % 2 else THREAD,
                    "Forearm" + side,
                    0.003,
                    13,
                )
        end = [0.42, 0.898, 0.94, 0.314, 0.96, 0.786][k] - (0.072 * d if k == 3 else 0)

        # A raised, palm-out gesture needs a little more clearance than the
        # resting costumes. Preserve the bell flare at the trailing edge.
        if free_wrist and d > 0 and k in (1, 4):
            end = min(end, 0.79 if k == 4 else 0.81)
            cuff *= 0.846

        def outer(u, v):
            return sleeve(u, v * end, True)

        def hem(u, v):
            return root(u, v * end)

        p.grid(
            34,
            26,
            lambda u, v: (
                outer(u, v),
                SECOND if k == 3 else LINING if k in (0, 1, 5) else SILK,
                hem(u, v),
                (u, v),
            ),
            flip=True,
        )
        for pos in (1.0, 0.938):
            seam(p, outer, hem, 1, pos, THREAD, 0.0031, 34)

        # Cuff lining folds inwards to avoid paper-thin silhouettes.
        def lining(u, v):
            return tuple(mix(a, b, 0.41 * v) for a, b in zip(outer(u, 1.0), sleeve(u, end - 0.05)))

        p.grid(34, 3, lambda u, v: (lining(u, v), SECOND, hem(u, 1.0)))
        if k == 2:
            for j in range(20):
                a = j / 20
                q = outer(a, 0.964)
                r = 0.024 + 0.0072 * sin(j * 1.043)
                spot(p, q, r, PEARL, hem(a, 0.964), 1.47)


def hem_bind(side, u, t):
    # Blend front panels into the apron, sides into the coat and back into
    # the common spine of the train. Adjacent panels agree at both seams.
    stops = (0, 0.186, 0.46, 0.756, 1.03)
    front = clamp((0.28 - u) / 0.228)
    back = clamp((u - 0.55) / 0.391)

    def arc(root):
        names = ["Hips"] + [root.replace("*", str(j)) for j in range(1, 5)]
        return chain(t, *zip(stops, names))

    a = arc("Hem*" + side)
    b = arc("Train*") if back else arc("Apron*")

    def shorten(name):
        return name.replace("Train4", "Train3").replace("Apron4", "Apron3").replace("Hem4", "Hem3")

    result = {}
    for group, amount in [(a, 1 - front - back), (b, front + back)]:
        if amount <= 0.0001:
            continue
        for key, weight in ({group: 1.0} if isinstance(group, str) else group).items():
            name = shorten(key)
            result[name] = result.get(name, 0.0) + weight * amount
    total = sum(result.values())
    return {k: a / total for k, a in result.items()}


def skirts(p, k):
    # Layers differ in cut as well as in length: petal godets, lacquer
    # pleats, short coat panels, a snow mantle and a scalloped evening train.
    for d, side in SIDES:
        for layer in range([2, 3, 2, 2, 3, 3, 3, 3, 3, 2, 2, 3][k]):

            def length(u):
                if k == 8:  # scallops of a flower opening into a long rear train
                    petal = sin(pi * (4 - layer * 0.5) * u) ** 2
                    return (
                        [1.022, 0.747, 0.385][layer]
                        + (0.163 + layer * 0.092) * u
                        + [0.063, 0.132, 0.156][layer] * petal
                    )
                if k == 9:  # overlapping crane feathers and a short cross-front
                    return (
                        [0.541, 0.36][layer]
                        + (0.681 - layer * 0.092) * u**1.24
                        + 0.049 * cos(8 * pi * u)
                        + d * 0.057 * (1.0 - u)
                    )
                if k == 10:  # angular, asymmetric battle coat
                    serration = abs((4.0 * u % 1.0) * 2.0 - 1.0)
                    return (
                        [0.545, 0.287][layer]
                        + [0.544, 0.404][layer] * u
                        + 0.149 * serration
                        + d * 0.103 * sin(pi * u)
                    )
                if k == 11:  # a long ivory court robe, wide contrast lapels
                    return (
                        [1.232, 0.967, 0.452][layer]
                        + [0.038, 0.21, 0.544][layer] * u
                        + 0.038 * cos(6 * pi * u)
                        + 0.019 * d * sin(tau * u)
                    )
                if k == 6:
                    return (
                        [0.604, 0.522, 0.333][layer]
                        + [0.381, 0.207, 0.134][layer] * u**2
                        + 0.051 * cos((4 + layer) * tau * u)
                        + d * 0.04 * sin(pi * u)
                    )
                if k == 7:
                    return (
                        [1.248, 1.013, 0.703][layer]
                        + [0.046, 0.201, 0.437][layer] * u
                        + 0.071 * sin(2 * tau * u + d * layer)
                        + 0.039 * cos(pi * 7 * u)
                    )
                if k == 0:
                    return (
                        0.43 + 0.72 * u + 0.077 * d * cos(4 * pi * u)
                        if layer == 0
                        else 0.392 + 0.421 * u + 0.111 * sin(pi * u * 2) + 0.054 * d
                    )
                if k == 1:
                    return (
                        [1.20, 0.945, 0.524][layer]
                        + (0.09 + 0.053 * layer) * cos(6 * pi * u)
                        + 0.031 * d * sin(2 * tau * u)
                        - 0.126 * (1 - u) ** 3
                    )
                if k == 2:
                    return (
                        1.039 + 0.192 * sin(1.57 * u)
                        if layer == 0
                        else 0.816 + 0.43 * u + 0.034 * cos(4 * pi * u)
                    )
                if k == 3:
                    return (
                        0.368 + 0.542 * u + 0.094 * d * (1 - u)
                        if layer == 0
                        else 0.265 + 0.31 * u + 0.09 * abs(2 * (u * 5 % 1) - 1)
                    )
                if k == 4:
                    return (
                        [1.168, 0.985, 0.671][layer]
                        + [0.126, 0.27, 0.385][layer] * u
                        + 0.035 * cos(5 * tau * u)
                    )
                return (
                    [1.091, 0.836, 0.482][layer]
                    + 0.151 * u
                    + 0.108 * sin(tau * (2 * u + 0.213 * d))
                    + 0.041 * sin(5 * pi * u)
                )

            def cut(u, v):
                t = length(u) * v / 1.30
                split = [
                    0.89,
                    0.31,
                    0.403,
                    1.104,
                    0.216,
                    0.435,
                    0.152,
                    0.21,
                    0.338,
                    0.864,
                    1.037,
                    0.249,
                ][k] * v**1.821 + layer * 0.176 * v
                a = split + u * (pi + 0.008 - split)
                if k in (0, 2, 3, 5):
                    a += 0.074 * d * (1 - u) ** 2 * v
                wave = sin(13 * a + v * 3.1) + 0.38 * sin(17 * a - v * 4.19) + 0.147 * cos(a * 31 + t)
                allowance = 0.008 * layer + layer * (0.026 + 0.027 * layer) * v
                folds = 1.0 + (0.018 + 0.052 * v) * wave
                flare = [
                    0.172,
                    0.238,
                    0.172,
                    0.121,
                    0.289,
                    0.244,
                    0.187,
                    0.34,
                    0.265,
                    0.133,
                    0.168,
                    0.232,
                ][k]
                x = (0.134 + 0.079 * clamp(5.81 * t) + flare * t**1.751 + allowance) * folds
                z = (
                    0.112 + 0.057 * clamp(6 * t) + (0.177 + flare * 0.31) * t**1.601 + allowance
                ) * folds
                y = 1.414 - length(u) * v + 0.016 * wave * v
                return (
                    d * x * sin(a),
                    y,
                    z * cos(a) - (0.194 + 0.045 * layer) * t * t + 0.139 * (1 - u) ** 4 * v,
                )

            def bind(u, v):
                return hem_bind(side, u, length(u) * v / 1.30)

            cloth = [
                [SILK, SECOND],
                [LINING, SILK, SECOND],
                [SECOND, SILK],
                [BINDING, SILK],
                [LINING, SILK, SECOND],
                [SILK, LINING, SECOND],
                [BINDING, LINING, SILK],
                [SECOND, SILK, SECOND],
                [SECOND, SILK, LINING],
                [SECOND, SILK],
                [LINING, SILK],
                [LINING, SILK, SECOND],
            ][k][layer]
            p.grid(60, 27, lambda u, v: (cut(u, v), cloth, bind(u, v), (u, v)), flip=d > 0)
            for i in [0, 1]:
                seam(p, cut, bind, i, 0.0 if i == 0 else 1.0, THREAD, 0.0028, 60 if i else 27)

            # Long, contrasting facings continue down both sides of the split.
            def bound(u, v):
                x, y, z = cut(0.077 * u, v)
                return x * 1.027, y - 0.003, z + 0.0063

            def anchors(u, v):
                return bind(0.077 * u, v)

            p.grid(
                5,
                27,
                lambda u, v: (
                    bound(u, v),
                    SECOND if layer == 0 else LINING,
                    anchors(u, v),
                    (0.44 + u * 0.145, v),
                ),
                flip=d > 0,
            )
            seam(p, bound, anchors, 0, 1.0, THREAD, 0.0022, 27)
        if k in [1, 3, 4, 5, 7, 8, 9, 10, 11]:

            def apron(u, v):
                width = [0, 0.154, 0, 0.126, 0.198, 0.169, 0, 0.231, 0.166, 0.132, 0.153, 0.226][k] * (
                    0.9 + 0.46 * v
                )
                base = d * (0.042 + 0.141 * v**1.625)
                end = [0, 1.136, 0, 0.569, 0.98, 0.86, 0, 1.153, 0.784, 0.766, 0.69, 1.08][k]
                return (
                    base + width * (u - 0.5),
                    1.378 - v * (end + 0.138 * d * (u - 0.5) - 0.076 * cos(tau * u)),
                    0.16 + 0.055 * clamp(v * 4) + 0.063 * v + 0.032 * sin(u * pi) - 0.064 * v**2,
                )

            def pin(u, v):
                return chain(v, (0, "Hips"), (0.18, "Apron1"), (0.582, "Apron2"), (0.968, "Apron3"))

            p.grid(
                14,
                22,
                lambda u, v: (apron(u, v), SECOND if k in (3, 8, 10) else SILK, pin(u, v), (u, v)),
                flip=True,
            )
            for edge in [0, 1]:
                seam(p, apron, pin, 0, edge, THREAD, 0.00266, 22)
            seam(p, apron, pin, 1, 1, THREAD, 0.0031, 14)


def shoulders(p, k):
    # A scalloped cloud collar on the chest. Sleeves and pauldron ends
    # follow the upper arms, the centre of the lapel follows the sternum.
    for layer in range(1 if k in [0, 2, 3, 5] else 2):

        def drape(u, v):
            a = (u - 0.5) * tau
            size = [0.178, 0.269, 0.183, 0.198, 0.273, 0.238][k]
            end = (
                size
                * (1 - 0.26 * layer)
                * (0.891 + 0.108 * cos(a * [4, 9, 5, 6, 12, 7][k]) + 0.077 * cos(2 * a))
            )
            t = clamp(v * 2.0)
            z = 0.003 + cos(a) * (0.076 + 0.112 * sin(v * 1.68) + 0.014 * layer)
            x = sin(a) * (0.083 + 0.217 * sin(v * 1.61) + 0.021 * layer)
            if k in (0, 3):
                x += d0 * 0.056 * v * v * sin(a)
            y = 1.904 - end * v + 0.029 * t * abs(sin(a)) - 0.01 * sin(pi * v)
            if k in (0, 5):
                # Draw the shoulder pieces back over the arm so that the
                # crossing lapels still show under the clasp in front.
                opening = clamp((cos(a) - 0.26) / 0.74) ** 2
                y += end * v * opening * (0.63 if k == 0 else 0.81)
                z -= opening * (z - 0.077) * (0.687 if k == 0 else 0.767)
                y -= 0.023 if k == 5 else 0.006
            if k == 3:
                y += 0.064 * v * abs(sin(a * 2.0)) - 0.048 * v * cos(a)
            return x, y, z

        d0 = -1 if k == 0 else 1

        def pin(u, v):
            q = drape(u, v)
            side = "R" if q[0] < 0 else "L"
            return chain(abs(q[0]), (0.139, "Chest"), (0.217, "Shoulder" + side), (0.349, "Arm" + side))

        shade = [SECOND, LINING, SILK, SECOND, SECOND, LINING][k] if not layer else SILK
        p.grid(72, 14, lambda u, v: (drape(u, v), shade, pin(u, v), (abs(2 * u - 1), v)), flip=True)
        seam(p, drape, pin, 1, 1.0, THREAD, 0.00342, 72)
        seam(p, drape, pin, 1, 0.849, PEARL, 0.00176, 72)
        if k in [1, 4, 5]:
            for j in range(24):
                u = j / 24
                x, y, z = drape(u, 1.0)
                spot(
                    p,
                    (x, y - 0.006, z),
                    0.0069 if j % 2 else 0.01,
                    STONE if j % 2 else PEARL,
                    pin(u, 1.0),
                    1.455,
                )
    # Clasps lie just outside the surface. The pearl strands follow
    # the original chest bone, keeping them clear during a full twist.
    if k in [0, 1, 3, 4, 5]:
        u = [0.478, 0.5, 0.5, 0.5, 0.5, 0.5][k]
        x, y, z = drape(u, 0.641 if k in (0, 1, 4) else 0.777)
        z += 0.012
        if k in [0, 1, 4]:
            flower(p, (x, y, z), (0.027 if k == 0 else 0.041), "Chest", 5 if k == 1 else 8, 0.01, k == 4)
        if k in (3, 5):
            for d in (-1, 1):

                def arc(t):
                    return (
                        d * t * 0.089,
                        y + 0.051 * t * t - 0.009 * sin(pi * t),
                        z + 0.009 - 0.037 * t * t,
                    )

                line(p, arc, THREAD, "Chest", 0.0031, 23)
                for n in [1, 3, 5, 7]:
                    spot(p, arc(n / 8), 0.0048, PEARL, "Chest")
            spot(p, (0, y, z + 0.01), 0.021, THREAD, "Chest", 1.587)
            spot(p, (0, y, z + 0.026), 0.015, STONE, "Chest", 1.673)
        if k in [1, 4]:
            chain_drop(p, (x, y - 0.017, z + 0.019), (x, y - 0.085, z + 0.061), "Chest", 7, 0.0039)
    if k == 2:
        # Several scales of tufts give the edge a broken fur silhouette,
        # with a quiet interior surface below the collar to fill small gaps.
        for j in range(52):
            u = j / 52
            a = (u - 0.5) * tau
            q = drape(u, 0.717)
            r = 0.048 + 0.008 * sin(j * 12.04)
            spot(p, q, r, PEARL, pin(u, 0.717), 1.26)
            for b in range(4):
                t = 0.52 + 0.36 * sin(j * 13 + b * 1.54)
                x, y, z = drape(u, t)
                dx, dz = sin(a), cos(a)
                dist = 0.043 + 0.041 * (sin(b * 1.06 + j * 1.7) + 1) * 0.5
                p.strand(
                    [
                        (x, y, z, 0.026),
                        (x + 0.04 * dx, y - 0.024, z + 0.043 * dz, 0.019),
                        (
                            x + dx * dist + 0.017 * dz,
                            y - 0.084 + sin(j * 1.64 + b) * 0.019,
                            z + dz * dist,
                            0.0002,
                        ),
                    ],
                    PEARL if b else SILK,
                    pin(u, t),
                    6,
                    2,
                    0.717,
                )
        flower(p, (-0.133, 1.802, 0.211), 0.046, "Chest", 6, pi / 6, True)
        chain_drop(p, (-0.133, 1.782, 0.209), (-0.123, 1.68, 0.179), "Chest", 8, 0.0048)
    if k == 3:
        # Copper-edged lamellae with a longer off-hand guard.
        for d, side in SIDES:
            for j in range(2 if d < 0 else 4):

                def piece(u, v):
                    a = (u - 0.5) * pi * 1.547
                    x = 0.221 + j * 0.009 + (0.085 + 0.031 * v) * cos(a) + 0.007 * j
                    y = (
                        1.802
                        - 0.11 * v
                        - 0.042 * j
                        + 0.029 * sin(a) ** 2
                        - 0.054 * v * (1 - abs(2 * u - 1))
                    )
                    return d * x, y, 0.01 + 0.117 * sin(a)

                def lock(u, v):
                    return arm_bind(piece(u, v)[1], side)

                p.grid(
                    22,
                    6,
                    lambda u, v: (
                        piece(u, v),
                        SECOND if j % 2 else BINDING,
                        lock(u, v),
                        (u, 0.47 + 0.523 * v),
                    ),
                    flip=d < 0,
                )
                seam(p, piece, lock, 1, 1.0, THREAD, 0.0036, 22)
                seam(p, piece, lock, 1, 0.79, STONE, 0.00177, 22)
    if k in [2, 4]:
        # Close cape over the back with a shared articulated train.
        for d, side in SIDES:

            def coords(u, v):
                a = 0.926 + u * 2.239 + 0.469 * v * (1 - u)
                wave = sin(8 * a + 2 * v) + 0.72 * cos(19 * a - 4 * v)
                end = (
                    (1.52 if k == 2 else 1.63)
                    - (0.516 if k == 2 else 0.284) * (1 - u) ** 3
                    + 0.057 * cos(u * pi * 3)
                )
                rx = 0.289 + 0.211 * v**1.341 + 0.024 * v * wave
                rz = 0.142 + 0.478 * v**1.34 + 0.023 * v * wave
                return d * rx * sin(a), 1.796 - v * end, -0.064 + rz * cos(a) - 0.058 * v - 0.133 * v * v

            def shoulder(u, v):
                if v < 0.225:
                    return chain(v, (0, "Chest"), (0.14, "Spine"), (0.225, "Hips"))
                return hem_bind(side, 0.54 + 0.46 * u, (v - 0.225) / 0.775)

            p.grid(44, 31, lambda u, v: (coords(u, v), SILK, shoulder(u, v), (u, v)), flip=d > 0)
            for edge in [0.0, 0.059]:
                seam(p, coords, shoulder, 0, edge, THREAD, 0.004 if edge == 0 else 0.00237, 31)
            seam(p, coords, shoulder, 1, 1.0, PEARL if k == 2 else THREAD, 0.00491, 44)
    for d, side in SIDES:
        if k in (0, 3):
            # A single long crossing scarf, tied on the opposite shoulder.
            if d < 0:
                continue
            for j in range(2):

                def cloth(u, v):
                    a = u - 0.5
                    x = (
                        -0.117
                        + v * (0.379 + 0.256 * j)
                        + a * (0.147 - 0.089 * v)
                        + 0.057 * sin(v * 8.11 + j)
                    )
                    y = 1.86 - v * (1.223 - 0.32 * j) + a * 0.083 + 0.172 * sin(v * 5.77)
                    z = -0.109 - 0.964 * v - 0.058 * sin(8 * v) - a * 0.126
                    return x, y, z

                def tie(u, v):
                    return chain(
                        v, (0.074, "Chest"), (0.292, "Sash1L"), (0.526, "Sash2L"), (0.81, "Sash3L")
                    )

                p.grid(
                    10,
                    27,
                    lambda u, v: (cloth(u, v), SECOND if j else SILK, tie(u, v), (u, v)),
                    flip=True,
                )
                for edge in (0, 1):
                    seam(p, cloth, tie, 0, edge, THREAD, 0.00231, 27)
        else:
            for j in range(2 if k in [1, 5] else 1):

                def pin(u, v):
                    return chain(
                        v,
                        (0, "Hips"),
                        (0.301, "Sash1" + side),
                        (0.623, "Sash2" + side),
                        (0.961, "Sash3" + side),
                    )

                def sash(u, v):
                    w = (0.112 + 0.036 * j) * (0.733 + 0.417 * v) * (1.55 if k == 5 else 1.0)
                    x = (
                        0.164
                        + 0.397 * v
                        + 0.097 * sin(tau * v + j * 2.89 + d * 0.43)
                        - (u - 0.5) * w * cos(v * 5.73)
                    )
                    y = (
                        1.383
                        - v * (1.16 - 0.317 * j)
                        - 0.163 * sin(v * 5.21 + d * 0.261)
                        + 0.097 * (u - 0.5) * sin(v * 7.0)
                        + 0.041 * v * d
                    )
                    z = -0.056 - 0.727 * v * v - 0.264 * v - (u - 0.5) * w * sin(v * 5.73)
                    return d * x, y, z

                p.grid(
                    11,
                    36,
                    lambda u, v: (sash(u, v), LINING if j == 0 else SILK, pin(u, v), (u, v)),
                    flip=d > 0,
                )
                for edge in [0, 1]:
                    seam(p, sash, pin, 0, edge, THREAD, 0.0023, 36)
                spot(p, sash(0.5, 1.0), 0.022, STONE, pin(0.5, 1.0), 1.42)
        if k == 5:
            # Floating pibo hangs in two generous arcs, swept behind the arms.
            def scarf(u, v):
                x, y, z = curve(
                    [
                        (0.108, 1.852, -0.09),
                        (0.336, 1.713, -0.086),
                        (0.466, 1.414, -0.025),
                        (0.494, 1.092, -0.088),
                        (0.727, 0.831, -0.326),
                        (0.812, 0.984, -0.602),
                        (0.811, 1.125, -0.78),
                        (0.708, 1.09, -0.934),
                        (0.667, 0.788, -1.091),
                        (0.774, 0.395, -1.172),
                    ],
                    v,
                )
                ribbon = (u - 0.5) * (0.141 + 0.067 * v) * sin(0.38 + pi * v * 0.671)
                return (
                    d * (x + ribbon * cos(v * 7.6)),
                    y + 0.109 * (u - 0.5) * sin(v * 9.0),
                    z + ribbon * sin(v * 7.6),
                )

            def knot(u, v):
                return chain(
                    v,
                    (0.0, "Chest"),
                    (0.256, "Arm" + side),
                    (0.48, "Sash1" + side),
                    (0.68, "Sash2" + side),
                    (0.891, "Sash3" + side),
                )

            p.grid(12, 43, lambda u, v: (scarf(u, v), LINING, knot(u, v), (u, v)), flip=d > 0)
            for edge in (0, 1):
                seam(p, scarf, knot, 0, edge, THREAD, 0.0031, 43)


def headpiece(p, k):
    bone = "Head"
    for d, side in SIDES:
        start = (d * 0.114, 2.036, 0.052)
        middle = (d * 0.119, 1.999, 0.057)
        chain_drop(p, start, middle, "Pendant" + side, 3, 0.0037)
        spot(p, (d * 0.121, 1.966, 0.057), 0.0084, PEARL, "Pendant" + side, 2.21)
    if k == 0:
        # A bamboo travelling hat with an open back for the tied hair.
        def straw(u, v):
            a = (u - 0.5) * 5.47
            r = 0.051 + 0.342 * v
            return (
                r * sin(a),
                2.474 - 0.257 * v + 0.043 * cos(a) * v + 0.009 * v**6 - 0.009 * sin(3 * a),
                r * cos(a) - 0.024,
            )

        def root(u, v):
            return bone

        p.grid(82, 11, lambda u, v: (straw(u, v), SECOND, bone, (u, v)), flip=True)
        for edge in [0, 1]:
            seam(p, straw, root, 0, edge, THREAD, 0.0031, 12)
        for f in [0.0, 0.073, 0.28, 0.82, 0.962, 1.0]:
            seam(p, straw, root, 1, f, THREAD, 0.0031, 82)
        for j in range(41):
            seam(p, straw, root, 0, j / 41, SILK if j % 4 else THREAD, 0.002, 12)
        p.bead((0, 2.469, -0.024), (0.061, 0.022, 0.061), SILK, bone, 18, 5)
        spot(p, (0, 2.499, -0.024), 0.018, STONE, bone)
        for i in range(8):
            u = 0.071 + i * 0.122
            start = straw(u, 1.0)
            length = 0.094 if i in (3, 4) else 0.188 + 0.034 * cos(5 * i)
            end = (start[0] * 1.011, start[1] - length, start[2] - 0.012)
            chain_drop(p, start, end, bone, 8, 0.0047)
    else:

        def crest(t):
            a = (t - 0.5) * pi * 1.126
            return 0.136 * sin(a), 2.26 + 0.043 * cos(a), 0.151 * cos(a) - 0.021

        line(p, crest, THREAD, bone, 0.0096, 31, 7)
        for i in range(17):
            x, y, z = crest(i / 16)
            spot(p, (x, y + 0.009, z), 0.008, PEARL, bone)
        for d, side in SIDES:
            x = d * 0.118
            start = (x, 2.245, 0.059)
            if k != 3:
                for j in range(3):
                    t = (x + d * j * 0.026, 2.252 - j * 0.005, 0.061 - 0.014 * j)
                    chain_drop(p, t, (t[0] + d * 0.013, t[1] - 0.119 - j * 0.043, t[2]), bone, 7, 0.0037)

            # Two trailing silk ribbons share the existing articulated links.
            def ribbon(u, v):
                a = (u - 0.5) * (0.024 + 0.034 * v) * (1.38 if k in (4, 11) else 0.924)
                return (
                    d * (0.114 + 0.184 * v + 0.047 * sin(v * 9.11) + a),
                    2.296 - v * (1.365 + 0.169 * d) - a * 0.693,
                    -0.138 - 0.97 * v + 0.121 * sin(v * pi * 1.519) + a * 0.43,
                )

            def pin(u, v):
                return chain(
                    v,
                    (0, bone),
                    (0.148, "Ribbon1" + side),
                    (0.457, "Ribbon2" + side),
                    (0.696, "Ribbon3" + side),
                    (0.965, "Ribbon4" + side),
                )

            p.grid(
                6,
                33,
                lambda u, v: (
                    ribbon(u, v),
                    LINING if k == 11 else SILK if k != 3 else SECOND,
                    pin(u, v),
                    (u, v),
                ),
                flip=d > 0,
            )
            seam(p, ribbon, pin, 0, 1.0, THREAD, 0.00171, 33)
    if k == 1:
        for d, side in SIDES:
            at = d * 0.128
            flower(p, (at, 2.258, 0.078), 0.064 if d == 1 else 0.043, bone, 6, 0.213, d > 0)
            flower(p, (at * 0.766, 2.331, 0.054), 0.041, bone, 5, 0.353, d < 0)
            flower(p, (at * 1.323, 2.299, -0.034), 0.034, bone, 5)
    if k in [2, 3, 4]:
        count = 9 if k == 4 else 5
        for j in range(count):
            frac = j / (count - 1)
            x, y, z = crest(0.164 + frac * 0.672)
            dx = frac - 0.5
            length = [0, 0, 0.148, 0.123, 0.193, 0][k] * (1 - 0.78 * abs(dx) + 0.297 * cos(j * pi))
            if k == 3:
                length *= 0.658

            def jewel(u, t):
                a = u - 0.5
                width = (0.038 if k != 3 else 0.029) * (0.026 + 1.0 - abs(t * 2 - 1))
                return (
                    x + a * width + 0.136 * dx * t,
                    y + length * t,
                    z - 0.026 * t + 0.021 * sin(t * pi) * (1 - abs(a * 2)),
                )

            def root(u, v):
                return bone

            p.grid(
                5, 12, lambda u, v: (jewel(u, v), STONE if k == 2 else SECOND if k == 3 else SILK, bone)
            )
            for edge in [0, 1]:
                seam(p, jewel, root, 0, edge, THREAD, 0.00317, 12)
            spot(p, jewel(0.5, 1), 0.0087, PEARL, bone)
            if k == 4:
                flower(p, jewel(0.5, 0.48), 0.022, bone, 5, frac * pi, True)
        flower(p, (0, 2.309, 0.142), 0.039, bone, 6 if k != 3 else 4, 0, k != 2)
    if k == 5:

        def arc(u, v):
            a = 1.04 + v * 4.202
            r = 0.073 + 0.031 * (u - 0.5) * (0.106 + sin(pi * v))
            return -0.114 + r * sin(a), 2.299 + r * cos(a), 0.072 + 0.009 * cos(u * pi)

        p.grid(9, 37, lambda u, v: (arc(u, v), PEARL, bone))
        for edge in [0, 1]:
            seam(p, arc, lambda u, v: bone, 0, edge, THREAD, 0.0032, 37)
        flower(p, (-0.119, 2.261, 0.091), 0.043, bone, 5, 0.14)
        flower(p, (0.117, 2.279, 0.082), 0.037, bone, 7, 0.43, True)
        for i in range(6):
            t = i / 5
            spot(p, (-0.209 + t * 0.134, 2.291 + 0.125 * t, 0.022), 0.004 + 0.005 * t, STONE, bone)
    if k in [1, 2, 4, 5]:
        # Double chain and a tiny gem at the hairline, clear of the eyes.
        for d, side in SIDES:

            def path(t):
                return d * 0.123 * t, 2.27 - 0.017 * sin(t * pi) + 0.005 * t, 0.161 - 0.073 * t * t

            line(p, path, THREAD, bone, 0.0022, 22)
            for i in range(8):
                spot(p, path(i / 8), 0.004, PEARL, bone)
        spot(p, (0, 2.251, 0.172), 0.0076, STONE, bone, 1.87)


def lantern_brooch(p, at, size, bone):
    """A ribbed silk lamp with two brass caps and a bunch of red tassels."""
    x, y, z = at

    def shape(u, v):
        a = tau * u
        w = (0.41 + 0.59 * sin(v * pi) ** 0.72) * size * (1 + 0.046 * sin(a * 8))
        return x + w * cos(a), y + size * (1.0 - 2.0 * v), z + w * sin(a)

    p.grid(32, 10, lambda u, v: (shape(u, v), STONE, bone))
    for j in range(8):
        line(p, lambda v: shape(j / 8, v), THREAD, bone, 0.05 * size, 9, 4)
    for sign in [-1, 1]:
        p.bead((x, y + sign * size, z), (0.534 * size, 0.166 * size, 0.534 * size), THREAD, bone, 10, 4)
    for j in range(-2, 3):

        def tassel(t):
            return (
                x + size * (0.092 + 0.081 * t) * j,
                y - size * (1.056 + t * (1.51 - 0.154 * abs(j))),
                z + 0.111 * size * sin(pi * t + j),
            )

        line(p, tassel, SILK if j % 2 else SECOND, bone, 0.085 * size, 6, 5)
    spot(p, (x, y - size * 1.293, z), size * 0.227, PEARL, bone)


def constellation(p, at, r, bone, spin):
    x, y, z = at

    def point(i):
        angle = i * pi / 4 + spin
        size = r * (1 if i % 2 == 0 else 0.336)
        return (x + sin(angle) * size, y + cos(angle) * size * 1.382, z)

    def sliver(u, v):
        a = point(i)
        b = point(i + 1)
        return (mix(x, mix(a[0], b[0], u), v), mix(y, mix(a[1], b[1], u), v), z + 0.52 * r * (1.0 - v))

    for i in range(8):
        p.grid(2, 2, lambda u, v: (sliver(u, 0.051 + 0.949 * v), THREAD if i % 2 else PEARL, bone))
    spot(p, (x, y, z + r * 0.512), r * 0.308, STONE, bone, 1.13)


def festival_set(comb, trim, k):
    bone = "Head"
    for d, side in SIDES:
        if k == 6:
            flower(comb, (d * 0.131, 2.282, 0.071), 0.062, bone, 5, 0.17, True)
            flower(comb, (d * 0.167, 2.251, 0.052), 0.041, bone, 6, 0.58, False)
            # The silk lanterns hang clear of the jaw on two articulated earrings.
            path = lambda t: (d * (0.154 + 0.048 * t), 2.263 - 0.105 * t, 0.056 + 0.012 * t)
            line(comb, path, THREAD, bone, 0.0024, 11)
            for n in [1, 3, 5, 7]:
                spot(comb, path(n / 9), 0.006, PEARL, bone)
            lantern_brooch(comb, (d * 0.202, 2.13, 0.068), 0.032, bone)
            for n in range(2):

                def pin(t):
                    return (
                        d * (0.104 + (0.139 - 0.051 * n) * t),
                        2.279 + (0.049 + 0.063 * n) * t + 0.01 * sin(t * pi),
                        0.009 - 0.081 * t,
                    )

                line(comb, pin, THREAD, bone, 0.0041, 10)
                flower(comb, pin(1), 0.028 if n else 0.022, bone, 6, 0.195, n == 0)

            # Scalloped over-collar and pearl fastenings. The short jacket
            # follows the sternum; the hanging charms follow the waist.
            def collar(u, v):
                a = pi * u
                depth = 0.158 + 0.028 * cos(a * 8.0) + 0.031 * cos(3 * a)
                return (
                    d * sin(a) * (0.124 + 0.174 * sin(1.6 * v)),
                    1.892 - depth * v + 0.025 * sin(a),
                    0.004 + cos(a) * (0.101 + 0.095 * sin(1.79 * v)),
                )

            def tie(u, v):
                return chain(
                    abs(collar(u, v)[0]),
                    (0.14, "Chest"),
                    (0.215, "Shoulder" + side),
                    (0.344, "Arm" + side),
                )

            trim.grid(48, 10, lambda u, v: (collar(u, v), SILK, tie(u, v), (u, v)), flip=d < 0)
            for edge in [0.89, 1.0]:
                seam(
                    trim,
                    collar,
                    tie,
                    1,
                    edge,
                    THREAD if edge < 0.96 else PEARL,
                    0.0033 if edge < 0.96 else 0.0067,
                    48,
                )
            for j in range(14):
                t = j / 14
                spot(trim, collar(t, 1.0), 0.008, PEARL, tie(t, 1.0))
            line(
                trim,
                lambda t: (d * (0.169 + 0.087 * t), 1.372 - 0.091 * t, 0.158 - 0.032 * t),
                THREAD,
                "Hips",
                0.0038,
            )
            lantern_brooch(trim, (d * 0.256, 1.246, 0.126), 0.042, "Hips")
            flower(trim, (d * 0.105, 1.395, 0.173), 0.042, "Hips", 5, d * 0.521)
        else:
            # Narrow flexible sash, cut on a curve so the lower stars
            # continue to move with the sides of the skirt while running.
            def drape(u, v):
                t = (u - 0.5) * (0.047 + 0.117 * sin(pi * v) ** 1.56 + 0.022 * v)
                return (
                    d * (0.168 + 0.509 * sin(1.218 * v) + t + 0.081 * sin(8 * v)),
                    1.395 - 1.258 * v + t * 0.81,
                    -0.068 - 0.252 * v + 0.096 * sin(11 * v) + t * 0.367,
                )

            def anchor(u, v):
                return hem_bind(side, 0.44, v)

            trim.grid(9, 40, lambda u, v: (drape(u, v), LINING, anchor(u, v), (u, v)), flip=d < 0)
            for edge in [0, 1]:
                seam(trim, drape, anchor, 0, edge, THREAD, 0.0032, 40)
            for j in range(7):
                v = 0.343 + 0.104 * j
                constellation(trim, drape(0.5, v), 0.021 if j % 2 else 0.032, anchor(0.5, v), 0.24 * j)
            # Arcing chains behind the temples.
            for j in range(2):

                def arc(t):
                    return (
                        d * (0.046 + 0.18 * t),
                        2.303 + 0.085 * t - (0.081 - 0.032 * j) * sin(pi * t),
                        0.092 - 0.123 * t - 0.017 * j,
                    )

                line(comb, arc, THREAD, bone, 0.0026)
                for m in range(13):
                    spot(comb, arc(m / 12), 0.005 if m % 3 else 0.007, PEARL if m % 2 else STONE, bone)
            constellation(comb, (d * 0.216, 2.38, -0.028), 0.037, bone, 0.119 * d)
            chain_drop(comb, (d * 0.215, 2.37, -0.028), (d * 0.212, 2.158, -0.028), bone, 12, 0.0041)
            constellation(comb, (d * 0.212, 2.163, -0.024), 0.027, bone, 0.241 * d)
    if k == 6:
        flower(trim, (0, 1.764, 0.211), 0.037, "Chest", 5, 0.42)
        # Two small chased gold hare silhouettes flanking the centre jewel.
        for d in [-1, 1]:
            for j in range(2):

                def ear(u, v):
                    s = (u - 0.5) * (0.002 + 0.019 * sin(pi * v) ** 0.72)
                    return (
                        d * (0.018 + 0.044 * j * v + 0.01 * v + s),
                        2.329 + v * (0.081 - 0.028 * j),
                        0.136 - 0.045 * v + 0.005 * sin(u * pi),
                    )

                comb.grid(5, 12, lambda u, v: (ear(u, v), PEARL, bone))
                for edge in [0, 1]:
                    seam(comb, ear, lambda u, v: bone, 0, edge, THREAD, 0.0018, 12)
        spot(comb, (0, 2.32, 0.146), 0.021, PEARL, bone)
        for d in (-1, 1):
            spot(comb, (d * 0.0091, 2.323, 0.162), 0.003, SILK, bone)
        spot(comb, (0, 2.304, 0.165), 0.005, STONE, bone)
    else:

        def combline(t):
            a = (t - 0.5) * 2.676
            return 0.172 * sin(a), 2.294 + 0.121 * cos(a), 0.131 * cos(a)

        line(comb, combline, THREAD, bone, 0.0037)
        for i in range(7):
            t = i / 6
            a = (t - 0.5) * 2.676
            q = combline(t)
            line(
                comb,
                lambda v: (q[0] * (1 - 0.22 * v), q[1] - 0.135 * v * cos(a), q[2] - 0.024 * v),
                THREAD,
                bone,
                0.0024,
                12,
            )
            constellation(comb, q, 0.043 if i == 3 else 0.029 if i % 2 else 0.023, bone, -0.42 * a)
        constellation(comb, (0, 2.299, 0.157), 0.032, bone, 0)
        for i in range(3):
            constellation(
                trim, (0, 1.499 + 0.069 * i, 0.177 + i * 0.014), 0.021 + i * 0.004, "Chest", 0.088 * i
            )


def bezel(p, start, end, width, fabric, bone="Head", bend=0.0):
    """A tapered enamel leaf with a raised ridge and a wire on either edge."""
    a, b, c = start
    x, y, z = end
    span = max(0.001, ((x - a) ** 2 + (y - b) ** 2) ** 0.5)

    def wing(u, v):
        t = 2 * u - 1
        s = width * (0.019 + sin(v * pi) ** 0.83)
        h = s * t + bend * sin(v * pi)
        return (
            mix(a, x, v) + h * (y - b) / span,
            mix(b, y, v) - h * (x - a) / span,
            mix(c, z, v) + s * 0.49 * (1.0 - abs(t)),
        )

    p.grid(4, 10, lambda u, v: (wing(u, v), fabric, bone))
    for edge in (0.0, 1.0):
        line(p, lambda t: wing(edge, t), THREAD, bone, 0.00225, 10, 4)
    line(p, lambda t: wing(0.5, t), PEARL if fabric != PEARL else THREAD, bone, 0.00169, 10, 4)


def immortal_set(comb, trim, k):
    head = "Head"
    # Four detachable combs. The centre jewel and the wire arc sit on the
    # hairline. Flexible tails follow the existing two animated side locks.
    if k == 8:

        def sun(t):
            return (0.083 * sin(t * tau), 2.349 + 0.083 * cos(t * tau), 0.117 - 0.035 * cos(t * tau))

        line(comb, sun, THREAD, head, 0.0041, 47)
        for i in range(12):
            point = sun(i / 12.0)
            spot(comb, point, 0.0068, PEARL, head)
        flower(comb, (0.0, 2.316, 0.142), 0.057, head, 8, pi / 8, True)
    if k == 10:
        bezel(comb, (0.0, 2.296, 0.147), (0.0, 2.45, 0.085), 0.032, STONE)
        constellation(comb, (0.0, 2.338, 0.163), 0.033, head, 0.0)
    if k == 11:
        flower(comb, (0.0, 2.32, 0.146), 0.051, head, 8, pi / 8)
        chain_drop(comb, (0.0, 2.296, 0.156), (0.0, 2.26, 0.17), head, 3, 0.0042)
    for d, side in SIDES:
        if k == 8:
            for i in range(3):
                bezel(
                    comb,
                    (d * 0.088, 2.283, 0.092),
                    (d * (0.239 - 0.029 * i), 2.24 + 0.056 * i, 0.035),
                    0.017,
                    [SECOND, LINING, SILK][i],
                    bend=0.013 * d,
                )
            flower(comb, (d * 0.112, 2.281, 0.098), 0.036, head, 5, 0.0, True)
            flower(trim, (d * 0.172, 1.361, 0.098), 0.044, "Hips", 6, 0.23)
        elif k == 9:
            # Asymmetric hairpin, staggered enamel feather vanes.
            for i in range(5 if d < 0 else 2):
                bezel(
                    comb,
                    (d * 0.103, 2.254, 0.095),
                    (d * (0.254 - 0.027 * i), 2.298 + 0.036 * i - (0.025 if d > 0 else 0.0), -0.018),
                    0.017 if i < 3 else 0.013,
                    PEARL if i % 2 else SECOND,
                    bend=-d * 0.016,
                )
            spot(comb, (d * 0.122, 2.272, 0.102), 0.017, STONE, head, 1.37)
            for i in range(3):
                bezel(
                    trim,
                    (d * 0.119, 1.818, 0.129),
                    (d * (0.342 - 0.025 * i), 1.826 - 0.055 * i, 0.072),
                    0.024,
                    STONE if i == 0 else SILK,
                    "Chest",
                    0.027 * d,
                )
            if d < 0:
                chain_drop(comb, (d * 0.226, 2.307, 0.004), (d * 0.231, 2.133, 0.0), head, 8, 0.0034)
        elif k == 10:
            for i in range(3):
                x = d * (0.042 + 0.041 * i)
                bezel(
                    comb,
                    (x, 2.282, 0.14 - 0.017 * i),
                    (x + d * (0.084 + 0.017 * i), 2.42 - 0.047 * i, 0.053 - 0.031 * i),
                    0.022,
                    STONE if i == 1 else SECOND,
                    bend=d * -0.009,
                )
            constellation(comb, (d * 0.124, 2.262, 0.09), 0.039, head, pi * 0.25)
            for j in range(2):
                bezel(
                    trim,
                    (d * 0.132, 1.389, 0.107),
                    (d * (0.305 - j * 0.024), 1.471 - 0.101 * j, 0.077),
                    0.032,
                    STONE if j else LINING,
                    "Hips",
                    d * 0.028,
                )
        else:
            for i in range(3):
                bezel(
                    comb,
                    (d * 0.086, 2.295, 0.127),
                    (d * (0.195 - 0.023 * i), 2.234 + 0.048 * i, 0.055),
                    0.020,
                    SECOND if i != 1 else LINING,
                    bend=d * 0.014,
                )

            def circlet(t):
                return (d * 0.132 * t, 2.303 + 0.068 * sin(t * pi) - 0.043 * t, 0.133 - 0.073 * t * t)

            line(comb, circlet, THREAD, head, 0.0031, 26)
            flower(comb, (d * 0.116, 2.279, 0.104), 0.029, head, 5, 0.071)
            chain_drop(comb, (d * 0.174, 2.264, 0.067), (d * 0.183, 2.153, 0.06), head, 6, 0.0043)
            bezel(
                trim,
                (d * 0.111, 1.824, 0.131),
                (d * 0.245, 1.781, 0.115),
                0.029,
                SECOND,
                "Chest",
                d * 0.023,
            )
            flower(trim, (d * 0.135, 1.812, 0.152), 0.034, "Chest", 6)

        # Long split streamers extend the silhouette behind the obi. The
        # weights match the adjacent train, including the running pose.
        def tail(u, v):
            phase = 0.321 * k + d * 0.7
            flow = sin(v * 5.36 + phase)
            breadth = (0.046 + 0.035 * v) * (1.0 + 0.17 * flow)
            s = (2 * u - 1.0) * breadth
            x = 0.151 + 0.275 * v**0.78 + 0.094 * flow * v + s
            y = 1.387 - v * (
                [1.047, 0.897, 0.711, 1.153][k - 8] + 0.043 * flow + 0.047 * cos(2 * pi * u)
            )
            z = -0.111 - 0.394 * v - 0.216 * v**2 + 0.124 * v * flow + 0.72 * s
            return d * x, y, z

        def tie(u, v):
            return hem_bind(side, 0.65, 0.853 * v)

        tint = [SILK, LINING, SECOND, LINING][k - 8]
        trim.grid(9, 26, lambda u, v: (tail(u, v), tint, tie(u, v), (u, v)), flip=d < 0)
        for edge in (0.0, 1.0):
            seam(trim, tail, tie, 0, edge, THREAD, 0.003, 26)
        seam(trim, tail, tie, 1, 1.0, THREAD, 0.003, 9)


def build(k):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = skeleton()
    label = "Look" + str(k)
    robe, trim, comb = [Cut(label + name) for name in ("Silk", "Trim", "Comb")]
    # These cuts all terminate at the same animated cuffs and collar seams.
    tunic(robe, [1, 5, 1, 2, 3, 5][k - 6] if k >= 6 else k)
    sleeves(robe, [2, 4, 1, 0, 3, 4][k - 6] if k >= 6 else k)
    skirts(robe, k)
    boots(robe, [3, 5, 1, 2, 3, 5][k - 6] if k >= 6 else k)
    shoulders(trim, [0, 5, 1, 0, 3, 0][k - 6] if k >= 6 else k)
    headpiece(comb, k)
    if k in (6, 7):
        festival_set(comb, trim, k)
    if k >= 8:
        immortal_set(comb, trim, k)
    for part in [robe, trim, comb]:
        print(part.name, len(part.faces), len(part.coords))
        part.emit(rig)
    out = OUT / "damask"
    out.mkdir(parents=True, exist_ok=True)
    path = out / (label + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        export_yup=True,
        export_skins=True,
        export_vertex_color="MATERIAL",
        export_rest_position_armature=True,
        export_animations=False,
        export_lights=False,
        export_cameras=False,
        export_texcoords=True,
    )
    pack(path)
    # Store a human-readable Blender preview with the paint channels decoded.
    colors = dict(
        zip(
            [SILK, SECOND, LINING, THREAD, STONE, PEARL, BINDING, SOLE],
            [*THEMES[k], 0xFFF4DF, 0x252039, 0x101526],
        )
    )
    for part in [robe, trim, comb]:
        mesh = bpy.data.objects[part.name].data
        attr = mesh.color_attributes["Paint"]
        for point, raw in zip(attr.data, part.colors):
            code = sum((255 << (16 - 8 * j)) for j, v in enumerate(raw[:3]) if v > 0.5)
            point.color_srgb = rgba(colors[code])
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (label + ".blend")), compress=True)


if __name__ == "__main__":
    for k in map(int, sys.argv[sys.argv.index("--") + 1 :]) if "--" in sys.argv else range(len(THEMES)):
        build(k)
