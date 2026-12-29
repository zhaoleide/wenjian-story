"""Half-up style and filigree. The roots and comb follow a first set of
rings on the cranium. The back and free hair use a second UV chart."""

from math import asin, cos, pi, sin, sqrt
from face import CX, CHIN, PIXEL, table, uv
from weave import GOLD, LIGHT, SIDES, clamp, colors, mix, samples


def height(y):
    return 1.938 + (CHIN - y) * PIXEL


# Scanline, exposed forehead, half breadth of the coiffure,
# front and side depths. Lower rings slip behind the outer ear.
RINGS = samples(
    [
        (-157, 0, 12, -0.036, -0.038),
        (-135, 0, 147, 0.031, -0.036),
        (-76, 0, 234, 0.087, -0.03),
        (-22, 0, 286, 0.125, -0.029),
        (0, 0, 292, 0.141, -0.029),
        (64, 0, 321, 0.16, -0.027),
        (138, 0, 339, 0.174, -0.027),
        (233, 0, 376, 0.178, -0.027),
        (282, 0, 379, 0.174, -0.028),
        (303, 106, 379, 0.173, -0.028),
        (328, 167, 377, 0.169, -0.028),
        (355, 190, 375, 0.165, -0.03),
        (400, 223, 373, 0.163, -0.038),
        (461, 246, 371, 0.157, -0.045),
        (510, 261, 364, 0.145, -0.053),
        (564, 271, 342, 0.112, -0.07),
        (596, 278, 329, 0.064, -0.081),
        (649, 257, 283, 0.012, -0.104),
        (708, 222, 245, -0.052, -0.124),
    ],
    3,
)


def front(d, y, u):
    start, radius, z0, side = table(RINGS, y)
    angle = mix(asin(clamp(start / radius)), pi / 2, u)
    x = radius * sin(angle)
    flow = angle + 0.265 * sin((y + 70) * 0.008) * (0.36 + 0.68 * angle)
    relief = 0.0033 * sin(21 * flow) + 0.002 * sin(47 * flow) + 0.0014 * cos(60 * flow)
    relief *= clamp((y + 157) / 118) * clamp((640 - y) / 145)
    return (x * d * PIXEL, height(y), side + (z0 - side) * cos(angle) + relief), x


def trim_depth(d, x, y):
    start, radius, z0, side = table(RINGS, y)
    return side + (z0 - side) * sqrt(max(0.01, 1 - (x / radius) ** 2))


