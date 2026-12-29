"""Animated ink portrait. Coordinates follow the pencil contours in lumen.png.
Both eyelids have true edges. The convex eyes behind them retain their painted
reflections as the lids shut, unlike a single, deforming projection."""

from math import cos, exp, pi, sin, sqrt

from weave import SIDES, chain, clamp, colors, mix, samples, shade

CX, CHIN, PIXEL = 634, 986, 0.000398
# Source y / depth beside ears / bridge depth / total half-width / visible ink.
PROFILE = samples(
    [
        (158, -0.041, -0.038, 7, 2),
        (184, -0.039, 0.007, 117, 51),
        (211, -0.031, 0.048, 190, 89),
        (266, -0.021, 0.096, 240, 107),
        (328, -0.014, 0.126, 266, 280),
        (410, -0.01, 0.135, 276, 280),
        (479, -0.008, 0.136, 281, 286),
        (512, -0.008, 0.135, 283, 285),
        (552, -0.006, 0.134, 282, 281),
        (593, -0.003, 0.131, 279, 275),
        (632, 0.001, 0.13, 274, 262),
        (693, 0.004, 0.13, 256, 249),
        (741, 0.007, 0.128, 236, 229),
        (771, 0.011, 0.126, 224, 216),
        (815, 0.017, 0.122, 204, 197),
        (856, 0.022, 0.119, 174, 168),
        (894, 0.035, 0.114, 138, 134),
        (940, 0.058, 0.111, 84, 79),
        (968, 0.072, 0.108, 48, 40),
        (982, 0.079, 0.103, 26, 23),
        (987, 0.094, 0.097, 3, 2),
    ],
    4,
)
# Distance from centre, upper and lower rim of the eye.
LIDS = [
    (0, 578, 625),
    (47, 606, 626),
    (66, 623, 625),
    (72, 624, 624),
    (82, 612, 624),
    (101, 597, 624),
    (124, 583, 626),
    (151, 577, 627),
    (173, 576, 625),
    (194, 577, 618),
    (211, 580, 606),
    (221, 581, 594),
    (225, 582, 582),
    (248, 571, 615),
    (278, 553, 605),
]
FEATURES = [
    0,
    10,
    21,
    33,
    45,
    57,
    66,
    72,
    82,
    91,
    101,
    112,
    124,
    137,
    151,
    162,
    173,
    184,
    194,
    203,
    211,
    217,
    221,
    225,
    232,
    240,
    248,
    259,
    269,
    275,
    278,
]
ROWS = [
    137,
    157,
    178,
    207,
    264,
    306,
    358,
    392,
    430,
    461,
    482,
    497,
    511,
    523,
    538,
    'brow',
    'crease',
    'margin',
    'upper',
    'lower',
    'rim',
    'shadow',
    651,
    663,
    680,
    704,
    725,
    741,
    752,
    764,
    775,
    782,
    794,
    808,
    819,
    827,
    833,
    837,
    841,
    848,
    856,
    865,
    879,
    894,
    916,
    938,
    954,
    968,
    977,
    982,
    986,
]


def table(rows, value):
    for a, b in zip(rows, rows[1:]):
        if value <= b[0]:
            f = clamp((value - a[0]) / (b[0] - a[0]))
            return [mix(x, y, f) for x, y in zip(a[1:], b[1:])]
    return rows[-1][1:]


def uv(x, y):
    return (x / 1254, 1 - y / 1254)


def lid_at(d, m):
    top, base = table(LIDS, m)
    return top - 1.3 * d, base - 0.7 * d


def head(m, y):
    cz, front, width, paint = table(PROFILE, y)
    t = m / 278
    side = sqrt(max(0, 1 - t * t))
    x = t * width
    z = cz + (front - cz) * side
    if side > 0:
        # A broad cheek plane with a short curved profile keeps the ink lines
        # readable at a three-quarter angle, without modelling cast shadows.
        z += 0.046 * side * t * t * exp(-(((y - 548) / 257) ** 2))

        def mound(mx, cy, w, h):
            return exp(-(((x - mx) / w) ** 2) - ((y - cy) / h) ** 2)

        z += min(1, side * 5) * (
            0.003 * mound(135, 533, 137, 44)
            - 0.005 * mound(149, 590, 85, 88)
            + 0.005 * mound(148, 603, 82, 59)
            + 0.004 * mound(141, 673, 92, 82)
            + 0.004 * mound(0, 556, 52, 68)
            + 0.015 * mound(0, 689, 42, 87)
            + 0.014 * mound(0, 751, 33, 44)
            + 0.003 * mound(28, 774, 23, 19)
            - 0.002 * mound(0, 791, 25, 27)
            + 0.006 * mound(0, 829, 69, 31)
            + 0.0023 * mound(14, 831, 30, 12)
            - 0.0019 * mound(0, 838, 65, 5)
            + 0.006 * mound(0, 851, 47, 17)
            - 0.003 * mound(0, 882, 50, 27)
            + 0.0033 * mound(0, 934, 47, 32)
        )
    edge = 0.967 * paint
    px = x if x <= edge else edge + 0.033 * paint * (1 - exp(-(x - edge) / (0.033 * paint)))
    return x * PIXEL, 1.938 + (CHIN - y) * PIXEL, z, px


