"""Red-crowned crane, wingspan 2.37 m. Shoulders and wrists have separate pivots."""

from math import pi, sin
from forge import Carving, PAINT, INK, BOTH, Y, Z, V, colors, shade, mix

SNOW = 0xFFF7DD
SILVER = 0xB3CBD9
BLACK = 0x1C2030
JET = 0x303243
RED = 0xE23C28


def quill(m, base, tail, width, hue, sign=1, curl=0.0):
    base, tail = V(base), V(tail)
    vec = tail - base
    normal = V((-vec.z, 0, vec.x)).normalized()

    def surface(u, t):
        feather = width * (0.18 + 0.82 * sin(pi * (0.041 + 0.953 * t)) ** 0.82)
        lift = 0.142 * feather * (1.0 - abs(2 * u - 1.0)) - curl * t * t
        return base + vec * t + normal * feather * (u - 0.5) + Y * lift

    m.patch(
        2,
        4,
        surface,
        lambda u, t: shade(hue, 0.76 + 0.227 * t + 0.101 * sin(pi * u)),
        PAINT,
        ao=lambda u, t: 0.773 + 0.22 * t,
        flip=sign < 0,
    )


def wing(sign, label):
    joint = V((sign * 0.103, 0.038, 0.094))
    wrist = V((sign * 0.582, 0.073, 0.135))
    arm = Carving("Wing" + label, joint)
    hand = Carving("Fan" + label, wrist)
    # Lift is carried by the upper arm and the long, darker secondary feathers.
    arm.tube(
        [joint, (sign * 0.339, 0.052, 0.011), wrist],
        [(0.152, 0.064), (0.164, 0.059), (0.092, 0.039)],
        SNOW,
        PAINT,
        9,
        axis=Z,
    )
    for j in range(12):
        t = j / 11
        at = joint.lerp(wrist, t)
        at.z -= 0.089 * sin(t * pi)
        end = V((sign * (0.104 + 0.566 * t), 0.007, -0.509 + 0.273 * t * t))
        quill(arm, at, end, 0.127, colors(BLACK, JET, t), sign, 0.014)
        tip = at.lerp(end, 0.58) + Y * 0.029
        quill(arm, at + Y * 0.046, tip, 0.125, colors(SILVER, SNOW, t), sign)
    hand.tube(
        [wrist, (sign * 0.744, 0.069, 0.092), (sign * 0.85, 0.047, 0.043)],
        [(0.084, 0.034), (0.087, 0.028), (0.052, 0.016)],
        SNOW,
        PAINT,
        8,
        axis=Z,
    )
    for j in range(12):
        t = j / 11
        at = wrist + V((sign * 0.143 * t, 0.013 - 0.014 * t, -0.049 * t))
        # Outer primaries fan apart in the airstream.
        x = 0.532 + 0.687 * sin(1.667 * t)
        z = -0.239 + 0.409 * t * t - 0.118 * sin(pi * t)
        quill(
            hand, at, (sign * x, 0.079, z), 0.138 - 0.044 * t, colors(0xBBC0C8, SNOW, t), sign, 0.077 * t
        )
        if j % 2 == 0:
            quill(hand, at + Y * 0.023, (sign * mix(x, 0.639, 0.51), 0.093, z * 0.562), 0.148, SNOW, sign)
    return [arm, hand]


def crane():
    body = Carving("WhiteCrane")
    body.oval((0, 0, -0.046), (0.167, 0.145, 0.386), lambda u, v: colors(SILVER, SNOW, v), PAINT, 13, 8)
    body.branch(
        [
            (0, 0.024, 0.172, 0.098),
            (0, 0.001, 0.282, 0.078),
            (0, 0.003, 0.433, 0.048),
            (0, 0.038, 0.689, 0.043),
            (0, 0.052, 0.818, 0.056),
        ],
        BLACK,
        PAINT,
        9,
        2,
    )
    body.tube(
        [(0, 0.081, 0.18), (0, 0.054, 0.315), (0, 0.039, 0.453), (0, 0.073, 0.684), (0, 0.108, 0.817)],
        [0.065, 0.046, 0.027, 0.026, 0.035],
        SNOW,
        PAINT,
        7,
    )
    body.oval((0, 0.077, 0.852), (0.071, 0.066, 0.114), BLACK, PAINT, 10, 6)
    body.oval((0, 0.126, 0.869), (0.058, 0.031, 0.081), RED, INK, 9, 5)
    body.tube(
        [(0, 0.067, 0.909), (0, 0.068, 0.972), (0, 0.054, 1.187)],
        [0.047, 0.029, 0.002],
        [0xA28A53, 0xDAC487, 0x56463F],
        PAINT,
        7,
    )
    for sign in BOTH:
        body.oval((sign * 0.061, 0.081, 0.891), 0.014, 0xF9B341, PAINT, 6, 4)
        body.oval((sign * 0.072, 0.081, 0.896), 0.008, BLACK, PAINT, 6, 3)
        body.tube(
            [
                (sign * 0.047, -0.033, -0.137),
                (sign * 0.067, -0.083, -0.419),
                (sign * 0.042, -0.143, -0.738),
                (sign * 0.036, -0.159, -0.912),
            ],
            [0.045, 0.021, 0.014, 0.008],
            JET,
            PAINT,
            6,
        )
        for k in [-1, 1]:
            body.tube(
                [(sign * 0.036, -0.159, -0.894), (sign * 0.038 + k * 0.018, -0.177, -1.009)],
                [0.011, 0.003],
                JET,
                PAINT,
                4,
            )
        for k in range(3):
            quill(
                body,
                (sign * 0.042 * k, 0.039, -0.221),
                (sign * 0.049 * k, 0.009, -0.519 + k * 0.021),
                0.074,
                SNOW,
                sign,
            )
    return [body] + wing(-1, "R") + wing(1, "L")
