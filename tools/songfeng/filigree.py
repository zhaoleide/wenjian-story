"""Original vector masks used by the in-game flying sword arrays.
Red, green and blue store etched lines, moving highlights and secondary robes.
The triangles and cloud curls are repeated here, not evaluated per fragment.
"""

from math import cos, sin, pi
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "native/songfeng/art/Spells"


def polar(r, a):
    a = a * pi / 180
    return f"{r*sin(a):.3f} {-r*cos(a):.3f}"


def ring(r, width, tone="#ff0000", dash=""):
    extra = f' stroke-dasharray="{dash}"' if dash else ""
    return f'<circle r="{r}" stroke="{tone}" stroke-width="{width}"{extra}/>'


def path(d, width=2, tone="#ff0000", fill="none"):
    return f'<path stroke-width="{width}" stroke="{tone}" fill="{fill}" d="{d}"/>'


def repeat(n, art, angle=0):
    return "".join(f'<g transform="rotate({angle+360*i/n:g})">{art}</g>\n' for i in range(n))


def mirror(art):
    return art + f'<g transform="scale(-1 1)">{art}</g>'


def write(name, art):
    out = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-512 -512 1024 1024" width="1024" height="1024">\n'
    out += '<g fill="none" stroke-linecap="round" stroke-linejoin="round">\n'
    (ROOT / (name + ".svg")).write_text(out + art + "</g></svg>\n")


def gateway():
    # Nested mountains, eight hanging blades, four revolving waves of clouds.
    out = ring(401, 3.2) + ring(396, 1.5) + ring(427, 1.8, "#0000ff") + ring(328, 1.2)
    out += ring(262, 2.3, "#0000ff") + ring(142, 2.2, "#0000ff") + ring(97, 1.4)
    out += ring(388, 4.6, "#0000ff", "36.6 18.254 7.2 5.665")
    diamond = path("M0 -449 L10 -418 0 -404 -10 -418Z", 2.6, "#00ff00", "#0000ff")
    diamond += path("M0 -501 L3 -451 0 -445 -3 -451Z", 1, "#00ff00", "#00ff00")
    diamond += mirror(path("M7 -430 L16 -410 22 -424 38 -412 28 -409 29 -401", 2.5))
    out += repeat(16, diamond)
    out += repeat(64, path("M0 -420 V-408 M-4 -415 H4", 2, "#ff0000"), 2.8125)
    peak = mirror(path("M0 -397 L16 -379 21 -345 55 -317 60 -301 82 -285 111 -286 127 -273", 2.9))
    peak += mirror(path("M0 -359 L9 -352 21 -299 43 -278 51 -248 61 -236", 1.9, "#0000ff"))
    peak += path(
        "M0 -355 L8 -331 4 -316 3 -202 0 -169 -3 -202 -4 -316 -8 -331Z", 1.9, "#00ff00", "#0000ff"
    )
    peak += mirror(
        path("M0 -293 C13 -292 25 -301 36 -313 L31 -300 8 -285 0 -265Z", 1.8, "#00ff00", "#ff0000")
    )
    crest = path("M0 -408 L19 -426 12 -403 0 -386 -12 -403 -19 -426Z", 1.7, "#ff0000", "#0000ff")
    peak += mirror(
        path(
            "M0 -409 Q26 -396 47 -368 Q63 -351 93 -336 L112 -324 88 -324 Q74 -337 51 -344 L39 -352 28 -349",
            2,
        )
    )
    out += repeat(8, peak)
    out += repeat(8, crest, 22.5)
    wave = path(
        "M-98 -318 C-42 -318 -85 -378 -33 -378 C-18 -419 35 -403 29 -373 C28 -361 16 -358 9 -367 C5 -372 13 -377 16 -374 M29 -380 C56 -391 65 -365 78 -362 Q93 -355 116 -355",
        2.6,
    )
    wave += path(
        "M-87 -314 Q-54 -313 -49 -346 C-45 -370 -29 -368 -16 -371 C-3 -341 20 -342 39 -349 Q56 -355 76 -342 M-42 -328 C-27 -343 -22 -324 18 -330 M-36 -346 Q-24 -359 -6 -344",
        2,
        "#0000ff",
    )
    out += repeat(8, wave, 22.5)
    out += repeat(8, path("M0 -262 Q98 -223 100 -105 Q18 -134 0 -262Z", 2.3, "#0000ff"))
    out += repeat(8, path("M0 -262 Q-98 -223 -100 -105 Q-18 -134 0 -262Z", 2.3))
    out += repeat(8, path("M0 -158 L9 -126 0 -57 -9 -126Z", 1.6, "#00ff00"))
    return out


def snow():
    main = mirror(path("M0 -476 C8 -437 28 -432 57 -372 C119 -246 21 -184 0 -75", 3.5, "#ff0000"))
    main += mirror(path("M0 -450 C18 -406 67 -374 63 -315 C59 -250 12 -224 0 -129", 1.8, "#0000ff"))
    main += path("M0 -391 L15 -326 0 -222 -15 -326Z", 1.5, "#00ff00", "#0000ff")
    main += mirror(path("M2 -235 Q13 -325 49 -339 L39 -305 Q25 -275 2 -235Z", 1.8, "#0000ff"))
    main += path("M0 -476 L4 -457 0 -449 -4 -457Z", 2.1, "#00ff00", "#00ff00")
    main += mirror(path("M0 -209 C34 -207 78 -177 81 -132 Q29 -118 0 -48", 2.4))
    main += mirror(path("M0 -340 L32 -383 42 -383 41 -370 35 -367 M7 -306 L32 -320", 2.3))
    main += path("M0 -167 L8 -136 0 -80 -8 -136Z", 1.7, "#00ff00", "#0000ff")
    out = repeat(6, main)
    out += repeat(
        6,
        mirror(
            path("M0 -413 Q16 -396 13 -367 Q115 -273 0 -137 M0 -351 Q78 -279 0 -167", 2.6, "#0000ff")
        ),
        30,
    )
    out += repeat(
        6,
        path("M0 -405 V-241 M0 -300 L-26 -330 M0 -300 L26 -330 M0 -274 L28 -296 M0 -274 L-28 -296", 2.7),
        30,
    )
    out += repeat(12, path("M0 -491 L5 -470 0 -455 -5 -470Z", 1.6, "#00ff00", "#0000ff"), 15)
    out += repeat(
        12,
        path(
            "M"
            + polar(421, 5)
            + " Q0 -424 "
            + polar(421, -5)
            + " M"
            + polar(428, 11)
            + " Q0 -436 "
            + polar(428, -11),
            2,
        ),
        15,
    )
    return (
        out
        + ring(85, 2.1)
        + ring(202, 1.8, "#0000ff")
        + ring(290, 2.1, "#0000ff", "9 10")
        + ring(405, 1.7, "#0000ff")
    )


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True, parents=True)
    write("GateOfHeaven", gateway())
    write("SnowBloom", snow())
