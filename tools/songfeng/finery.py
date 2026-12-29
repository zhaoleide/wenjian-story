"""An embroidered yunjian, trailing pibo, comb and loose locks for the native rig.

Coordinates and bindings follow the original heroine. Both sides of a ribbon
share one set of control points, even for its narrow gilt border and motifs.
"""

from math import asin, sin, cos, pi, tau
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from wardrobe import OUT, Workshop, SIDES, skeleton, pack
from weave import chain, curve, mix, colors, samples
from attire import trunk, bodice
from forms import choreograph
import bpy

BRASS = 0xB36927
GILT = 0xF0BD72
LIGHT = 0xFFEDBD
BLUE = 0x0F4152
JADE = 0x168B8B
MINT = 0x9CEADA
DARK = 0x151427


def hair(h):
    def tail(t):
        return chain(
            t,
            (0, "Head"),
            (0.115, "Ponytail1"),
            (0.32, "Ponytail2"),
            (0.55, "Ponytail3"),
            (0.71, "Ponytail4"),
            (0.93, "Ponytail5"),
        )

    for d, k in SIDES:
        # A pair of fine, curved strands at each temple. Leave the eye,
        # forehead mark and hanging earrings in the negative space.
        def bind(t):
            return chain(t, (0.31, "Head"), (0.72, "Tress" + k))

        for j in range(4):
            offset = (j - 1.5) * 0.0031
            width = [0.00108, 0.00357, 0.00156, 0.00068][j]
            line = [
                (d * 0.11, 2.184, 0.048, 0.003),
                (d * (0.117 + offset), 2.122, 0.094, width * 1.38),
                (d * (0.115 + offset), 2.069, 0.093, width),
                (d * (0.119 + offset * 2.4), 2.009, 0.084, width * 0.79),
                (d * (0.128 + offset * 3), 1.933, 0.102, width * 0.68),
                (d * (0.134 + offset * 3.8), 1.863, 0.136, width * 0.59),
                (d * (0.154 + offset * 2), 1.806 - offset * 4, 0.159, width * 0.47),
                (d * (0.137 + offset * 1.2), 1.744 - offset * 5 + d * 0.016, 0.187, width * 0.32),
                (d * (0.123 - offset), 1.709 + offset * 6 + d * 0.023, 0.206, 0.00008),
            ]
            if j == 3:
                line = line[:6] + [(d * 0.158, 1.848, 0.165, 0.00012)]
            h.strand(
                line,
                lambda u, v: colors(0x171428, 0x49435C, 0.21 + 0.25 * cos(u * tau) + 0.37 * v),
                bind,
                6 if j == 1 else 4,
                4,
                0.53,
            )
        # Every section bows independently around the volume of the original
        # tail. Break up the solid contour with longer S-shaped tapering ends.
        for j in range(8):
            r = [0.014, 0.011, 0.009, 0.008, 0.0047, 0.0027, 0.0019, 0.0011][j]
            s = j / 7
            a = 2.4 * j + d * 0.7
            b = cos(a)
            flip = d * sin(a)
            length = 0.103 * sin(a * 0.76) - 0.085 * s
            path = [
                (d * (0.018 + 0.005 * j), 2.286, -0.179, r * 0.57),
                (d * 0.051, 2.139, -0.311 - 0.023 * b, r * 0.78),
                (0.018 + d * (0.026 + 0.087 * s), 2.025, -0.397 + 0.061 * s, r),
                (-0.028 + d * (0.075 + 0.141 * s + 0.026 * b), 1.698, -0.451 + 0.117 * s, r * 1.17),
                (
                    0.051 + d * (0.063 + 0.167 * s - 0.04 * flip),
                    1.381,
                    -0.552 + 0.08 * s + 0.072 * b,
                    r * 0.96,
                ),
                (
                    -0.021 + d * (0.083 + 0.113 * s - 0.032 * b),
                    1.062,
                    -0.627 + 0.063 * s - 0.084 * flip,
                    r * 0.69,
                ),
                (
                    -0.107 + d * (0.053 + 0.182 * s + 0.067 * b),
                    0.88 + length * 0.35,
                    -0.743 + 0.059 * s - 0.079 * b,
                    r * 0.34,
                ),
                (
                    -0.077 + d * (0.049 + 0.234 * s + 0.069 * b),
                    0.721 + length,
                    -0.815 + 0.054 * s + 0.06 * flip,
                    0.00009,
                ),
            ]

            def pigment(u, v):
                return colors(
                    DARK,
                    0x3D394E,
                    0.085 + 0.172 * b + 0.188 * cos(tau * u) + 0.12 * v + 0.18 * sin(21 * v + a),
                )

            def knot(v):
                return tail(
                    curve([(0,), (0.106,), (0.2,), (0.4,), (0.6,), (0.8,), (0.936,), (1,)], v)[0]
                )

            h.strand(path, pigment, knot, 6 if j < 4 else 4, 5, 0.37, (0.76, 0.18, d * 0.43))


