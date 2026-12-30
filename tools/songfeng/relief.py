"""Raised surface detail on the actual moving parts of the mortal bestiary.

All feathers, engraved plates and fur strokes share their host mesh. The
fox's ears get pivots of their own to articulate independently of its gaze.
"""

from math import sin, cos, tau, pi
from forge import BOTH, X, Y, Z, V, GLASS, GOLD, LIGHT, colors, shade, polar
from roster import RECIPES, PLAIN, SKY
from storm_beasts import regalia
from ornaments import Regalia
from terrace import GILT, EDGE, BRONZE

INLAY = 15
PEARL = 0xFFEAC9
HERITAGE = {
    "MistFox": ("beast", "fox", 0xDF3819, 0x612239, 0xFFAB36),
    "SnowQueen": ("beast", "white", 0xC2E8ED, 0x214D75, 0x54EDFC),
    "Wick": ("wisp", "lantern", 0x197E89, 0x102D3E, 0x63F4EA),
    "Roe": ("beast", "deer", 0x388F8D, 0x154961, 0xABFFE3),
    "Stag": ("beast", "hart", 0xB5E9E6, 0x235E68, 0x54FAD1),
    "Luan": ("bird", "luan", 0x168B99, 0x184768, 0x86FFE5),
    "Empress": ("bird", "empress", 0xF2561C, 0x8B192B, 0xFFD657),
    "Swordguard": ("knight", "guard", 0x225969, 0x13263A, 0x68FFFE),
    "Warden": ("knight", "lord", 0x394368, 0x14213F, 0xDAABFF),
}
FOXES = ("fox", "white", "swift", "peach", "torch", "ninetails")
DEER = ("deer", "hart", "plume", "jade")


def blade(part, root, end, width, a, b, axis=X, bow=0.038):
    start, tip = V(root), V(end)
    mid = start.lerp(tip, 0.41) + Y * bow
    part.tube(
        [start, mid, mid.lerp(tip, 0.59) + Y * bow * 0.32, tip],
        [
            (width * 0.31, width * 0.26),
            (width, width * 0.48),
            (width * 0.61, width * 0.314),
            (0.0009, 0.0009),
        ],
        lambda u, v: shade(
            colors(a, b, v**1.53), 0.87 + 0.084 * sin(tau * u) + 0.111 * cos(2 * tau * u)
        ),
        INLAY,
        5,
        axis=axis,
        caps=False,
        twist=0.471,
    )


def jewel(part, p, r, stone):
    p = V(p)
    part.oval(p, (r, r * 1.24, r * 0.5), BRONZE, GOLD, 7, 4)
    part.oval(p + Z * r * 0.193, (r * 0.75, r, r * 0.61), stone, GLASS, 7, 5)
    part.oval(p + V((-r * 0.162, r * 0.319, r * 0.747)), r * 0.137, PEARL, LIGHT, 5, 3)


