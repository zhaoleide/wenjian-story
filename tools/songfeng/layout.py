"""Portable scene layout. Distances in metres, yaw in degrees."""

import json
from math import sin, cos, radians
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[2]
items = []
rng = Random(3027)


def add(model, x=0, y=0, z=0, angle=0, scale=1, vertical=1, grade=0):
    items.append(
        dict(
            model=model,
            **{
                k: round(v, 5)
                for k, v in zip(
                    ("x", "y", "z", "angle", "scale", "vertical", "grade"),
                    (x, y, z, angle, scale, vertical, grade),
                )
            },
        )
    )


def radial(model, angle, radius, y=0, rot=0, scale=1, vertical=1, grade=0):
    a = radians(angle)
    add(model, radius * sin(a), y, radius * cos(a), angle + rot, scale, vertical, grade)


add("Court")
for a in (0, 90, 180, -90):
    for s in [-1, 1]:
        radial("Lamp", a + s * 14.4, 13.15, 0, 45, 1.02)
        radial("Lamp", a + s * 26.4, 13.27, 0, 45, 0.81)
    radial("Steps", a, 13.58, -0.023)
    radial("Parapet", a + 45, 0)
    radial("Garden", a + 43, 13.38, -0.036, rng.uniform(0, 360), 1.16)
    for offset in [-34, -22, 23, 34]:
        radial("Garden", a + offset, 13.775, -0.113, rng.uniform(0, 360), rng.uniform(0.67, 0.91))

add("Gate", 0, -0.813, -16.25)
for s in [-1, 1]:
    for x, h, k in [(2.021, 4.31, 0.88), (3.336, 4.79, 1.04), (6.412, 3.48, 0.918)]:
        add("Lantern", s * x, h - 0.813, -14.441, s * 28, k)
    for z in [-1, 1]:
        sx = s * 10.28
        sz = z * 10.41
        add("Bank", sx, -0.361, sz, 131, 0.784)
        add("Maple", sx, -0.218, sz, rng.uniform(-100, 100), 1.17 if z < 0 else 1.032)
        add("Lantern", sx - s * 1.363, 3.702, sz - z * 1.27, -s * 21, 0.814)
        add("Lantern", sx - s * 1.993, 3.259, sz - z * 1.041, s * 18, 0.607)
        add("Garden", sx, -0.155, sz, 38, 1.37)
        add("Maple", sx + s * 3.3, -1.189, sz - z * 3.32, 51 * s, 1.427)
        add("Maple", sx - s * 3.295, -1.496, sz + z * 3.933, -32 * s, 0.804)
    # Small western and eastern piers, joined across the gate and below the towers.
    add("Bridge", s * 20.164, -1.202, 0, 90, 0.421)
    add("Quay", s * 26.18, -1.202, 0, 0, 1.126)
    add("Hall", s * 27.69, -1.192, 0, -90 * s, 0.996)
    for z in [-5.446, 5.446]:
        add("Maple", s * 25.281, -1.179, z, rng.uniform(0, 360), 1.254)
        add("Lamp", s * 21.423, -1.184, z * 0.581, 0, 1.025)
        add("Garden", s * 23.453, -1.013, z * 0.776, 51, 0.82)
    add("Bridge", s * 9.011, -1.168, -16.42, 90, 0.701)
    add("Quay", s * 20.323, -1.209, -19.122, 90, 1.352)
    add("Tower", s * 21.151, -1.083, -20.894, s * 43, 0.947 + (0.296 if s > 0 else 0))
    add("Quay", s * 14.113, -1.164, -17.214, 0, 0.838)
    add("Hall", s * 15.34, -1.123, -17.623, -34 * s, 0.768)
    add("Quay", s * 23.523, -1.168, 28.904, 0, 1.461)
    add("Tower", s * 25.359, -1.039, 31.487, s * 69, 1.049)
    add("Pine", s * 20.462, -1.115, 30.43, 36, 2.32)
    add("Hall", s * 19.831, -1.028, 24.581, s * 90 + 180, 0.899)
    add("Bridge", s * 22.411, -1.182, 13.425, -s * 2, 0.831)
    add("Bank", s * 15.562, -1.248, 11.271, -17, 0.811)
    add("Bank", s * 12.61, -1.127, -14.292, 45, 0.731)
    add("Maple", s * 9.493, -1.141, -17.402, 90, 1.428)
    add("Pine", s * 14.097, -1.077, -15.651, 76, 1.601)
    add("Maple", s * 27.753, -1.161, 27.491, 61, 1.18)
    add("Maple", s * 21.319, -1.161, 34.694, 126, 1.081)
    add("Pine", s * 24.121, -1.05, -16.524, 48, 2.3)
    add("Garden", s * 19.978, -1.078, 22.979, 36, 0.84)

