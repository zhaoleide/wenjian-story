"""Moving insignia for the eight mortal families.

Foot, head and shoulder plates are part of existing meshes. Fine trailing
parts each turn about the true attachment point, then inherit their host's
motion in Godot. Part names stay consistent across species for animation.
"""

from math import tau, sin, cos, pi
from forge import Carving, V, X, Y, Z, GOLD, LIGHT, GLASS, BOTH, shade, colors
from terrace import BRONZE, GILT, EDGE
from roster import ROWS, PLAIN, SKY

# Only the creature branch of lacquer reads this brush as fired enamel.
ENAMEL = 8
SILVER = 0xF2E9CE
BEAD = 0xFFFDC6
COOL = 0x90BCCE
DARK = 0x312537
LOCAL = {recipe[0]: (k, index) for k, zone in enumerate(ROWS) for index, recipe in enumerate(zone)}
LOCAL.update({row[1]: (7, row[-1]) for row in PLAIN})
LOCAL.update(SKY)


def ribbon(m, controls, width, axis, base, end, border=EDGE, paint=ENAMEL, stripe=False, fold=0.32):
    """Quilted strip along a quadratic Bezier, with corded edges."""
    a, b, c = map(V, controls)

    def surface(u, t):
        p = a.lerp(b, t).lerp(b.lerp(c, t), t)
        tangent = (a.lerp(b, t) - b.lerp(c, t)).normalized()
        out = tangent.cross(axis).normalized()
        lateral = out.cross(tangent)
        w = width * (0.39 + 0.72 * sin(pi * t)) * (1.0 - 0.98 * t**6)
        cross = 2 * u - 1
        return p + w * (lateral * cross + out * ((1.0 - abs(cross)) * fold + 0.29 * cross * sin(t * pi)))

    def dye(u, v):
        return shade(colors(base, end, v**1.27), 0.81 + 0.37 * (1.0 - abs(2 * u - 1)) + 0.12 * u)

    m.patch(2, 7, surface, dye, paint)
    for u in ([0.5] if stripe else [0.0, 1.0]):
        m.tube(
            [surface(u, i / 7) for i in range(8)],
            [width * (0.111 if i < 6 else 0.062) for i in range(8)],
            border,
            GOLD,
            4,
            caps=False,
        )


def brooch(m, centre, r, n, paint, light, metal):
    """A flower cut from hammered metal with alternating petals."""
    p = V(centre)

    def ring(a, r):
        return V((r * cos(a), r * sin(a), 0))

    m.oval(p, (r, r, r * 0.317), DARK, ENAMEL, n * 2, 4)
    m.oval(p + Z * r * 0.26, (r * 0.77, r * 0.77, r * 0.34), metal, GOLD, 10, 3)
    for i in range(n):
        a = i * tau / n
        v = ring(a, r)
        e = ring(a + pi / 2, r * 0.331)
        start = p + Z * 0.28 * r
        q = start + v * 0.82 + Z * r * 0.32
        tip = start + v * (1.46 if i % 2 else 1.19)
        for side in BOTH:
            m.panel(
                [start, q + e * side, tip, q + Z * 0.26 * r],
                [BRONZE, paint, metal, EDGE],
                GOLD,
                reverse=side == -1,
            )
    m.oval(p + Z * r * 0.58, (r * 0.49, r * 0.53, r * 0.432), light, GLASS, 8, 4)
    m.oval(p + V((-0.124 * r, 0.131 * r, 0.926 * r)), r * 0.151, BEAD, LIGHT, 5, 3)


def drop(m, p, size, colour, metal):
    with m.at(p, scale=size):
        m.tube(
            [(0, -0.51, 0), (0, -0.22, 0), (0, 0.24, 0), (0, 0.36, 0)],
            [0.024, 0.166, 0.261, 0.027],
            lambda u, v: colors(colour, BEAD, 1.0 - v),
            GLASS,
            7,
            smooth=False,
        )
        m.tube([(0, 0.181, 0), (0, 0.226, 0), (0, 0.444, 0)], [0.214, 0.277, 0.084], metal, GOLD, 8)
        m.oval((-0.062, 0.04, 0.223), 0.049, BEAD, LIGHT, 4, 3)