def fox(parts, form, coat, dark, light):
    snow = form in ("white", "swift")
    head = parts["Head"]
    bib = parts["Chest"]
    hair = colors(coat, PEARL, 0.76)
    for s in BOTH:
        ear = parts["EarL" if s > 0 else "EarR"]
        for j in range(5):
            blade(
                ear,
                (s * (0.192 + j * 0.016), 1.397, 0.732 - j * 0.006),
                (s * (0.188 + j * 0.036), 1.558 + 0.034 * sin(j * 1.71), 0.756 - 0.014 * j),
                0.022,
                hair,
                PEARL,
                Y,
            )
        for j in range(7):
            a = j / 6
            p = V((s * (0.156 + 0.061 * a), 1.325 - 0.209 * a, 0.779 - 0.031 * a))
            q = V((s * (0.359 + 0.074 * sin(pi * a)), 1.332 - 0.261 * a, 0.624 - 0.141 * a))
            blade(
                head, p, q, 0.045 if j % 2 else 0.063, colors(coat, hair, a), hair if j % 2 else PEARL, Y
            )
        for j in range(3):
            head.tube(
                [
                    (s * 0.118, 1.186 - 0.025 * j, 1.009),
                    (s * 0.297, 1.153 - 0.014 * j, 1.093 - 0.056 * j),
                    (s * (0.459 - 0.031 * j), 1.17 - 0.052 * j, 0.981 - 0.073 * j),
                ],
                [0.0032, 0.0031, 0.00061],
                PEARL,
                INLAY,
                4,
            )
        # The flame streaks wrap around the shoulder, with a more open collar
        # on the frost fox than on the lowland red fox.
        for j in range(9):
            a = (j + 0.5) * 0.203
            p = V((s * 0.228 * sin(a), 1.017, 0.435 + 0.202 * cos(a)))
            q = V(
                (
                    s * (0.401 + 0.07 * sin(j * 3.77)) * sin(a),
                    0.517 + 0.21 * sin(a) + 0.087 * cos(j * 4.31),
                    0.329 + 0.414 * cos(a),
                )
            )
            blade(bib, p, q, 0.067, hair, colors(light, PEARL, 0.68), polar(a + pi * 0.5, 1), 0.083)
            if j % 3 == 0:
                bib.tube(
                    [p, p.lerp(q, 0.591) + V((s * 0.042, 0.084, 0.091)), q],
                    [0.003, 0.011, 0.001],
                    EDGE,
                    GOLD,
                    5,
                )
        for j in range(5):
            blade(
                bib,
                (s * 0.117, 0.958 - 0.025 * j, 0.131 - 0.072 * j),
                (s * 0.303, 0.967 - 0.071 * j, -0.174 - 0.084 * j),
                0.047,
                coat,
                colors(coat, light, 0.322),
                Y,
            )
    jewel(bib, (0, 0.916, 0.783), 0.041, light)
    for name, tail in parts.items():
        if not name.startswith("Tail"):
            continue
        # Comb the tips from the baked central sweep. The nine-tail variant
        # has an additional fan that reaches well above the original five.
        extra = int(name[4:] or "1") > 5
        if extra:
            continue
        k = [0, -1, 1, -2, 2][int(name[4:] or "1") - 1]
        great = form in ("white", "ninetails")
        x = 0.802 * k if great else 0.273
        y = 2.031 - 0.261 * abs(k) if great else 1.528
        base = V((x * 0.742, y * 0.42 + 0.462, -1.361))
        for j in range(11):
            a = j * tau / 11
            v = V((sin(a), cos(a) * 0.73, cos(a) * 0.52))
            tip = V(
                (
                    x * 1.162 + 0.103,
                    y + 0.132 * cos(j * 3.71),
                    -2.013 - 0.172 * great + 0.074 * sin(j * 2.2),
                )
            )
            p = base + v * 0.149
            arc = base.lerp(tip, 0.401) + V((0.0, 0.094, 0.033))
            tone = colors(coat, dark, 0.123)
            end = colors(light, PEARL, 0.13 if snow else 0.81)
            tail.tube(
                [p, arc + v * 0.296, arc.lerp(tip, 0.526) + v * 0.221, tip + v * 0.108],
                [(0.066, 0.039), (0.097, 0.062), (0.054, 0.037), (0.001, 0.001)],
                [tone, coat, colors(end, coat, 0.13), end],
                INLAY,
                6,
                axis=V((cos(a), -sin(a), 0)),
                caps=False,
            )


def deer(parts, coat, dark, light):
    neck = parts["Chest"]
    face = parts["Head"]
    for s in BOTH:
        # Layer the crest down the sides of the neck.
        for j in range(8):
            y = 1.739 - 0.081 * j
            h = V((s * (0.078 + 0.011 * j), y, 0.51 - j * 0.028))
            blade(
                neck,
                h,
                h + V((s * (0.224 - 0.014 * j), -0.193, -0.457)),
                0.079,
                dark,
                colors(light, PEARL, 0.29),
                Y,
                0.132,
            )
        for j in range(4):
            blade(
                face,
                (s * 0.163, 1.824, 0.644),
                (s * (0.33 + 0.029 * j), 1.885 + 0.056 * j, 0.607 - 0.018 * j),
                0.031,
                coat,
                PEARL,
                Y,
            )
        for j in range(6):
            x = s * (0.193 + 0.025 * sin(j * 0.83))
            y = 1.274 - 0.052 * j
            z = 0.51 + 0.224 * cos(j * 0.38)
            blade(
                neck,
                (x * 0.313, y + 0.096, z - 0.058),
                (x, y - 0.155, z + 0.02),
                0.052,
                colors(dark, coat, 0.326),
                light,
                Y,
            )
        # A small arc of pearls and a narrow enamel inlay along the brow.
        line = [(s * 0.048, 1.846, 0.91), (s * 0.126, 1.887, 0.813), (s * 0.213, 1.847, 0.695)]
        face.branch([(*q, w) for q, w in zip(line, [0.009, 0.016, 0.004])], GILT, GOLD, 6, 3)
        for j in range(4):
            t = j / 4
            p = V((s * (0.103 + 0.071 * t), 1.342 - 0.211 * t, 0.644 - 0.083 * t))
            q = p + V((s * 0.109, -0.217, 0.06))
            neck.tube([p, q], 0.0063, GILT, GOLD, 5)
            neck.oval(q, (0.02, 0.027, 0.02), PEARL, GLASS, 7, 5)
    jewel(neck, (0, 1.151, 0.747), 0.044, light)


