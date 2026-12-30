"""Articulated insignia, ritual weapons and crowns for the high courts.

The spindle, outer mandala and moving teeth share an axle behind the
shoulders. Their two rotations have different speeds and a second phase.
"""

from math import sin, cos, tau, pi
from forge import BOTH, Carving, V, X, Y, Z, GOLD, LIGHT, GLASS, SILK, colors, shade
from ornaments import brooch, bell, drop, ribbon, studded, SILVER, COOL
from terrace import GILT, EDGE
from storm_beasts import hoop, ray


def blade(m, p, direction, r, coat, light, metal):
    # Tapered hollow-ground blade in the plane of the star wheel.
    v = direction * r
    side = V((v.y, -v.x, 0))
    m.tube(
        [p - v * 0.16, p, p + v * 0.14, p + v * 0.78, p + v],
        [
            (0.022 * r, 0.025 * r),
            (0.029 * r, 0.024 * r),
            (0.087 * r, 0.026 * r),
            (0.043 * r, 0.016 * r),
            (0.0003, 0.0003),
        ],
        [metal, coat, metal, coat, light],
        GOLD,
        4,
        axis=side,
        smooth=False,
    )
    m.tube(
        [p - v * 0.067 - side * 0.147, p + v * 0.041, p - v * 0.067 + side * 0.147],
        [0.002, 0.031 * r, 0.002],
        metal,
        GOLD,
        4,
        axis=Z,
    )
    m.tube(
        [p + v * 0.095 + Z * r * 0.026, p + v * 0.352 + Z * r * 0.026, p + v * 0.901 + Z * r * 0.009],
        [0.001, 0.021 * r, 0.001],
        light,
        LIGHT,
        4,
        axis=side,
    )


def wheel(meshes, z, coat, dark, light, metal):
    origin = V((0, 1.58, -0.73))
    m = Carving("Mandala", origin)
    inner = Carving("Ephemeris", origin)
    r = [1.06, 1.17, 1.19, 0.97, 1.14, 1.11][z - 15]
    count = [9, 11, 6, 8, 4, 8][z - 15]
    hoop(m, origin, r, 0.036, metal, 64)
    hoop(m, origin, r - 0.098, 0.012, light, 64)
    hoop(inner, origin, r * 0.75, 0.022, metal, 56)
    for i in range(count):
        a = i * tau / count
        v, w = ray(a), ray(a + pi / 2)
        p = origin + v * r
        t = origin + v * r * 0.75
        m.oval(p, (0.069, 0.069, 0.039), light, GLASS, 6, 4)
        if z == 15:
            # Gold lotuses carrying the nine suns.
            brooch(m, p, 0.118, 6, coat, light, metal)
            for s in BOTH:
                ribbon(
                    m,
                    [p + v * 0.044, p + v * 0.286 + w * (0.103 * s), p + v * 0.581],
                    0.086,
                    w,
                    dark,
                    light,
                    metal,
                    stripe=True,
                )
        elif z in (16, 18):
            blade(m, p, v if z == 16 else ray(a + 0.77), 0.68 if i % 2 else 0.94, coat, light, metal)
        elif z in (17, 19):
            # Repeated forked bolts linked by dark thunder drums.
            start = p + v * 0.05
            for s in BOTH:
                zig = [
                    start,
                    start + v * 0.229 + w * 0.271 * s,
                    start + v * 0.192 + w * 0.083 * s,
                    start + v * 0.532 + w * 0.293 * s,
                ]
                m.tube(zig, [0.007, 0.051, 0.035, 0.002], light, LIGHT, 4, axis=Z)
            brooch(m, p, 0.192 if z == 17 else 0.145, 7, dark, light, metal)
            if z == 19:
                m.tube([p + v * 0.074, p + v * 0.719], [0.092, 0.012], metal, GOLD, 6)
        else:
            # Paired red tablets at the compass points carry gold seal cuts.
            base = p + v * 0.226
            m.panel(
                [p - w * 0.142, p + w * 0.142, p + w * 0.142 + v * 0.491, p - w * 0.142 + v * 0.491],
                dark,
                GOLD,
            )
            for j in range(4):
                b = base + v * (0.086 * j - 0.127)
                span = 0.065 + 0.051 * ((i + j) % 2)
                m.tube([b - w * span + Z * 0.011, b + w * span + Z * 0.011], 0.018, light, LIGHT, 5)
            for s in BOTH:
                m.tube([p + w * 0.142 * s, p + w * 0.142 * s + v * 0.491], 0.012, metal, GOLD, 4)
        t1 = origin + ray(a + tau / count) * r * 0.75
        inner.tube([t, t.lerp(t1, 0.51) + Z * 0.081, t1], [0.015, 0.022, 0.015], metal, GOLD, 6)
        drop(inner, t, 0.169, light, metal)
        for n in range(6):
            d = ray(a + tau * n / (count * 6))
            q = origin + d * (r - 0.035)
            inner.tube(
                [q, q - d * (0.091 if n % 3 else 0.164)],
                0.012,
                metal if n % 2 else light,
                GOLD if n % 2 else LIGHT,
                4,
            )
    meshes.extend([m, inner])


