"""Illustrated in-game chart of the mortal regions. Gameplay pins and paths are live."""

from math import sin, cos, tau
import re
from pathlib import Path
from random import Random
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[2]
out = ROOT / "native/songfeng/art/Atlas.svg"
g = Random(670)
ink = [
    """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 820 660" width="1640" height="1320">
<defs>
<linearGradient id="sea" x1="0" y1="0" x2=".72" y2="1"><stop offset="0" stop-color="#0c3239"/><stop offset="1" stop-color="#113f42"/></linearGradient>
<linearGradient id="land" x1="0" y1="0" x2=".24" y2="1"><stop offset="0" stop-color="#428278"/><stop offset="1" stop-color="#1b5755"/></linearGradient>
<linearGradient id="rock" x1="0" y1="0" x2=".29" y2="1"><stop offset="0" stop-color="#77a690"/><stop offset="1" stop-color="#255952"/></linearGradient>
</defs><rect width="820" height="660" fill="url(#sea)"/>"""
]
add = ink.append
gold = "#e0b97a"
pale = "#96c1a4"


def path(d, fill="none", stroke="none", w=1, opacity=1):
    add(
        f'<path d="{escape(d)}" fill="{fill}" stroke="{stroke}" stroke-width="{w}" opacity="{opacity}" stroke-linejoin="round" stroke-linecap="round"/>'
    )


def group(x, y, w=1, h=None, alpha=1):
    add(
        f'<g transform="translate({x:.1f},{y:.1f}) scale({w:.2f},{w if h is None else h:.2f})" opacity="{alpha}">'
    )


def end():
    add("</g>")


def mountain(x, y, s):
    group(x, y, s * (1 if g.random() < 0.5 else -1), s)
    path(
        "M-29 4L-21 -8L-15 -6L-10 -24L-7 -22L-5 -39L0 -43L5 -37L5 -18L11 -30L16 -28L21 -10L32 5Z",
        "url(#rock)",
    )
    path(
        "M-31 5L-22 -8L-15 -7L-10 -24L-8 -16L-2 -26L0 -43L3 -14L10 -19L12 -31L16 -21L18 -6L27 5Z",
        "#164743",
        opacity=0.79,
    )
    path(
        "M-19 0L-14 -6L-10 -23M-6 -15L-5 -39L0 -43L5 -37M6 -4L11 -30L15 -24M20 -14L28 2",
        stroke=pale,
        w=0.78,
    )
    path(
        "M-18 -1L-11 -13M-9 -1L-3 -10L-1 -21M1 -14L-1 2M9 0L14 -14M15 -1L17 -9", stroke="#366761", w=1.7
    )
    path("M-39 3Q-11 2 -6 4L36 6L27 9L-24 8Z", "#184d4d")
    path("M-32 7H14M-12 10H24", stroke=pale, w=0.72, opacity=0.49)
    end()


def tower(x, y, n, size):
    group(x, y, size)
    for j in range(n):
        group(0, -9 * j, 1.0 - j * 0.08, 1.0)
        path("M-8 0V-7H8V0Z", "#193e3c", gold, 0.67)
        path("M-15 -8Q-10 -5 -2 -13H2Q11 -5 15 -8L12 -5H-12Z", "#2e6260", gold, 1.0)
        path("M-5 -2V-4M-2 -2V-4M2 -2V-4M5 -2V-4", stroke="#e8bf7e", w=1.3)
        end()
    path(f"M0 -{9*n+4}v-5", stroke=gold, w=1.13)
    end()


def shore(x, y, w, h):
    group(x, y, w, h)
    ring = []
    for j in range(52):
        a = j * tau / 52
        r = 0.963 + 0.079 * sin(5 * a) + g.uniform(-0.078, 0.047)
        ring.append((r * sin(a), r * cos(a)))
    for r in [1.34, 1.19, 1.06, 1.0, 0.78]:
        d = "M" + "L".join(f"{r*i:.3f} {r*j:.3f}" for i, j in ring) + "Z"
        path(
            d,
            "url(#land)" if r == 1 else "none",
            gold if r == 1 else "#86b49d",
            0.97 / w,
            0.91 if r == 1 else 0.23,
        )
    end()


def tree(x, y, scale, tone):
    group(x, y, scale)
    path("M0 0V-16M-3 -6L0 -3L5 -9", stroke="#112f33", w=1.7)
    path("M-1 -19L-4 -14L-2 -13L-7 -9L-2 -9L-8 -5L-3 -5L-9 -2L0 -4L9 -2L4 -6L6 -6L2 -10L6 -9Z", tone)
    end()


for j in range(457):
    group(g.uniform(0.0, 820), g.uniform(0, 660), g.uniform(0.23, 1.11))
    path("M-9 0Q-6 -3 -3 0T3 0T9 0", stroke="#92c5ae", w=0.816, opacity=0.086 + g.random() * 0.13)
    end()