def crest(w):
    root = w['Hairline']
    lock = w['Locks']
    for d, k in SIDES:
        limit = 0.739

        # A true three-dimensional volume. Only the front fan uses the
        # portrait chart, so the paint stops naturally behind each temple.
        def facing(u, v):
            y = front_rows[round(v * (len(front_rows) - 1))]
            p, x = front(d, y, u * limit)
            # Source hair on the darker left extends farther than the ribbon.
            # Hide the far temple under the ear instead of projecting the ear twice.
            tx = x
            ty = y
            if d > 0 and x > 224:
                tx = 224 + 0.888 * (x - 224)
            if y > 496:
                ty = mix(ty, 476, clamp((x - 265) / 41) * clamp((y - 496) / 31))
                tx = mix(tx, 282 + (x - 276) * 0.7, clamp((y - 500) / 43))
            tx = min(tx, 369)
            return p, 0xFFFFFF, 'Head', uv(CX + d * tx, ty)

        front_rows = [0] + [r[0] for r in RINGS if r[0] > 0]
        root.grid(30, len(front_rows) - 1, facing, flip=d > 0)

        # Near the silhouette a frontal texture would turn the tiara into
        # horizontal streaks. Sweep the side chart around to the nape using
        # a second strip of dark hair, with relief following the brushwork.
        def side_chart(u, v):
            y, start, radius, z0, side = RINGS[round(v * (len(RINGS) - 1))]
            base = mix(asin(clamp(start / radius)), pi / 2, limit)
            a = mix(base, pi, u)
            curve = sin(pi * u) ** 0.78
            t = (y + 157) / 865
            fall = clamp((t - 0.17) / 0.44)
            pull = curve * (0.115 + 0.19 * fall) * clamp(t * 2.77) * clamp((1 - t) * 3.2)
            h = height(y) + 0.044 * pull - 0.014 * sin(u * pi * 2) * sin(t * pi)
            wave = sin(37 * t + 6 * u) + 0.74 * sin(73 * t + 10 * u) + 0.34 * cos(118 * t)
            inc = curve * (0.0019 * wave + 0.0027)
            x = d * (radius * PIXEL + inc) * sin(a)
            z = side + (z0 - side + inc) * cos(a)
            z += (front(d, y, limit)[0][2] - (side + (z0 - side) * cos(base))) * clamp(1 - u * 7)
            # Round the volume at the occiput and turn in at the nape.
            nape = clamp((y - 478) / 230) ** 1.5 * clamp(u * 5)
            h -= 0.106 * nape * (0.4 + 0.6 * u)
            z = mix(z, -0.061 - 0.012 * u, nape * 0.884)
            x *= 1 - 0.29 * nape
            return (x, h, z), 0xFFFFFF, 'Head', (t * 2.24 + 0.38 * pull, 1 - u)

        lock.grid(24, len(RINGS) - 1, side_chart, flip=d > 0)
        # Blend the two charts at the temple with tapered comb strokes.
        for i in range(10):
            path = []
            for j in range(9):
                u = j / 8
                r = sin(u * pi)
                v = 0.26 + 0.047 * i - 0.103 * u + 0.057 * r
                y = RINGS[round(v * (len(RINGS) - 1))][0]
                x, h, z = (
                    front(d, y, limit - 0.142 + 0.442 * u)[0] if u < 0.323 else side_chart((u - 0.323) * 0.61, v)[0]
                )
                path.append((x + d * (0.003 * r - 0.002 * (1 - r)), h, z, 0.00012 + 0.0047 * r))
            lock.strand(path, 0xFFFFFF, 'Head', 4, 1, 0.54, (0, 1, 0))
        # Narrow flyaways follow grooves on the side of the bun. Keep the
        # fan rooted just beneath the surface at both ends.
        for i in range(8):
            path = []
            for j in range(11):
                u = 0.52 * j / 10
                v = 0.37 + 0.065 * i + 0.03 * sin(pi * j / 10)
                x, y, z = side_chart(u, v)[0]
                h = sin(j * pi / 10)
                dx = 0.0017 * h - 0.006 * (1 - h)
                path.append((x + d * dx, y, z, 0.00024 + 0.003 * h))
            lock.strand(path, 0xFFFFFF, 'Head', 5, 1, 0.61, (0, 1, 0))
        # Gold scale and bud ornaments carry the diadem round the temple.
        piece = w['Ornaments']
        side = []
        for j in range(10):
            v = j / 9
            y = 104 + 135 * v
            x = table(RINGS, y)[1] * PIXEL
            a = 0.756 + 1.42 * v
            z = table(RINGS, y)[3]
            depth = table(RINGS, y)[2] - z
            side.append((d * (x + 0.011) * sin(a), height(y) + 0.006 * sin(v * pi), z + (depth + 0.011) * cos(a)))
        piece.line(side, 0.0016, LIGHT, 'Head', 5, 3)
        for j in [1, 3, 5, 7]:
            x, y, z = side[j]
            for sign in [-1, 1]:
                piece.strand(
                    [
                        (x, y, z, 0.001),
                        (x + d * 0.0015, y + 0.009 * sign, z - 0.008, 0.0042),
                        (x + d * 0.0021, y + 0.01 * sign, z - 0.018, 0.0001),
                    ],
                    LIGHT,
                    'Head',
                    6,
                    3,
                )
            piece.bead((x + d * 0.002, y, z), (0.0046, 0.0046, 0.0046), GOLD, 'Head', 7, 4)
        top = [r[0] for r in RINGS if r[0] <= 0]

        def cap(u, v):
            y = top[round(v * (len(top) - 1))]
            return front(d, y, u * limit)[0], 0xFFFFFF, 'Head', (u, v)

        lock.grid(22, len(top) - 1, cap, flip=d > 0)
    ornaments(w)
    for d, k in SIDES:
        earring(w, d, k)