def brooch(p, center, size, bone, back=False):
    # Two rows of enamel lotus petals and a cabochon. Petals have a crease
    # down the middle so the metal catches the light as the head turns.
    x, y, z = center
    face = -1 if back else 1
    for row in range(2):
        for j in range(6):
            a = (j + row * 0.5) * tau / 6

            def petal(u, t):
                reach = size * (1.0 - 0.31 * row) * t
                w = size * (0.246 - 0.047 * row) * (0.006 + sin(t * pi) ** 0.65) * (2 * u - 1)
                rise = size * (0.071 * row + 0.212 * sin(t * pi) + 0.126 * abs(2 * u - 1))
                pt = (x + reach * sin(a) + w * cos(a), y + reach * cos(a) - w * sin(a), z + face * rise)
                edge = u in (0.0, 1.0) or t == 1.0
                colour = LIGHT if edge else (colors(BRASS, GILT, t) if row else colors(BLUE, MINT, t))
                return pt, colour, bone

            p.grid(4, 6, petal)
    p.bead((x, y, z + face * size * 0.32), (size * 0.255, size * 0.255, size * 0.141), GILT, bone, 10, 5)
    p.bead(
        (x, y, z + face * size * 0.418), (size * 0.167, size * 0.167, size * 0.113), JADE, bone, 10, 6
    )
    p.bead(
        (x - size * 0.063, y + size * 0.074, z + face * size * 0.509),
        (size * 0.042,) * 3,
        LIGHT,
        bone,
        6,
        4,
    )


def comb(p):
    brooch(p, (0.0, 2.277, -0.276), 0.066, "Head", True)
    for d, k in SIDES:
        # Curved kingfisher feather blades behind the knot.
        for j, (span, h) in enumerate([(0.123, 0.073), (0.176, 0.039), (0.161, 0.002), (0.122, -0.016)]):

            def leaf(u, v):
                q = 2 * u - 1
                w = q * 0.021 * (sin(pi * v) ** 0.81 + 0.001)
                pt = (
                    d * (0.009 + v * span + w * h * 4.0),
                    2.275 + h * v + sin(pi * v) * (0.032 - 0.01 * j) - w,
                    -0.273 + 0.083 * v * v - 0.022 * sin(v * pi) + 0.008 * abs(q),
                )
                tone = (
                    GILT if u in (0.0, 1.0) else colors(BLUE, JADE if j % 2 else MINT, 0.21 + 0.77 * v)
                )
                return pt, tone, "Head"

            p.grid(6, 11, leaf)
            p.line([leaf(0.5, i / 10)[0] for i in range(11)], 0.0016, LIGHT, "Head", 4)

        # A short articulated pearl chain sweeps down across the tied hair.
        def follow(v):
            return chain(v, (0.0, "Head"), (0.57, "Ponytail1"), (1.0, "Ponytail2"))

        points = samples(
            [
                (0.141, 2.298, -0.207),
                (0.113, 2.209, -0.292),
                (0.075, 2.155, -0.374),
                (0.013, 2.144, -0.391),
            ],
            5,
        )
        p.line([(d * x, y, z) for x, y, z in points], 0.00183, GILT, follow, 5)
        for i in (2, 5, 9, 12):
            x, y, z = points[i]
            p.bead((d * x, y, z), (0.0053,) * 3, LIGHT, follow(i / 15), 7, 4)
        for i in range(2):
            x = 0.135 + 0.023 * i
            line = [
                (d * x, 2.302, -0.211 + i * 0.036),
                (d * (x + 0.026), 2.23, -0.219 + i * 0.036),
                (d * (x + 0.031), 2.134 - 0.037 * i, -0.227 + i * 0.039),
            ]
            p.line(line, 0.00165, GILT, "Head", 5, 4)
            x, y, z = line[-1]
            p.bead((x, y, z), (0.008,) * 3, LIGHT, "Head", 8, 5)
            p.strand(
                [(x, y - 0.002, z, 0.0014), (x, y - 0.039, z, 0.012), (x, y - 0.047, z, 0.002)],
                JADE,
                "Head",
                9,
                3,
            )
    brooch(p, (0.012, 2.137, -0.393), 0.036, "Ponytail1", True)
    p.strand(
        [
            (0.012, 2.129, -0.397, 0.001),
            (0.012, 2.095, -0.414, 0.016),
            (0.012, 2.082, -0.419, 0.012),
            (0.012, 2.079, -0.421, 0.001),
        ],
        lambda u, v: colors(0x1D777D, 0xCCFFE9, 0.22 + 0.19 * cos(u * tau) + 0.55 * v),
        "Ponytail1",
        9,
        3,
    )