def mantle(armor, z, coat, dark, light, metal, major):
    # Two pleated, double-edged panels hang behind the armour and bend around the arms.
    for s in BOTH:

        def pos(u, v):
            w = 0.144 + (0.39 if major else 0.23) * v
            return V(
                (
                    s * (0.133 + 0.421 * v + w * (2 * u - 1)),
                    1.512 - (1.161 + 0.084 * sin(u * pi * 5)) * v,
                    -0.19 - 0.296 * v - 0.031 * cos(u * pi * 8 + v * 4),
                )
            )

        def tint(u, v):
            k = 0.131 + 0.43 * v + 0.138 * cos(8 * pi * u - 3 * v)
            if u <= 0.01 or u > 0.99 or v > 0.964:
                return metal
            if 0.79 < v < 0.85 or 0.382 < v < 0.396:
                return light
            return colors(dark, coat, k)

        armor.patch(12, 18, pos, tint, SILK, flip=s < 0)
        for j in range(2 if major else 1):
            pts = [
                pos(0.5 + (0.25 + j * 0.124) * sin(i * 0.312 * (1 + z % 3)), i / 19) + Z * 0.015
                for i in range(20)
            ]
            armor.tube(pts, 0.008 if j == 0 else 0.005, metal, GOLD, 4)
        drop(armor, pos(0.71, 1.0), 0.11, light, metal)


