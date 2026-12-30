"""Seamless scalar fields and three ceremonial inlays for the sky courts.

Python 3, NumPy and Inkscape. RGB stores billow height, wind warp and a
fine turbulence band. The numbers in the tiles are linear shader inputs.
"""

from math import pi, cos, sin, tau
from tempfile import TemporaryDirectory
from pathlib import Path
from subprocess import run
import struct, zlib
import numpy as np
from courts import DEST, GOLD, GEM, RUBY, path, circle, diamond, star, repeat, mirrored, cloud


def tile():
    rng = np.random.default_rng(906812)
    n = 768
    x, y = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.rfftfreq(n) * n, indexing="ij")

    def field(scale, roughness):
        slope = (x * x + y * y) ** 0.5
        freq = np.fft.rfft2(rng.normal(size=(n, n)))
        freq *= np.exp(-0.58 * scale**2 / (1.0 + slope**2)) * (1.0 + slope) ** (-1.0 - roughness)
        freq[0, 0] = 0
        v = np.fft.irfft2(freq)
        return np.clip(128 + 42 * v / v.std(), 0, 255).astype("uint8")

    tile = np.stack([field(6, 0.73), field(3, 1.28), field(22, 0.48)], 2)

    def chunk(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))

    data = b"".join(b"\x00" + row.tobytes() for row in tile)
    image = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", n, n, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(data, 9))
        + chunk(b"IEND", b"")
    )
    (DEST / "Nimbus.png").write_bytes(image)


def basin(i):
    n = [9, 12, 8][i]
    frame = (
        circle(491, 3)
        + circle(476, 4)
        + circle(465, 2)
        + circle(411, 4)
        + circle(405, 2.7, GEM)
        + circle(71, 6)
    )
    frame += repeat(n * 2, cloud(), 180 / n)
    frame += repeat(n, diamond(-448, 13, 18) + path("M-8,-430Q0,-403 8,-430"))
    frame += path(star(n * 2, 62, 1), 4, GOLD, RUBY) + circle(41, 4, GEM) + circle(22, 3, GOLD, fill=GEM)
    frame += repeat(n * 8, path("M0,-482v-13", 2.8, GEM))
    if i == 0:
        lotus = path(
            "M0,-72 C-41,-145 -131,-189 -61,-295 Q-37,-342 0,-390 Q32,-353 63,-287 C132,-185 36,-136 0,-72Z",
            4,
            GOLD,
            RUBY,
        )
        lotus += mirrored(
            path(
                "M-5,-149Q-94,-211 -45,-284Q-12,-339 -18,-287T-57,-252Q-80,-224 -36,-211 M-4,-97Q-48,-175 -32,-238 Q-24,-261 -6,-236",
                2.7,
            )
        )
        lotus += diamond(-271, 12, 46) + diamond(-171, 9, 22)
        frame += repeat(n, lotus)
        frame += repeat(
            n,
            path("M0,-302 Q-39,-345 0,-393 Q39,-345 0,-302Z", 4, GOLD, RUBY) + diamond(-348, 9, 25),
            180 / n,
        )
    elif i == 1:
        sword = path(
            "M0,-394 L-18,-202 -9,-172 -46,-193 -29,-158 -7,-154 -6,-109 -11,-99 0,-87 11,-99 6,-109 7,-154 29,-158 46,-193 9,-172 18,-202 Z",
            3.1,
            GOLD,
            RUBY,
        )
        sword += path("M0,-186L0,-366M-7,-144L8,-144 M-7,-123L7,-123", 3.1, GEM) + diamond(-167, 9, 19)
        frame += path(star(n, 397, 5), 1.8) + circle(305, 3) + circle(296, 2, GEM) + repeat(n, sword)
        frame += repeat(n, diamond(-306, 26, 77) + diamond(-196, 8, 35), 180 / n)
    else:
        bolt = path(
            "M-7,-82 L73,-218 21,-204 124,-355 -32,-256 19,-264 -85,-124 -26,-153Z", 3.4, GOLD, RUBY
        )
        bolt += path("M-7,-147L46,-206 -2,-192 86,-311", 3.3, GEM)
        frame += repeat(n, bolt) + circle(378, 2.91)
        for k in range(8):
            frame += f'<g transform="rotate({k*45})">'
            for line in range(3):
                ink = "M-67,0h134" if (k >> line) & 1 else "M-67,0h52 m30,0h52"
                frame += (
                    f'<g transform="translate(0,{-332-line*15})">'
                    + path(ink, 8 if line != 1 else 6, GEM if line == 1 else GOLD)
                    + "</g>"
                )
            frame += "</g>"
    return frame


def main():
    DEST.mkdir(exist_ok=True)
    with TemporaryDirectory() as td:
        for i in range(3):
            f = Path(td) / "layout.svg"
            f.write_text(
                '<svg xmlns="http://www.w3.org/2000/svg" width="1536" height="1536" viewBox="-500 -500 1000 1000"><rect x="-500" y="-500" width="1000" height="1000"/>'
                + basin(i)
                + "</svg>"
            )
            run(["inkscape", str(f), "--export-filename=" + str(DEST / f"Sky{i}.png")], check=True)
    tile()


if __name__ == "__main__":
    main()
