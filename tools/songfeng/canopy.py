"""An atlas of two cut-out flowering sprays. Author small petals in SVG,
and keep the branch colour in the Blender mesh for every patch of foliage."""

from math import sin, cos
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
from random import Random

DEST = Path(__file__).resolve().parents[2] / "native/songfeng/art/Spring.png"


def cluster(x, y, span, rotation, ivory=False):
    petals = []
    for i in range(5):
        petals.append(
            f'<g transform="rotate({i*72})"><path d="M0 4 Q-42 -14 -38 -64 Q-34 -98 -10 -99 L0 -92 L10 -99 Q34 -98 38 -64 Q42 -14 0 4" fill="url(#petal)" stroke="#fcdbdc" stroke-width="1.7"/><path d="M0 -6 Q-22 -27 -12 -61 Q-19 -29 0 -19 Q19 -25 12 -70 Q22 -29 0 -6" fill="#ffe9d7" opacity=".58"/><path d="M0 0 L3 -43" stroke="#fff7cd" stroke-width="2.6"/><circle cx="3" cy="-43" r="4" fill="#ffde79"/></g>'
        )
    return (
        f'<g transform="translate({x},{y}) rotate({rotation}) scale({span*.01},{span*(.01 if ivory else .0081)})">'
        + "".join(petals)
        + '<circle r="13" fill="#f79763"/><circle r="7" fill="#fffadd"/></g>'
    )


def artwork():
    g = Random(317)
    result = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512" viewBox="0 0 1024 512"><defs><linearGradient id="petal" x1="0%" y1="95%" x2="0%" y2="0%"><stop stop-color="#ba4c68"/><stop offset=".42" stop-color="#ffc2c8"/><stop offset=".93" stop-color="#fffeef"/></linearGradient><linearGradient id="flake"><stop stop-color="#694395"/><stop offset=".6" stop-color="#f2c5ff"/><stop offset="1" stop-color="#fffdf6"/></linearGradient></defs>'
    ]
    # Hanging raceme, with a bent stalk and seed clusters tapering to the tip.
    result.append('<path d="M249 0 Q193 298 278 472" stroke="#847690" stroke-width="10" fill="none"/>')
    for j in reversed(range(20)):
        y = j * 20 + 36
        broad = 1.19 - 0.039 * j
        centre = 244 - 31 * sin(j * 0.21)
        for s in (-1, 1):
            w = 153 * broad * g.uniform(0.68, 1.21)
            a = g.uniform(5, 39)
            result.append(
                f'<g transform="translate({centre},{y}) scale({s*w/140},{broad}) rotate({a})"><path d="M-14 6 Q32 -51 119 -42 Q165 -20 137 15 Q99 51 0 28" fill="url(#flake)" stroke="#ecaefa" stroke-width="3"/><path d="M0 6 Q66 -24 119 6 Q56 -3 13 26" fill="#ffe8fa" opacity=".69"/></g>'
            )
        result.append(cluster(centre + g.uniform(-42, 42), y, g.uniform(43, 69) * broad, j * 92))
    result.append(cluster(273, 444, 46, -21))
    # Five-petal blossom spray, pointed buds and a forked branch.
    result.append(
        '<g transform="translate(512,0)"><path d="M257 -4 Q195 112 170 245 L138 398 M201 155 Q385 190 404 315 M223 74 L414 135 M161 258 L39 295" stroke="#804955" stroke-width="12" fill="none"/>'
    )
    for j in range(22):
        x = 245 + cos(j * 2.4) * g.uniform(77, 172)
        y = 257 + sin(j * 2.4) * g.uniform(137, 181)
        result.append(
            f'<g transform="translate({x},{y}) rotate({g.uniform(0,360)})"><path d="M0 -27 Q-78 -32 0 81 Q77 -27 0 -27" fill="#a84962"/><path d="M0 -12 L-3 47 L3 34" fill="#ffe7ea"/></g>'
        )
    for j in range(25):
        radius = 190 * (1.0 - j / 27) ** 0.62
        x = 245 + cos(j * 2.4) * radius
        y = 260 + sin(j * 2.4) * radius
        result.append(cluster(x, y, g.uniform(48, 86), j * 103, j % 3 == 0))
    result.append("</g></svg>")
    return "".join(result)


if __name__ == "__main__":
    with TemporaryDirectory() as temp:
        source = Path(temp) / "spring.svg"
        source.write_text(artwork())
        subprocess.run(["inkscape", str(source), "--export-filename=" + str(DEST)], check=True)