def bell(m, p, r, coat, light, metal):
    with m.at(p, scale=r):
        m.tube(
            [(0, -0.33, 0), (0, -0.22, 0), (0, 0.18, 0), (0, 0.38, 0), (0, 0.5, 0)],
            [0.482, 0.414, 0.37, 0.247, 0.08],
            coat,
            ENAMEL,
            9,
        )
        m.ring((0, -0.301, 0), 0.459, 0.062, metal, GOLD, 11, 4)
        m.ring((0, 0.241, 0), 0.343, 0.051, metal, GOLD, 11, 4)
        m.oval((0, -0.401, 0), 0.163, light, LIGHT, 6, 4)
        m.oval((0, 0.0, 0.399), (0.08, 0.177, 0.064), light, GLASS, 5, 4)


def studded(m, a, b, r, light, metal):
    a, b = V(a), V(b)
    m.tube([a, b], r * 0.44, metal, GOLD, 4)
    for j in range(4):
        m.oval(
            a.lerp(b, 0.161 + 0.213 * j), r, metal if j % 2 else light, GOLD if j % 2 else GLASS, 5, 3
        )


def beast(t, s, m):
    deer = t.form in ("deer", "hart", "plume", "jade")
    fox = t.form in ("fox", "white", "swift", "peach", "torch", "ninetails")
    great = t.form in ("bear", "storm", "rhino", "boar", "stone_lion", "lion")
    x, y, z = (
        (0.272, 1.206, 0.413)
        if deer
        else (0.266, 0.944, 0.434) if fox else (0.557 if great else 0.364, 1.081, 0.273)
    )
    root = V((s * x, y, z))
    m.pivot = root
    chest = t.host["Chest"]
    # Pierced collar, then a suspended bell or crystal pendant.
    hook = V(
        (
            0.0,
            1.031 if deer else 0.729 if fox else 0.742,
            0.821 if fox else 0.831 if deer else 0.927 if great else 0.872,
        )
    )
    chain = [hook, root + V((s * 0.037, 0.017, 0.147)), root, root.lerp(V((0, y + 0.243, 0.04)), 0.57)]
    chest.tube(chain, [0.034, 0.026, 0.024, 0.047], t.metal, GOLD, 6)
    if s == 1:
        brooch(chest, hook, 0.107 if fox or deer else 0.136, 6, t.coat, t.light, t.metal)
    if deer or fox:
        # The streamers curl back past the foreleg; the ends stay above
        # the floor even when the creature crouches for a pounce.
        length = (1.456 if deer else 1.13) + 0.29 * t.boss
        fly = 0.323 if t.form in ("white", "swift", "peach", "plume", "jade") else -0.246
        for j in range(3 if t.boss else 2):
            mid = root + V((s * (0.391 + j * 0.149), 0.19 - 0.248 * j, -length * 0.37))
            end = root + V(
                (s * (0.23 + 0.18 * j), fly + 0.106 * j - 0.208 * (j % 2), -length + j * 0.21)
            )
            ribbon(
                m,
                [root, mid, end],
                0.106 - j * 0.019,
                Y,
                t.dark if j else t.coat,
                colors(t.light, SILVER, 0.33),
                t.metal,
                stripe=j != 0,
            )
        tip = root + V((s * 0.121, -0.347, 0.057))
        studded(m, root, tip, 0.028, t.light, t.metal)
        if deer:
            drop(m, tip, 0.268, t.light, t.metal)
        else:
            bell(m, tip, 0.213, t.coat, t.light, t.metal)
        if t.form in ("peach", "jade", "plume"):
            brooch(m, root + V((s * 0.164, 0.064, 0.0)), 0.136, 7, 0xF585A9, t.light, EDGE)
        for j in range(4 if deer else 2):
            loc = V((s * (x + 0.041), y - 0.093 - 0.06 * sin(j * 1.47), z - 0.246 * j))
            chest.oval(loc, (0.022, 0.041, 0.026), t.light, GLASS, 5, 3)
    else:
        # Swept shoulder guards. A boar has a low blunt plate, a wolf
        # carries long swept vanes; the storm animals carry high fins.
        high = 0.56 if t.form in ("starwolf", "tiger", "storm", "rhino") else 0.25
        n = 5 if great else 4
        for j in range(n):
            a = j / (n - 1)
            tip = root + V((s * (0.343 + 0.184 * sin(pi * a)), high - a * 0.767, -0.62 + 0.431 * a))
            mid = root.lerp(tip, 0.48) + V((s * 0.174, 0.093, 0.132))
            ribbon(
                m,
                [root, mid, tip],
                0.124 if great else 0.091,
                Y,
                colors(t.dark, t.coat, a * 0.891),
                t.light if j % 2 == 0 else t.coat,
                t.metal,
            )
        brooch(m, root + V((s * 0.114, 0.074, 0.053)), 0.126, 6, t.coat, t.light, t.metal)
        for leg in ("Fore", "Rear"):
            paw = t.host["Paw" + leg + ("L" if s > 0 else "R")]
            p = paw.pivot
            # The bracer follows its own moving leg and paw.
            with paw.at(p - Y * 0.036):
                r = 0.146 if great else 0.108
                paw.ring((0, 0, 0), r, 0.019, t.metal, GOLD, 10, 4)
                paw.ring((0, -0.066, 0), r * 0.96, 0.014, t.metal, GOLD, 10, 4)
                paw.oval((0.0, -0.037, r), (0.034, 0.049, 0.022), t.light, GLASS, 5, 3)