def beast(parts, form, coat, dark, light):
    if form in FOXES:
        return fox(parts, form, coat, dark, light)
    if form in DEER:
        return deer(parts, coat, dark, light)
    head = parts["Head"]
    shoulder = parts["Chest"]
    brute = form in ("rhino", "bear", "boar")
    width = 0.442 if brute else 0.324
    neck = head.pivot + V((0.0, 0.133, 0.032))
    for s in BOTH:
        for j in range(9):
            a = 0.157 + j * 0.273
            start = neck + V((s * width * sin(a) * 0.678, 0.29 * cos(a), -0.056))
            end = neck + V(
                (
                    s * (width + 0.178 + 0.063 * sin(j * 2.4)) * sin(a),
                    0.438 * cos(a) - 0.068,
                    -0.443 - 0.131 * sin(a * 2.83),
                )
            )
            blade(
                head, start, end, 0.111, colors(dark, coat, 0.52), colors(coat, light, 0.218), Y, 0.072
            )
            if j % 3 == 0:
                blade(head, start + Z * 0.027, end + V((s * 0.051, 0.0, 0.047)), 0.029, coat, light, Y)
        for j in range(6):
            p = V((s * width * 0.59, 1.047 - 0.036 * j, 0.286 - 0.107 * j))
            blade(
                shoulder,
                p,
                p + V((s * 0.197, -0.031, -0.338)),
                0.079,
                coat,
                colors(coat, dark, 0.617),
                Y,
            )
        head.tube(
            [
                (s * 0.2, neck.y, 0.739),
                (s * width * 1.14, neck.y - 0.092, 0.721),
                (s * width * 1.255, neck.y - 0.224, 0.609),
            ],
            [0.011, 0.017, 0.002],
            GILT,
            GOLD,
            6,
        )


def wisp(parts, form, coat, dark, light):
    halo = parts["Halo"]
    for j in range(8):
        angle = tau * j / 8 + pi / 8
        axis = V((sin(angle), cos(angle), 0))
        tangent = V((cos(angle), -sin(angle), 0))
        base = halo.pivot + axis * 0.728
        span = 0.247 if j % 2 else 0.164
        for sign in BOTH:
            end = base + axis * span + tangent * sign * 0.113
            blade(halo, base - axis * 0.086, end, 0.045, dark, light, tangent, 0.0)
            halo.tube(
                [base - axis * 0.05, base + tangent * sign * 0.079 + axis * 0.029, end],
                [0.015, 0.012, 0.003],
                GILT,
                GOLD,
                5,
            )
        jewel(halo, base + axis * 0.043 + Z * 0.039, 0.046, light)
    if form not in ("crystal", "blades", "pennon", "drum", "case"):
        lamp = parts["Light"]
        for i in range(8):
            with lamp.at(yaw=(i + 0.5) * tau / 8):
                for s in BOTH:
                    lamp.tube(
                        [(0, 0.168, 0.371), (s * 0.133, -0.007, 0.395), (0, -0.194, 0.361)],
                        [0.008, 0.012, 0.009],
                        GILT,
                        GOLD,
                        4,
                    )
                lamp.oval((0, -0.025, 0.401), (0.039, 0.068, 0.019), dark, GOLD, 7, 4)


def bird(parts, form, coat, dark, light):
    skull = parts["Head"]
    chest = parts["Chest"]
    for s in BOTH:
        for j in range(6):
            p = V((s * 0.096, 0.596 - j * 0.026, 0.587))
            q = V((s * (0.308 + 0.03 * sin(j * 1.587)), 0.867 - 0.128 * j, 0.051 - 0.03 * j))
            blade(skull, p, q, 0.067, coat, colors(light, PEARL, j / 7), Y, 0.081)
        for j in range(7):
            a = 0.25 + j * 0.233
            p = V((s * 0.181 * sin(a), 0.311, 0.314 + 0.168 * cos(a)))
            q = V(
                (
                    s * (0.352 + 0.05 * sin(4 * a)) * sin(a),
                    -0.182 + 0.132 * sin(a),
                    -0.011 + 0.428 * cos(a),
                )
            )
            blade(chest, p, q, 0.082, dark, colors(coat, light, 0.32), X, 0.104)
            if j % 2:
                blade(chest, p + Z * 0.023, q + Z * 0.051, 0.043, GILT, PEARL)
    jewel(chest, (0, 0.121, 0.602), 0.044, light)