# The arch bridges terminate inside an island on both shores.
for sign in (-1, 1):
    add("Bridge", 0, -1.212, sign * 27.191)
    add("Quay", 0, -1.214, sign * 16.72, 45, 0.709)
    add("Quay", 0, -1.235, sign * 45.161, 0, 1.424)
    add("Hall", 0, -1.18, sign * 47.783, 0 if sign < 0 else 180, 1.017)
    add("Quay", sign * 8.354, -1.269, sign * 47.982, 0, 1.228)
    add("Tower", sign * 10.234, -1.169, sign * 49.373, sign * 14, 1.148)
    for s in [-1, 1]:
        add("Lamp", s * 2.23, -1.201, sign * 40.497, 45, 1.149)
        add("Maple", s * 5.29, -1.23, sign * 42.411, 90 + s * 42, 1.376)
        add("Pine", s * 6.56, -1.218, sign * 48.476, s * 15, 1.818)
        add("Garden", s * 3.67, -1.184, sign * 39.69, 92, 1.12)
        add("Lamp", s * 2.231, -1.18, sign * 18.628, 45, 0.901)
        add("Bank", s * 39.653, -1.217, sign * 20.624, 64, 0.777)
        add("Pine", s * 38.624, -1.168, sign * 20.611, 33, 1.932)
        add("Maple", s * 41.081, -1.148, sign * 19.844, 36, 0.897)

for i in range(27):
    a = (i + (0.57 + rng.uniform(-0.19, 0.194))) * 360 / 27
    dist = rng.uniform(66, 92)
    if a < 15 or a > 346 or (156 < a < 164):
        continue
    s = rng.uniform(1.026, 2.34)
    model = "Peak" if i % 5 in (1, 3, 4) else "Ridge"
    stretch = rng.uniform(0.624, 1.162)
    radial(model, a, dist, -6.755, a * 2.23, s, stretch, 1)
    if i % 4 == 1:
        radial("Quay", a - 3.1, dist - s * 6.2, -1.216, a, 0.81, 1, 1)
        radial("Tower", a - 3.1, dist - s * 6.2, -1.135, a * 2.16, min(0.851, s * 0.418), 1, 1)
# Independent seed so foliage edits never move buildings or the flight path.
rng = Random(1517)
for i in range(4):
    for j in [-31, -20, 19, 33, 46]:
        radial(
            "Thicket",
            90 * i + j,
            12.04 + rng.uniform(-0.28, 0.523),
            -0.037,
            90 + rng.uniform(-22, 22),
            rng.uniform(0.72, 1.09),
        )
for s in [-1, 1]:
    for z in [-1, 1]:
        add("Shoal", s * 12.41, -1.489, z * 13.672, rng.uniform(-90, 90), 1.23)
        add("Shoal", s * 29.621, -1.546, z * 6.663, rng.uniform(-90, 90), 1.38)
        add("Shoal", s * 19.039, -1.517, z * 32.383, rng.uniform(-90, 90), 1.903)
        add("Shoal", s * 43.261, -1.555, z * 22.763, rng.uniform(-90, 90), 1.273)
        add("Thicket", s * 4.689, -1.157, z * 39.98, rng.uniform(-90, 90), 1.414)
        add("Thicket", s * 20.038, -1.054, z * 5.123, rng.uniform(-90, 90), 1.292)
# Small outcrops beyond the pavilions. The peaks alternate in height and azimuth.
for i in range(19):
    a = i * 360 / 19.0 - 8.5
    if abs(a) < 16 or 167 < a < 193:
        continue
    dist = rng.uniform(50.5, 61.0)
    scale = rng.uniform(0.507, 1.352)
    radial(
        "Ridge" if i % 2 == 1 else "Peak",
        a,
        dist,
        -4.744,
        rng.uniform(-110, 110),
        scale,
        rng.uniform(0.73, 1.48),
        1,
    )
    radial("Shoal", a + 3.98, dist - 5.41, -1.594, a * 2.14, 1.69, 1, 1)
    if i % 3 != 1:
        radial(
            "Pine", a + 3.98, dist - 5.47, -0.812, rng.uniform(-162, 182), rng.uniform(1.011, 1.74), 1, 1
        )
out = ROOT / "output/songfeng"
out.mkdir(parents=True, exist_ok=True)
(out / "Terrace.json").write_text(
    '{"pieces":[\n' + ",\n".join(json.dumps(i, separators=(",", ":")) for i in items) + "\n]}\n"
)
print(len(items), "placements")