def ornaments(w):
    m = w['Ornaments']

    def jewel(p, r, c=LIGHT, n=8):
        m.bead(p, (r, r, r), c, 'Head', n, 5)

    # Petals are arched above the comb. The chains and drops are separate,
    # so their silhouettes survive rotation into profile.
    for d, k in SIDES:
        for j in range(3):
            path = []
            for i in range(5):
                t = i / 4
                x = 44 + 68 * j + t * 115
                y = 12 + 22 * j - t * (68 - 23 * j) - 37 * sin(t * pi)
                z = trim_depth(d, x, y) + 0.01 + sin(t * pi) * 0.014
                path.append((x * d * PIXEL, height(y), z, 0.00034 + 0.011 * max(0, sin(pi * t)) ** 0.77))
            m.strand(path, LIGHT, 'Head', 6, 2, 0.48, (0, 1, 0))
            m.strand([(x, y, z + 0.0038, r * 0.75) for x, y, z, r in path], 0x278B99, 'Head', 6, 2, 0.47, (0, 1, 0))
    for i in range(-2, 3):
        points = []
        for j in range(7):
            t = j / 6
            x = 0.032 * i * t
            y = 2.338 + (0.085 - 0.023 * abs(i)) * t
            z = 0.129 - 0.163 * t + 0.022 * sin(pi * t)
            points.append((x, y, z, 0.0004 + 0.013 * max(0, sin(pi * t)) ** 0.93))
        m.strand(points, LIGHT, 'Head', 6, 2, 0.41)
        m.strand([(x, y + 0.0023, z + 0.0036, r * 0.72) for x, y, z, r in points], 0x319096, 'Head', 6, 2, 0.49)
    # A raised flower centred over the brow.
    for i in range(8):
        a = i * pi * 0.25
        x, y = sin(a), cos(a)

        def petal(u, v):
            span = 20 * max(0.001, sin(v * pi)) ** 0.93 * (u * 2 - 1)
            dx = 58 * x * v + span * y
            ty = 42 - 58 * y * v + span * x
            z = trim_depth(1, dx, ty) + 0.011 + 0.012 * sin(pi * v) * (0.41 + sin(u * pi) * 0.59)
            p = (dx * PIXEL, height(ty), z)
            c = colors(0xC07B3B, 0xFFF1BC, clamp(0.37 + sin(u * pi) * 0.68 + 0.23 * cos(pi * v)))
            return p, c, 'Head'

        m.grid(4, 7, petal)
    jewel((0, height(39), 0.184), 0.006, 0x2BA6A5, 10)


def earring(w, d, k):
    # Trace the rising and falling edges of the two small pendants.
    for brow in (True, False):
        if brow and d < 0:
            continue
        anchor = 'Head' if brow else 'Pendant' + k
        cx = 630.5 if brow else (357 if d < 0 else 901)
        x = (cx - CX) * PIXEL

        def z_at(y):
            return trim_depth(1, 0, y) + 0.008 if brow else 0.029 + 0.000092 * (y - 725)

        start, end = (70, 129) if brow else (722, 833)
        metal = w['Ornaments']
        metal.line([(x, height(start), z_at(start)), (x, height(end), z_at(end))], 0.00141, GOLD, anchor, 5, 3)
        for i, y in enumerate([100, 113] if brow else [728, 751, 776, 793, 805]):
            r = 0.0023 if i % 2 else 0.0031
            metal.bead((x, height(y), z_at(y)), (r, r, r), LIGHT, anchor, 7, 4)
        if not brow:
            for side in [-1, 1]:
                metal.strand(
                    [
                        (x, height(775), 0.034, 0.0007),
                        (x + side * 0.004, height(760), 0.036, 0.0039),
                        (x + side * 0.008, height(752), 0.035, 0.0004),
                    ],
                    LIGHT,
                    anchor,
                    6,
                    3,
                )
        rows = samples(
            [(113, 1), (128, 8), (136, 9), (145, 4), (147, 0.1)]
            if brow
            else [(806, 1), (824, 8), (844, 12), (857, 10), (864, 4), (866, 0.1)],
            3,
        )

        def drop(u, v):
            y, r = rows[round(v * (len(rows) - 1))]
            a = u * 2 * pi
            point = (x + r * PIXEL * sin(a), height(y), z_at(y) + 0.001 + PIXEL * r * cos(a))
            return point, 0xFFFFFF, anchor, uv(cx + r * sin(a), y)

        w['JadeDrop'].grid(10, len(rows) - 1, drop, True, flip=True)