def knight(t, s, m):
    # Individual back banners extend beyond the weapon arm; the narrower
    # shoulder pennants also carry a hairline gold border.
    base = V((0.271 * s, 1.508, -0.237))
    m.pivot = base
    rank = t.form in ("lord", "spear", "master", "wraith")
    standard = t.form in ("spear", "guard", "corpse", "wraith")
    long = t.form in ("corpse", "spear", "master", "mask")
    if standard:
        top = base + V((s * 0.541, 0.903 if rank else 0.694, -0.184))
        m.tube([base, top], [0.04, 0.021], t.metal, GOLD, 6)
        m.tube(
            [top - Y * 0.066, top + Y * 0.069, top + Y * 0.301], [0.043, 0.079, 0.001], t.light, GLASS, 5
        )
        for j in range(3):
            a = top - Y * (j * 0.179)
            b = a + V((s * 0.541, -0.022, -0.273))
            c = b + V((s * 0.368, -0.55 - 0.134 * j, -0.216))
            ribbon(
                m,
                [a, b, c],
                0.162 - j * 0.017,
                Y,
                t.dark if j == 1 else t.coat,
                t.coat if j == 1 else t.light,
                t.metal,
            )
        brooch(m, top + V((0.209 * s, -0.176, 0.023)), 0.119, 6, t.coat, t.light, t.metal)
    else:
        for j in range(4 if rank else 3):
            a = base + Y * (0.086 * j)
            mid = a + V((s * (0.58 + 0.13 * j), -0.229 + j * 0.226, -0.47))
            tip = base + V(
                (
                    s * (0.54 + 0.193 * j),
                    -1.22 + 0.282 * j if long else -0.903 + 0.33 * j,
                    -0.63 - 0.129 * j,
                )
            )
            ribbon(
                m,
                [a, mid, tip],
                0.201 - j * 0.018,
                X,
                t.dark,
                colors(t.coat, t.light, 0.21 * j),
                t.metal,
            )
            if j == 1:
                drop(m, tip, 0.32, t.light, t.metal)
        if t.form in ("master", "mask", "scale"):
            for j in range(2):
                mid = base + V((s * 0.32, 0.57, -0.112))
                end = base + V((s * (0.663 + 0.186 * j), 1.01 - 0.402 * j, -0.309))
                ribbon(m, [base, mid, end], 0.127, Y, t.coat, t.light, t.metal, stripe=True)
    face = t.host["Mask"]
    if t.form in ("guard", "corpse", "spear", "master"):
        h = V((0.0, 1.933, 0.0))
        high = 0.635 if t.form == "master" else 0.496 if rank else 0.271
        end = h + V((s * 0.408, high, -0.397))
        ribbon(face, [h, h + V((s * 0.141, high, 0.071)), end], 0.068, Z, t.coat, t.light, t.metal)
    # Individual lames and hanging ties on the skirt.
    for j in range(3):
        p = V((s * (0.111 + j * 0.122), 1.018, 0.294 - j * 0.016))
        end = p + V((s * 0.079, -0.787 + j * 0.137, 0.139))
        ribbon(
            t.host["Harness"],
            [p, p.lerp(end, 0.536) + Z * 0.173, end],
            0.109,
            X,
            t.coat,
            t.dark,
            t.metal,
        )
        t.host["Harness"].oval(p + V((0.034 * s, -0.218, 0.137)), 0.028, t.light, GLASS, 5, 3)