def invest(meshes, name, place, recipe):
    z, role = place
    rig, form, coat, dark, light = recipe
    parts = {m.name: m for m in meshes}
    major = role == 5 or (role == 2 and z >= 18)
    metal = [GILT, COOL, 0xE6BE82, SILVER, 0xCABFFF, GILT][z - 15]
    if major:
        wheel(meshes, z, coat, dark, light, metal)
    if rig in ("knight", "titan"):
        body = parts["Harness"]
        mask = parts["Mask"]
        if major or role in [2, 4]:
            mantle(body, z, coat, dark, light, metal, major)
        above = 2.058 if rig == "knight" else 2.081
        if major or role == 2:
            brooch(mask, (0, above, 0.327), 0.111, 6 if z in (17, 19) else 5, dark, light, metal)
            for j in range(-3, 4):
                a = V((0.082 * j, above + 0.03, 0.229 - 0.013 * j * j))
                b = a + V((0.041 * j, 0.39 - 0.051 * abs(j), -0.15))
                if z in (16, 18):
                    blade(mask, a, (b - a).normalized(), 0.403 - 0.036 * abs(j), coat, light, metal)
                else:
                    mask.tube([a, b], [0.052, 0.019], metal, GOLD, 6)
                    mask.oval(b, 0.044, light, GLASS, 6, 4)
        for s in BOTH:
            m = parts["ArmL" if s > 0 else "ArmR"]
            a = V((s * 0.672, 1.418, 0.029))
            if rig == "knight":
                a.x = s * 0.55
            if z in (15, 20):
                for j in range(5 if major else 3):
                    v = j * 0.156
                    ribbon(
                        m,
                        [
                            a,
                            a + V((0.168 * s, 0.171, -0.13)),
                            a + V(((0.39 + v * 0.16) * s, 0.294 - 0.363 * v, 0.09 - v)),
                        ],
                        0.082,
                        Y,
                        coat,
                        light,
                        metal,
                        stripe=True,
                    )
                p = a + V((s * 0.097, -0.126, 0.217))
                brooch(m, p, 0.12, 5, dark, light, metal)
                bell(m, p - Y * 0.163, 0.135, coat, light, metal)
                if z == 20 and major and s > 0:
                    # Lacquer-handled brush, white tuft and cinnabar tip.
                    grip = V((0.721, 1.061, 0.573))
                    shaft = V((0.187, 0.967, 0.167))
                    m.tube(
                        [grip - shaft * 0.611, grip + shaft * 0.751, grip + shaft * 0.842],
                        [0.036, 0.048, 0.073],
                        [dark, dark, metal],
                        GOLD,
                        8,
                    )
                    m.tube(
                        [grip + shaft * 0.84, grip + shaft * 0.993, grip + shaft * 1.232],
                        [0.091, 0.08, 0.002],
                        [EDGE, EDGE, 0xFE2016],
                        SILK,
                        9,
                    )
            elif z in (16, 18):
                for j in range(3 if major else 2):
                    base = a + V((s * 0.061 * j, 0, -0.099 * j))
                    blade(
                        m,
                        base,
                        ray((0.522 + 0.323 * j) if s > 0 else pi - 0.522 - 0.323 * j),
                        0.293 + 0.064 * j,
                        coat,
                        light,
                        metal,
                    )
                if major:
                    origin = V((s * 0.742, 1.072, 0.481))
                    blade(m, origin, ray(0.68 if s > 0 else 2.46), 1.176, coat, light, metal)
            else:
                shoulder = a + V((s * 0.081, 0.0, 0.228))
                hoop(m, shoulder, 0.22, 0.032, metal, 20)
                brooch(m, shoulder, 0.161, 6, coat, light, metal)
                for n in range(3):
                    p = shoulder + V((s * 0.124, 0.061 * n, -n * 0.095))
                    m.tube(
                        [
                            p,
                            p + V((s * 0.312, 0.154, 0)),
                            p + V((s * 0.213, 0.146, 0)),
                            p + V((s * 0.373, 0.397, 0)),
                        ],
                        [0.068, 0.039, 0.019, 0.001],
                        light,
                        LIGHT,
                        5,
                    )
                if major and s > 0:
                    hand = V((0.926, 0.802, 0.157))
                    hoop(m, hand, 0.283, 0.04, light, 20)
                    for j in range(6):
                        q = hand + ray(tau * j / 6) * 0.28
                        m.oval(q, 0.061, metal, GOLD, 8, 4)
    elif rig == "beast":
        m = parts["Head"]
        for s in BOTH:
            p = V((s * 0.218, 1.367, 0.771))
            for j in range(3):
                q = p + V((s * (0.272 + 0.091 * j), 0.641 - 0.098 * j, -0.266 * j))
                m.tube(
                    [p, p.lerp(q, 0.491) + Z * 0.113, q],
                    [0.082, 0.06, 0.001],
                    metal if j == 1 else coat,
                    GOLD,
                    7,
                )
            bell(parts["Chest"], (s * 0.461, 0.871, 0.516), 0.223, dark, light, metal)
    elif rig == "bird":
        for s in BOTH:
            m = parts["Head"]
            a = V((0.074 * s, 0.581, 0.463))
            for j in range(3):
                ribbon(
                    m,
                    [
                        a,
                        a + V((0.163 * s, 0.307, -0.193)),
                        a + V((0.247 * s, 0.328 - 0.086 * j, -0.644 + 0.18 * j)),
                    ],
                    0.049,
                    Y,
                    coat,
                    light,
                    metal,
                    stripe=True,
                )
    elif rig == "wisp":
        m = parts["Halo"]
        for j in range(3 + z % 4):
            a = tau * j / (3 + z % 4)
            if z in [16, 18]:
                blade(m, ray(a) * 0.384, ray(a + 0.39), 0.427, coat, light, metal)
            else:
                brooch(m, ray(a) * 0.406, 0.086, 5, coat, light, metal)
    else:
        for s in BOTH:
            bell(parts["Jaw"], (0.254 * s, 1.718, 0.614), 0.216, coat, light, metal)