def moth(parts, form, coat, dark, light):
    skull = parts["Head"]
    for s in BOTH:
        for j in range(7):
            a = 0.34 + 0.137 * j
            p = V((s * 0.072, 0.156 - j * 0.014, 0.218))
            q = p + V((s * (0.087 + 0.196 * sin(a)), 0.295 * cos(a * 2.2), -0.214))
            blade(skull, p, q, 0.038, dark, colors(coat, light, j / 8), Y, 0.064)
        p = V((s * 0.077, 0.083, 0.329))
        for i in range(4):
            q = p + V((s * (0.127 + 0.012 * i), -0.119 - 0.066 * i, -0.043 * i))
            blade(skull, p, q, 0.037, coat, light, X, 0.072)


def knight(parts, form, coat, dark, light):
    face = parts["Mask"]
    armour = parts["Harness"]
    for s in BOTH:
        # Cheek plates over the eye slits and a knotted silk chin cord.
        for j in range(4):
            p = V((s * 0.129, 1.802 - j * 0.048, 0.113))
            q = V((s * (0.281 - 0.014 * j), 1.915 - j * 0.106, -0.178))
            blade(face, p, q, 0.062, dark, colors(light, coat, 0.549), Y, 0.055)
            face.tube(
                [p + Z * 0.037, p.lerp(q, 0.49) + Y * 0.073 + Z * 0.047, q],
                [0.017, 0.011, 0.003],
                GILT,
                GOLD,
                5,
            )
        for j in range(3):
            p = V((s * (0.155 + 0.04 * j), 1.193 + 0.105 * j, 0.177))
            q = V((s * (0.293 + 0.094 * j), 1.104 + 0.132 * j, 0.224))
            blade(armour, p, q, 0.067, dark, colors(coat, PEARL, 0.672), Y, 0.01)
        for j in range(4):
            p = V((s * 0.19, 1.355, 0.012))
            q = V((s * (0.241 + 0.068 * j), 0.614 + j * 0.197, -0.437 - j * 0.047))
            blade(armour, p, q, 0.106, coat, dark, X, 0.021)
            armour.tube([p, p.lerp(q, 0.721) + Z * 0.079, q], [0.008, 0.02, 0.005], GILT, GOLD, 4)
    jewel(face, (0, 1.876, 0.211), 0.049, light)


def titan(parts, form, coat, dark, light):
    body = parts["Harness"]
    for s in BOTH:
        for j in range(4):
            a = V((s * 0.271, 1.196 + j * 0.093, 0.311))
            b = V((s * (0.531 + j * 0.074), 1.333 + j * 0.133, 0.272))
            blade(body, a, b, 0.124, dark, colors(coat, light, 0.418), Y, 0.016)
            body.tube(
                [a + Z * 0.045, a.lerp(b, 0.41) + Y * 0.084 + Z * 0.105, b],
                [0.034, 0.022, 0.011],
                GILT,
                GOLD,
                6,
            )
            jewel(body, b + Z * 0.017, 0.031, light)
        for i in range(6):
            x = 0.074 + i * 0.058
            p = V((s * x, 1.041, 0.336 - 0.057 * (i / 5) ** 2))
            q = p + V((s * (0.041 + 0.011 * i), -0.426 + 0.046 * i, 0.136))
            blade(body, p, q, 0.071, coat, colors(dark, light, 0.233))
            body.tube([p, p.lerp(q, 0.61) + Z * 0.078, q], [0.018, 0.009, 0.004], BRONZE, GOLD, 5)


def crawler(parts, form, coat, dark, light):
    shell = parts["Shell"]
    head = parts["Head"]
    wide = form == "crab"
    for s in BOTH:
        for j in range(8):
            a = (j + 0.5) * pi / 8
            p = V((s * (0.24 if wide else 0.156) * sin(a), 0.811, 0.19 * cos(a)))
            q = V(
                (s * (0.677 if wide else 0.418) * sin(a), 0.612 + 0.117 * sin(a), 0.572 * cos(a) - 0.037)
            )
            blade(shell, p, q, 0.103, dark, colors(coat, light, 0.322), polar(a + pi / 2, 1), 0.157)
            shell.tube([p, p.lerp(q, 0.456) + Y * 0.156, q], [0.013, 0.018, 0.002], GILT, GOLD, 4)
        start = V((s * 0.123, 0.624, 0.592))
        head.branch(
            [(*start, 0.039), (s * 0.254, 0.509, 0.787, 0.046), (s * 0.128, 0.367, 0.808, 0.001)],
            colors(coat, PEARL, 0.626),
            INLAY,
            7,
            3,
        )
    jewel(shell, (0, 0.89, 0.137), 0.048, light)