def titan(t, s, m):
    giant = t.form == "drum"
    root = V((s * (0.617 if giant else 0.654), 1.587, 0.034))
    m.pivot = root
    arm = t.host["ArmL" if s > 0 else "ArmR"]
    if giant:
        for j in range(3):
            tip = root + V((s * (0.65 + 0.131 * j), 0.79 - 0.289 * j, -0.484))
            ribbon(m, [root, root.lerp(tip, 0.61) + Y * 0.23, tip], 0.132, Y, t.dark, t.coat, t.metal)
        end = root + V((0.664 * s, -0.684, 0.129))
        studded(m, root + X * 0.632 * s, end, 0.043, t.light, t.metal)
        bell(m, end, 0.396, 0xB8322C, t.light, t.metal)
    else:
        # Armoured metacarpals with inlaid knuckles.
        for j in range(3):
            p = V((s * (0.738 + 0.149 * j), 0.906, 0.666))
            tip = p + V((0.041 * s, -0.351, 0.11))
            ribbon(arm, [p, p.lerp(tip, 0.42) + Z * 0.141, tip], 0.101, X, t.dark, t.coat, t.metal)
        base = root + V((s * 0.326, 0.15, 0.36))
        brooch(m, base, 0.25 if t.form != "ape" else 0.219, 8, t.coat, t.light, t.metal)
        for j in range(5):
            top = root + V((s * (0.101 + 0.093 * j), 0.244, 0.142))
            tip = top + V((s * (0.19 + 0.181 * sin(0.69 * j)), 0.263 - 0.207 * j, -0.628))
            ribbon(
                m,
                [top, top.lerp(tip, 0.491) + V((s * 0.174, 0.186, 0.013)), tip],
                0.204,
                Y,
                t.coat,
                t.light if j % 2 == 0 else t.dark,
                t.metal,
            )
        if t.form == "ape":
            for j in range(4):
                d = V((s * (0.296 + 0.113 * j), 0.566 - 0.13 * j, -0.211))
                ribbon(
                    t.host["Mask"],
                    [
                        (0, 1.951, 0.14),
                        V((0, 1.951, 0.14)) + d * 0.67 + Y * 0.282,
                        V((0, 1.951, 0.14)) + d,
                    ],
                    0.124,
                    Y,
                    0xB23F22,
                    0xFCA735,
                    t.metal,
                    stripe=True,
                )
        else:
            drop(m, base - Y * 0.417, 0.383, t.light, t.metal)


def spirit(t, s, m):
    root = V((s * 0.247, 0.071, 0.05))
    m.pivot = root
    # The original central seal rotates in the sagittal plane. The two
    # satellite lanterns swing independently outside its rim.
    width = 1.031 if t.form in ("pearl", "fire", "drum") else 0.922
    y = 0.138 if t.form in ("lantern", "leaves", "crystal", "pearl") else 0.371
    pod = V((s * width, y, 0.058))
    arm = root.lerp(pod, 0.573) + Y * 0.382
    ribbon(m, [root, arm, pod], 0.081, Y, t.dark, t.coat, t.metal)
    studded(m, pod + Y * 0.113, pod - Y * 0.023, 0.026, t.light, t.metal)
    if t.form in ("blades", "crystal", "case"):
        m.tube(
            [pod - Y * 0.514, pod, pod + Y * 0.194, pod + Y * 0.429],
            [0.001, (0.106, 0.047), (0.116, 0.053), 0.002],
            lambda u, v: colors(t.light, t.dark, v),
            GLASS,
            6,
            axis=X,
            smooth=False,
        )
        m.tube([pod - Y * 0.491, pod, pod + Y * 0.405], [0.003, 0.023, 0.003], t.light, LIGHT, 4)
        brooch(m, pod + Z * 0.036, 0.116, 6, t.coat, t.light, t.metal)
    elif t.form in ("lantern", "leaves", "pearl", "fire"):
        for j in range(5):
            a = tau * j / 5
            tip = V((0.211 * cos(a), 0.211 * sin(a), 0.047))
            ribbon(
                m,
                [pod, pod + tip * 0.73 + Z * 0.071, pod + tip],
                0.076,
                V((sin(a), -cos(a), 0.0)),
                t.coat,
                t.light,
                t.metal,
                stripe=True,
            )
        m.oval(pod + Z * 0.093, (0.082, 0.082, 0.069), t.light, LIGHT, 8, 4)
        drop(m, pod - Y * 0.334, 0.263, t.light, t.metal)
    else:
        bell(m, pod, 0.396, t.coat, t.light, t.metal)
    for j in range(2):
        a = pod - Y * 0.13
        b = pod + V((s * (0.117 + 0.16 * j), -0.44, 0.171))
        c = pod + V((s * (0.013 + 0.173 * j), -0.81 + 0.149 * j, -0.191))
        ribbon(m, [a, b, c], 0.06, X, t.coat, t.light, t.metal, stripe=True)