def eye_surface(d, m, y):
    x, h, z, _ = head(m, y)
    top, base = lid_at(d, m)
    arc = clamp(1 - ((m - 149) / 77) ** 2)
    z += arc * 0.00135 * sin(pi * clamp((y - top) / max(1, base - top)))
    return d * x, h, z


def move_lid(d, m, tag, shut):
    top, base = lid_at(d, m)
    closed = mix(top, base, 0.93) + 4.8 * clamp(1 - ((m - 149) / 77) ** 2)
    f = clamp((m - 72) / 8) * clamp((225 - m) / 4) if shut else 0
    if tag == 'upper':
        return mix(top, closed + 0.68, f)
    if tag == 'lower':
        return mix(base, closed - 0.68, f)
    if tag == 'rim':
        return mix(base + 8, closed + 6, f)
    if tag == 'shadow':
        return mix(base, 651, 0.56 + 0.23 * f)
    if tag == 'margin':
        return mix(top - 7, closed - 4.7, f)
    if tag == 'crease':
        return mix(top - 13, closed - 16, f)
    if tag == 'brow':
        return mix(538, top, 0.33 + 0.16 * f)
    return tag


def face(w):
    skin = w['Face']
    blink = skin.shapes['Blink'] = []
    breath = skin.shapes['Soft'] = []
    prev = None
    front = [-m for m in reversed(FEATURES[1:])] + FEATURES
    back = [pi * i / 18 for i in range(1, 18)]
    for tag in ROWS:
        row = []
        for signed in front:
            d = -1 if signed < 0 else 1
            m = abs(signed)
            y = move_lid(d, m, tag, False)
            x, h, z, paint = head(m, y)
            edge = clamp((m - 65) / 14) * clamp((233 - m) / 12)
            lift = {'upper': 0.00086, 'margin': 0.00102, 'crease': -0.00024, 'lower': 0.00065, 'rim': 0.00068}.get(
                tag, 0
            )
            z += edge * lift
            tx = CX + d * paint
            ty = max(193, min(980, y))
            if y < 625:
                tx = CX + d * min(x / PIXEL, 264 if y > 542 else 280)
            if y > 601 and m > 240:
                # The visible concha and its earring have their own geometry.
                # Sample clean cheek colour at the narrow return to the ear.
                tx = mix(
                    tx,
                    CX + d * min(paint, 220),
                    clamp((m - 240) / 34) * clamp((y - 601) / 28) * clamp((827 - y) / 52),
                )
            if y > 982:
                ty = mix(ty, 980, clamp((y - 982) / 5))
            # A separate UV island behind each ear avoids folding the
            # eye/lash texture around the temple onto the back of the skull.
            pos = (d * x, h, z)
            row.append(skin.vert(pos, 0xFFFFFF, 'Head', uv(tx, ty)))
            cy = move_lid(d, m, tag, True)
            if cy != y:
                vx, vy, vz = eye_surface(d, m, cy)
                blink.append((vx, vy, vz + edge * 0.00182))
            else:
                blink.append(pos)
            smile = exp(-(((m - 93) / 57) ** 2) - ((y - 839) / 38) ** 2)
            cheek = exp(-(((m - 169) / 92) ** 2) - ((y - 677) / 68) ** 2)
            breath.append((d * (x + 0.00165 * smile), h + 0.00238 * smile + 0.00123 * cheek, z + 0.00083 * cheek))
        front_row = row
        row = []
        y = move_lid(1, 278, tag, False)
        cz, front_z, width, _ = table(PROFILE, y)
        for a in [0, *back, pi]:
            x = width * PIXEL * cos(a)
            z = cz - (front_z - cz) * sin(a) * (1.04 + 0.08 * exp(-(((y - 410) / 247) ** 2)))
            pos = (x, 1.938 + (CHIN - y) * PIXEL, z)
            if a == 0 or a == pi:
                bx, by, bz, _ = head(278, y)
                pos = (bx if a == 0 else -bx, by, bz)
            row.append(skin.vert(pos, 0xFFFFFF, 'Head', uv(CX + 153 * cos(a), 695)))
            blink.append(pos)
            breath.append(pos)
        if prev:
            for segment, previous in zip([front_row, row], prev):
                for i in range(len(segment) - 1):
                    j = i + 1
                    if (
                        tag == 'lower'
                        and segment is front_row
                        and min(abs(front[i]), abs(front[j])) >= 72
                        and max(abs(front[i]), abs(front[j])) <= 225
                    ):
                        continue
                    skin.faces.append((previous[j], previous[i], segment[i], segment[j]))
        prev = [front_row, row]

    eyelash = w['Lashes']
    shut = eyelash.shapes['Blink'] = []
    for d, _ in SIDES:

        def globe(u, v):
            m = mix(71, 226, u)
            top, base = lid_at(d, m)
            y = mix(top - 5, base + 5, v)
            return eye_surface(d, m, y), 0xFFFFFF, 'Head', uv(CX + d * m, y)

        w['Eyes'].grid(22, 8, globe, flip=d > 0)

        # A tapered line and individually angled flicks extend beyond the eye
        # surface, so the silhouette still reads in profile.
        def lash(m, width, length, bend, rise, u, v, closed):
            h = move_lid(d, m, 'upper', closed)
            x, y, z = eye_surface(d, m, h)
            lift = 0.33 if closed else rise
            return (
                x + d * (v * bend * length + (u - 0.5) * width * (1 - 0.98 * v)),
                y + (v * v * lift + 0.05 * v) * length,
                z + 0.0017 + length * v * 0.64,
            )

        for i, m in enumerate((101, 129, 143, 164, 169, 181, 192, 201, 208, 216, 220)):
            length = 0.0035 + 0.0067 * i / 10
            width = 0.00115 + 0.0012 * (i % 3 == 0) + 0.0008 * (i > 7)

            def flick(u, v):
                def at(shut):
                    return lash(m, width, length, 0.42 + i * 0.071, 0.9 - 0.039 * i, u, v, shut)

                shut.append(at(True))
                return at(False), 0x381C29, 'Head'

            eyelash.grid(1, 3, flick, flip=d < 0)
        # Trace the lobe and helix, then cup the pinna around the ear canal.
        outer = [
            (278, 611),
            (298, 584),
            (314, 555),
            (329, 547),
            (350, 566),
            (351, 595),
            (344, 630),
            (333, 659),
            (298, 699),
            (270, 723),
            (246, 742),
            (238, 723),
            (249, 684),
            (270, 650),
            (278, 611),
        ]

        def ear(u, v):
            px, py = table_ear[round(u * (len(table_ear) - 1))]
            tx = mix(px, 289, v)
            ty = mix(py, 640, v)
            x = d * tx * PIXEL
            y = 1.938 + (CHIN - ty) * PIXEL
            z = 0.033 - 0.00049 * (tx - 274) + 0.0091 * exp(-(((v - 0.24) / 0.159) ** 2)) - 0.004 * v
            return (x, y, z), 0xFFFFFF, 'Head', uv(CX + d * (tx + 9 * sin(pi * v)), ty)

        table_ear = samples(outer, 2)
        w['Ear'].grid(len(table_ear) - 1, 4, ear, True, flip=d > 0)
    neck = samples(
        [
            (1.749, 0.1, 0.091, 0, -0.012),
            (1.811, 0.081, 0.078, 0, -0.003),
            (1.895, 0.055, 0.058, 0, -0.004),
            (1.94, 0.057, 0.061, 0, 0.002),
            (1.995, 0.067, 0.081, 0, 0.004),
            (2.029, 0.075, 0.088, 0, 0.006),
        ],
        3,
    )

    def complexion(u, v):
        shadow = clamp((v - 0.56 - 0.123 * cos(2 * pi * u - pi)) / 0.05)
        return shade(colors(0xFCDDD7, 0xE4BBAC, shadow), 0.96 + 0.036 * cos(2 * pi * u))

    w['Skin'].loft(neck, complexion, lambda y: chain(y, (1.805, 'Chest'), (1.901, 'Neck'), (1.97, 'Head')), 28)