def scales(m, p, tangent, right, down, r, i, coat, dark, light):
    """Lay staggered scales along the moving parallel frame of a coiled wyrm."""
    if i % 2 or r < 0.142:
        return
    for j in range(10):
        a = (j + (i % 4) * 0.25) * tau / 10
        outward = cos(a) * right + sin(a) * down
        if outward.y < -0.411 and p.y < 0.67:
            continue
        width = -sin(a) * right + cos(a) * down
        base = p + outward * r * 0.929
        center = base + outward * r * 0.147 - tangent * r * 0.191
        fan = [
            base + tangent * r * 0.297,
            base + width * r * 0.301,
            base + width * r * 0.262 - tangent * r * 0.304,
            base - tangent * r * 0.651 + outward * r * 0.094,
            base - width * r * 0.262 - tangent * r * 0.304,
            base - width * r * 0.301,
        ]
        tone = colors(coat, dark, 0.184 + 0.129 * sin(0.64 * i + j))
        mid = m.point(center, tone, INLAY)
        edge = colors(coat, light, 0.293 if j % 3 else 0.5)
        ids = [m.point(x, edge if idx in (2, 3, 4) else dark, INLAY) for idx, x in enumerate(fan)]
        for n in range(6):
            m.face([ids[n - 1], ids[n], mid])


def wyrm(parts, form, coat, dark, light):
    head = parts["Head"]
    jaw = parts["Jaw"]
    for s in BOTH:
        for j in range(9):
            a = j / 8
            start = V((s * 0.244, 2.168 - 0.327 * a, 0.292))
            tip = V(
                (s * (0.469 + 0.182 * sin(pi * a)), 2.293 - 0.674 * a, -0.273 - 0.08 * cos(j * 3.712))
            )
            blade(head, start, tip, 0.122, dark, colors(light, coat, 0.477), Y, 0.117)
            if j % 3 == 0:
                blade(
                    head,
                    start + Z * 0.056,
                    tip + V((s * 0.092, 0.017, 0.0)),
                    0.036,
                    BRONZE,
                    EDGE,
                    Y,
                    0.135,
                )
        for i in range(6):
            p = V((s * 0.127, 1.73, 0.656 - 0.061 * i))
            q = p + V((s * (0.13 + 0.052 * i), -0.49 + 0.053 * i, -0.572 + 0.054 * i))
            blade(jaw, p, q, 0.076, colors(coat, PEARL, 0.351), colors(light, PEARL, 0.241), X, -0.146)
        if form in ("dragon", "drake"):
            line = [
                (s * 0.217, 2.17, 0.217),
                (s * 0.276, 2.35, 0.021),
                (s * 0.404, 2.446, -0.11),
                (s * 0.514, 2.612, -0.276),
                (s * 0.717, 2.736, -0.627),
            ]
            head.branch(
                [(*q, r) for q, r in zip(line, [0.072, 0.053, 0.064, 0.042, 0.002])], GILT, GOLD, 8, 4
            )
            for j in range(2):
                p = V(line[1 + j])
                q = p + V((s * (0.05 + 0.044 * j), 0.301, -0.043 - 0.147 * j))
                head.branch([(*p, 0.047), (*p.lerp(q, 0.47), 0.032), (*q, 0.001)], EDGE, GOLD, 7, 3)
            jewel(head, (s * 0.237, 2.34, 0.0), 0.049, light)


DETAILS = {
    "beast": beast,
    "bird": bird,
    "moth": moth,
    "knight": knight,
    "titan": titan,
    "crawler": crawler,
    "wisp": wisp,
    "wyrm": wyrm,
}


def finish(name, build):
    meshes = build()
    recipe = RECIPES.get(name, HERITAGE.get(name))
    if recipe and name not in ("ThunderGeneral", "LeiShou"):
        rig, form, coat, dark, light = recipe
        DETAILS[rig]({m.name: m for m in meshes}, form, coat, dark, light)
    if recipe:
        Regalia(meshes, name, *recipe)
    if any(name == row[1] for row in PLAIN):
        regalia(meshes, name, recipe)
    if name in SKY:
        from sky_hosts import invest

        invest(meshes, name, SKY[name], recipe)
    return meshes