def yoke(p):
    gold = p
    # The shoulder piece follows the outline of the bodice. The scalloped
    # lower edge dips over the collar bones, leaving the crossed lapels open.
    for d, k in SIDES:

        def point(u, v):
            low = (
                1.762
                - 0.058 * (0.5 + 0.5 * cos(3 * tau * u))
                - 0.038 * (1 - u) ** 4
                + 0.031 * sin(u * pi)
            )
            y = mix(low, 1.844 - 0.013 * u, v)
            rx, rz, cz = bodice(y)
            rosette = 0.0045 * cos(17 * pi * u) * (1 - v) ** 2
            r = 0.016 + 0.013 * (1 - v) ** 2 + rosette
            bias = asin(min(0.898, (0.075 - 0.015 * sin(pi * v)) / (rx + r)))
            a = mix(bias, 2.668, u)
            x = (rx + r + 0.037 * sin(a) ** 5 * (1 - v)) * sin(a)
            z = cz + (rz + r) * cos(a)
            return (d * x, y, z), trunk(y)

        def panel(u, v):
            at, bone = point(u, v)
            c = colors(
                0x083543,
                0x1A726D,
                0.188 + 0.32 * v + 0.281 * cos(6 * pi * u) + 0.09 * sin(tau * (8 * u - 2 * v)),
            )
            return at, c, bone

        p.grid(39, 12, panel)
        for edge in [0.0, 1.0]:
            gold.line([point(edge, j / 14)[0] for j in range(15)], 0.00247, GILT, "Chest", 4)
        for line in [0.0, 0.111, 1.0]:
            gold.line(
                [point(i / 48, line)[0] for i in range(49)],
                0.0029 if line == 0 else 0.00138,
                LIGHT if line != 0 else GILT,
                lambda u: point(u, line)[1],
                4,
            )
        for j in range(5):

            def position(v):
                u = 0.2 * (j + v)
                x, y, z = point(u, 0.23 + 0.283 * sin(pi * v))[0]
                return x + d * 0.0024 * sin(u * pi), y, z + 0.003 * cos(u * pi)

            gold.line([position(i / 14) for i in range(15)], 0.00164, GILT, "Chest", 4)
            x, y, z = position(0.5)
            gold.bead(
                (x, y - 0.016, z + 0.004 * cos(j * 0.651)),
                (0.0042, 0.0097, 0.0051),
                LIGHT,
                "Chest",
                7,
                4,
                d * 0.29,
            )
        x, y, z = point(0.102, 0.421)[0]
        brooch(gold, (x, y, z + 0.016), 0.031, "Chest")
        for i in range(4):
            u = 0.02 * i + 0.065
            x, y, z = point(u, 0.017)[0]
            fall = 0.039 - 0.008 * i
            gold.line([(x, y, z), (x, y - fall, z + 0.015)], 0.00127, BRASS, "Chest", 4)
            gold.bead((x, y - fall, z + 0.015), (0.00398, 0.0067, 0.00421), LIGHT, "Chest", 6, 4)


