"""Illustrated in-game chart of the five regions. Gameplay pins and paths are live."""

from math import sin, cos, tau, pi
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

for side in [-1, 1]:
    for i in range(9):
        x0 = 410 + side * (340 + g.uniform(-52, 46))
        y0 = i * 81 + g.uniform(9, 48)
        for j in range(3):
            mountain(x0 + g.uniform(-33, 33), y0 + j * 15, g.uniform(0.71, 1.68))
    for i in range(4):
        for x in [74, 181, 262]:
            mountain(
                410 + side * (x + g.uniform(-28, 23)),
                g.choice([16.0, 658.0]) + g.uniform(-13, 17),
                g.uniform(0.67, 1.47),
            )
for j in range(18):
    a = j * tau / 18
    if abs(sin(a)) < 0.19:
        continue
    x, y = 410 + 123 * sin(a), 362 + 119 * cos(a)
    mountain(x, y, g.uniform(0.5, 0.98))
for i, (x, y, w, h) in enumerate(
    [
        (410, 362, 67, 78),
        (617, 238, 81, 63),
        (198.5, 245, 88, 73),
        (411.5, 80, 65, 42),
        (410, 560, 87, 65),
    ]
):
    shore(x, y, w, h)
    for j in range(11):
        a = tau * j / 11
        if i in (0, 3, 4):
            if j % 2:
                tower(x + w * 0.831 * sin(a), y + h * 0.691 * cos(a), 2 if j % 3 else 3, 0.541)
        else:
            tree(
                x + w * 0.811 * sin(a),
                y + h * 0.797 * cos(a),
                g.uniform(0.73, 1.016),
                "#92c997" if i == 1 else "#cd9b93",
            )
    if i == 3:
        mountain(x + 4, y - 15, 0.83)
        tower(x, y - 12, 4, 0.782)
    if i == 1:
        for s in [-1, 1]:
            mountain(x + s * 31, y - 32, 0.966)
        path("M612 182Q619 198 617 218M617 182Q623 201 621 212", stroke="#aae3dd", w=1.842, opacity=0.73)
    if i == 4:
        tower(x, y - 23, 3, 0.934)
        tower(x + 17, y - 21, 2, 0.677)
    if i == 0:
        tower(x - 23, y - 17, 3, 0.72)
        tower(x + 23, y - 17, 3, 0.72)
        path("M410 390v48m0 -142v46M382 362h-21M437 362h21", stroke=gold, w=2.166, opacity=0.6)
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