def bird(t, s, m):
    p = V((s * 0.138, -0.08, 0.213))
    m.pivot = p
    kite = t.form == "kite"
    chest = t.host["Chest"]
    for j in range(5):
        root = V((s * 0.12, 0.233 - 0.068 * j, 0.427))
        tip = V((s * (0.361 - 0.046 * j), -0.26 - j * 0.063, 0.307 - j * 0.057))
        ribbon(
            chest,
            [root, root.lerp(tip, 0.46) + Z * 0.173, tip],
            0.086,
            X,
            t.coat,
            t.light if j % 2 else SILVER,
            t.metal,
            stripe=True,
        )
    for j in range(5 if t.boss else 4):
        f = j * 0.221
        end = V((s * (0.38 + 0.986 * f), -0.92 + 0.823 * f, -1.079 + 0.371 * f))
        if kite:
            end.y += 0.29
        mid = p.lerp(end, 0.57) + V((s * 0.198, -0.173, 0.486))
        ribbon(m, [p, mid, end], 0.149, X if j < 2 else Y, t.coat, t.light if j % 2 else t.dark, t.metal)
        m.oval(end.lerp(mid, 0.364) + Z * 0.122, (0.052, 0.079, 0.029), t.light, GLASS, 6, 4)
    if s == 1:
        brooch(chest, (0, 0.109, 0.519), 0.107, 6, t.coat, t.light, t.metal)
    # Small primary tips lift with the actual wing rather than the body.
    wing = t.host["WingL" if s > 0 else "WingR"]
    for j in range(7):
        q = V((s * (0.36 + j * 0.163), 0.096 + 0.073 * j, 0.173 - 0.078 * j))
        end = q + V((s * (0.385 + 0.08 * j), 0.189 + 0.052 * j, -0.35))
        ribbon(
            wing,
            [q, q.lerp(end, 0.617) + Y * 0.097, end],
            0.066,
            Y,
            t.coat,
            colors(t.light, SILVER, 0.28),
            t.metal,
            stripe=True,
        )


def moth(t, s, m):
    bat = t.form == "bat"
    p = V((s * 0.129, -0.019, -0.194))
    m.pivot = p
    layers = 2 if bat else 4 if t.boss else 3
    for j in range(layers):
        mid = p + V((s * (0.521 + 0.109 * j), -0.041 * j, -0.292))
        tip = p + V((s * (0.415 + 0.191 * j), -0.653 + j * 0.172, -0.623 - 0.096 * j))
        ribbon(
            m, [p, mid, tip], 0.158 - j * 0.016, X, t.dark, t.coat if j % 2 == 0 else t.light, t.metal
        )
        if not bat and j % 2 == 0:
            drop(m, tip, 0.231, t.light, t.metal)
    if bat:
        brooch(m, p + V((s * 0.311, -0.216, -0.261)), 0.082, 4, t.dark, t.light, t.metal)
    else:
        w = t.host["WingL" if s > 0 else "WingR"]
        # Scale rows along the leading edge.
        for j in range(6):
            a = V((s * (0.267 + 0.139 * j), 0.141 + 0.127 * j, 0.161 - 0.016 * j))
            b = a + V((s * 0.204, 0.058, -0.371))
            ribbon(
                w,
                [a, a.lerp(b, 0.614) + X * (0.114 * s), b],
                0.064,
                Y,
                t.coat,
                SILVER,
                t.metal,
                stripe=True,
            )