def veil(p):
    gold = p
    # Each silk band describes a folded, tapering arc. Weave the two border
    # cords and the three feather motifs directly into the same sweep.
    for d, k in SIDES:

        def pin(v):
            return chain(v, (0, "Hips"), (0.139, "Sash1" + k), (0.38, "Sash2" + k), (0.727, "Sash3" + k))

        profile = [
            (0.139, 1.421, -0.033, 0.021, -0.87),
            (0.228, 1.309, -0.119, 0.063, -0.59),
            (0.289, 1.132, -0.163, 0.087, -0.47),
            (0.309, 0.961, -0.286, 0.082, -0.311),
            (0.359, 0.821, -0.496, 0.094, 0.16),
            (0.448, 0.758, -0.698, 0.115, 0.97),
            (0.534, 0.669, -0.879, 0.112, 1.72),
            (0.601, 0.638 + d * 0.045, -1.026, 0.084, 2.31),
            (0.673, 0.686 + d * 0.073, -1.131, 0.049, 3.45),
            (0.761, 0.718 + d * 0.084, -1.225, 0.001, 3.9),
        ]

        def coords(u, v):
            x, y, z, w, a = curve(profile, v)
            w *= 0.55 + 0.15 * sin(pi * v)
            s = u * 2 - 1
            fold = 0.09 * sin(4 * pi * u + v * 6) + 0.07 * sin(pi * u)
            # Rotating the section towards the viewer keeps the fold visible
            # from behind while preserving volume in profile.
            x += w * (s * cos(a) - fold * sin(a))
            y += w * (s * sin(a) + fold * cos(a)) + 0.021 * sin(13 * v + d) * v
            z += w * (0.75 * s * cos(v * 4.8) + fold) - 0.018 * s * v
            return d * x, y, z

        def ribbon(u, v):
            col = colors(
                0x0B3747,
                0x209989,
                0.108 + 0.38 * v + 0.22 * sin(pi * u) + 0.146 * cos(4 * pi * u + 6 * v),
            )
            col = colors(col, 0xD6F8ED, 0.58 * v**4 + 0.094 * sin(12 * v))
            return coords(u, v), col, pin(v)

        p.grid(12, 45, ribbon)
        for u in (0.0, 0.086, 0.926, 1.0):
            gold.line(
                [coords(u, i / 54) for i in range(55)],
                0.0026 if u in (0.0, 1.0) else 0.0014,
                GILT if u in (0.0, 1.0) else LIGHT,
                pin,
                4,
            )
        for j in range(6):
            direction = 1 if j % 2 else -1

            def at(t):
                v = 0.358 + 0.086 * j + t * 0.129
                u = 0.504 + direction * (0.286 * sin(pi * t) + 0.043 * t)
                x, y, z = coords(u, v)
                return (x, y, z - 0.0041)

            gold.line(
                [at(i / 12) for i in range(13)],
                0.00213,
                LIGHT,
                lambda t: pin(0.358 + 0.086 * j + t * 0.129),
                4,
            )
            x, y, z = at(0.54)
            gold.bead((x, y, z), (0.0065,) * 3, GILT, pin(0.358 + 0.086 * j + 0.0697), 6, 4)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    actor = skeleton()
    parts = Workshop()
    hair(parts["Frostlocks"])
    comb(parts["Kingfisher"])
    yoke(parts["CloudYoke"])
    veil(parts["SilkVeil"])
    for part in parts.values():
        print(part.name, len(part.coords))
        part.emit(actor)
    OUT.mkdir(parents=True, exist_ok=True)
    choreograph(actor)
    path = OUT / "Finery.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        export_yup=True,
        export_skins=True,
        export_vertex_color="MATERIAL",
        export_rest_position_armature=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=False,
        export_optimize_animation_size=True,
        export_anim_slide_to_zero=True,
        export_frame_range=False,
        export_cameras=False,
        export_lights=False,
    )
    pack(path)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "Finery.blend"), compress=True)


if __name__ == "__main__":
    build()