coordinates = (
    (out.parents[1] / "scripts/atlas.gd").read_text().split("const ORIGINS = [")[1].split("]")[0]
)


def smooth(a, b, v):
    d = max(0, min(1, (v - a) / (b - a)))
    return d * d * (3 - 2 * d)


def project(x, z):
    # Same compression as travel_ui.gd, including both ends of the gorge.
    v = (z - 42) * (0.9 - 0.511 * smooth(340, 418, x))
    near = min(x, 158) + max(0, x - 158) * 0.291
    east = near + (x - near) * smooth(82, 148, abs(v))
    return 410 + min(397, east), 408.8 + v


locations = [(410, 371)]
for args in re.findall(r"Vector3\(([^)]+)\)", coordinates):
    x, _, z = map(float, args.split(","))
    locations.append(project(x, z))
assert len(locations) == 15
for i in range(78):
    x = g.uniform(0, 820)
    y = g.uniform(0, 660)
    if min(((x - a) ** 2 + (y - b) ** 2) ** 0.5 for a, b in locations) < 86:
        continue
    for j in range(3):
        mountain(x + g.uniform(-25, 25), y + j * 10, g.uniform(0.47, 1.24))
for i, (x, y) in enumerate(locations):
    dungeon = i == 3 or i >= 10
    w, h = (51, 37) if dungeon else (61, 46)
    if i == 7:
        w, h = 78, 86
    shore(x, y, w, h)
    if i == 7:
        group(x, y)
        path("M-24 -72Q-35 -46 -27 -27T-28 15T-22 68", stroke="#98cadd", w=5, opacity=0.81)
        for z in [-44, 0, 44]:
            group(-27, z)
            path("M-7 0H7", stroke="#713e29", w=5)
            path("M-7 -2H7M-7 2H7", stroke=gold, w=1.1)
            end()
        tower(37, -38, 3, 0.62)
        end()
    for j in range(9):
        a = tau * j / 9
        px, py = x + w * 0.79 * sin(a), y + h * 0.68 * cos(a)
        if dungeon:
            if 2 <= j <= 7:
                mountain(px, py, g.uniform(0.42, 0.7))
        elif i in (0, 4):
            if j % 2 == 0:
                tower(px, py, 2 if i == 0 else 1, 0.59)
        else:
            tree(
                px,
                py,
                g.uniform(0.65, 1.11),
                [
                    "",
                    "#97d693",
                    "#d8aba1",
                    "",
                    "",
                    "#519f91",
                    "#edabb2",
                    "#cca1dd",
                    "#d5efef",
                    "#f29853",
                ][i],
            )
    if i in (0, 4, 6) or dungeon:
        tower(x, y - 5, 4 if i in (3, 13, 14) else 3 if dungeon or i == 4 else 2, 0.96)
    if i in (1, 2, 5, 7, 8, 9):
        for side in [-1, 1]:
            mountain(x + side * 19, y - 13, g.uniform(0.69, 0.97))
        group(x, y)
        if i == 1:
            path("M-8 -38Q5 -26 -3 -5M-4 -36Q8 -28 1 -9", stroke="#a3f8ee", w=1.71)
        if i == 7:
            path("M-5 -50L-17 -24H-7L-13 -9L14 -36H6L17 -50Z", "#ecc4ff")
        if i == 9:
            path("M-16 -10L-4 -31L3 -25L9 -32L20 -10Z", "#a25240", "#e9895c", 1.4)
        end()
    if i == 13:
        for j in [-1, 1]:
            group(x + 28 * j, y - 13, j, 1)
            path("M-1 7L-3 -31H-8L-10 -34H-2V-41H2V-34H10L8 -31H3L1 7Z", gold)
            end()
for i in range(22):
    group(g.uniform(28, 788), g.uniform(3, 651), g.uniform(0.549, 1.23), alpha=g.uniform(0.12, 0.39))
    path(
        "M-55 3Q-32 3 -28 0Q-24 -9 -15 -6C-10 -16 -1 -15 4 -9C11 -10 15 -7 16 -3Q21 -3 24 2L46 3L10 5L-8 4L-20 6Z",
        "#c5dac2",
    )
    path("M-29 8H27M-3 10H41", stroke=pale, w=0.967)
    end()
for side in [-1, 1]:
    for up in [-1, 1]:
        group(410 + side * 402, 330 + up * 322, -side, -up)
        path("M0 48V0H48M0 36H6V22H17V11H10V17H29V6H38V0", stroke=gold, w=1.223)
        end()
add("</svg>")
out.write_text("\n".join(ink))
print(out, out.stat().st_size)