def crawler(t, s, m):
    crab = t.form == "crab"
    scorpion = t.form == "scorpion"
    root = V((s * (0.411 if crab else 0.227), 0.767, -0.139))
    m.pivot = root
    # Functional silhouettes: a crab's coral rack, the sensing comb of a
    # scorpion, or the paired bud-shaped shell of a woodland spider.
    if crab:
        for j in range(4):
            a = j * 0.249
            tip = root + V((s * (0.129 + 0.747 * a), 0.686 - 0.369 * a, -0.542 + 0.599 * a))
            stem = root.lerp(tip, 0.536) + Z * 0.079
            m.tube(
                [root, stem, tip],
                [0.134, 0.067, 0.011],
                lambda u, v: colors(t.coat, t.light, v),
                ENAMEL,
                7,
                smooth=False,
            )
            twig = stem.lerp(tip, 0.868) + V((s * 0.081, 0.049, 0.062))
            m.tube([stem, twig], [0.048, 0.011], t.light, GLASS, 6)
            if j % 2 == 0:
                m.oval(tip, 0.04, t.light, LIGHT, 6, 3)
    else:
        n = 4 if scorpion else 6
        for j in range(n):
            x = 0.341 + 0.309 * sin(pi * j / n)
            h = (0.531 if scorpion else 0.91) - 0.104 * j
            if t.zone == 7:
                h += 0.192 * sin(2.49 * j)
            tip = root + V((s * x, h, -0.579 + 0.181 * j))
            mid = root.lerp(tip, 0.541) + Y * 0.124
            ribbon(
                m,
                [root, mid, tip],
                0.114,
                Y if scorpion else Z,
                t.dark,
                colors(t.coat, t.light, 0.28 if j % 2 else 0.721),
                t.metal,
                stripe=True,
            )
    brooch(m, root + V((s * 0.218, 0.124, 0.251)), 0.123, 6, t.coat, t.light, t.metal)
    head = t.host["Head"]
    start = V((0.177 * s, 0.617, 0.641))
    tip = V((0.491 * s, 0.949, 0.816))
    head.tube([start, start.lerp(tip, 0.54) + Y * 0.134, tip], [0.021, 0.017, 0.009], t.metal, GOLD, 6)
    head.oval(tip, 0.044, t.light, GLASS, 6, 4)


def wyrm(t, s, m):
    p = V((s * 0.214, 1.945, 0.131))
    m.pivot = p
    fiery = t.form == "serpent"
    for j in range(6):
        u = j * 0.186
        tip = p + V((s * (0.517 + 0.307 * sin(pi * u)), 0.166 - 0.802 * u, -0.586 + 0.826 * u))
        mid = p.lerp(tip, 0.623) + V((s * 0.253, -0.054, 0.218))
        ribbon(
            m,
            [p, mid, tip],
            0.179 - 0.043 * u,
            Y,
            t.coat if j % 2 else t.dark,
            t.light if j % 2 else t.coat,
            t.metal,
        )
        if j < 3:
            shimmer = mid.lerp(tip, 0.28) + Z * 0.026
            m.oval(shimmer, 0.052, t.light, GLASS, 6, 3)
    a = p + V((s * 0.181, 0.062, 0.067))
    end = p + V((s * 0.561, -0.817, 0.148))
    m.branch(
        [(*a, 0.041), (*a.lerp(end, 0.47) + X * (0.219 * s), 0.024), (*end, 0.011)], t.metal, GOLD, 5
    )
    if fiery:
        bell(m, end, 0.24, t.coat, t.light, t.metal)
    else:
        drop(m, end, 0.329, t.light, t.metal)
    body = t.host["Chest"]
    for j in range(4):
        root = V((-0.19 + s * 0.13, 1.468 - 0.116 * j, -0.62 - 0.075 * j))
        tip = root + V((0.493 * s, -0.231, -0.454))
        ribbon(
            body,
            [root, root.lerp(tip, 0.52) + Y * 0.296, tip],
            0.164,
            X,
            t.coat,
            t.light,
            t.metal,
            stripe=True,
        )


ART = {
    "beast": beast,
    "bird": bird,
    "moth": moth,
    "knight": knight,
    "titan": titan,
    "crawler": crawler,
    "wisp": spirit,
    "wyrm": wyrm,
}


class Regalia:
    def __init__(self, meshes, name, rig, form, coat, dark, light):
        self.host = {m.name: m for m in meshes}
        self.zone, role = LOCAL[name]
        self.boss = role in (2, 5)
        self.form, self.coat, self.dark, self.light = form, coat, dark, light
        self.metal = GILT if self.zone in (0, 2, 5, 6, 9, 10, 11, 14, 15, 20) else COOL
        self.metal = colors(self.metal, EDGE, 0.38) if self.boss else self.metal
        for s in BOTH:
            part = Carving("FinL" if s == 1 else "FinR")
            ART[rig](self, s, part)
            meshes.append(part)
