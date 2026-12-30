"""Engraved medallions for the four combat disciplines. Requires Inkscape."""

from pathlib import Path
from math import cos, sin, pi
from random import Random
from tempfile import TemporaryDirectory
import subprocess

DEST = Path(__file__).resolve().parents[2] / "native/songfeng/art/Seals.png"


def saber(x=0, y=0, r=0, k=1):
    return f"""<g transform="translate({x} {y}) rotate({r}) scale({k})">
    <path d="M0,-79 L7,-48 7,31 0,46 -7,31 -7,-48Z" fill="url(#ice)"/>
    <path d="M0,-79 L7,-48 7,31 0,46Z" fill="url(#edge)"/>
    <path d="M0,-63V36 M-4,8 L0,-11 4,8 -0,18Z" stroke="#f7fff8" stroke-width="1.7" fill="none"/>
    <path d="M-27,17Q-22,34 -7,33 L0,41 7,33 Q22,34 27,17 Q12,28 8,23 L0,31 -8,23 Q-12,28 -27,17 M-3,38V52 L0,60 3,52 V38" fill="url(#metal)"/>
    <path d="M0,23L5,30 0,36 -5,30Z" fill="white"/>
    </g>"""


def design(index):
    if index == 0:
        return """<path d="M-2 -73L-47 3 -15 4 -39 75 44 -16 11 -13 45 -75Z" fill="url(#ice)"/>
        <path d="M-39 75L-2 -7 -33 -5 17 -71 41 -74 8 -11 41 -15Z" fill="url(#edge)"/>
        <path d="M-24 55L14 -1 -19 1 19 -65" stroke="#fffef2" stroke-width="2.8" fill="none"/>
        <path d="M-47 -49L-73 11 -58 10 -67 39 -35 -3 -54 2 -25 -56Z M54 -39L36 -2 55 -5 20 49 74 -14 56 -14 72 -48Z" fill="url(#metal)"/>
        <path d="M-35 -17L-61 -26 -48 -30 -65 -45 -72 -32 M-19 31L13 35 18 52 29 54 45 70 M54 1L66 14 82 11" stroke="#e7ffff" stroke-width="2.3" fill="none"/>"""
    if index == 1:
        return """<path d="M57 36Q39 92 -33 68 Q-70 50 -41 14 Q-77 21 -78 42 Q-71 -1 -53 -8 L-80 -1Q-64 -31 -25 -37 L-60 -56 -14 -51 -29 -81 Q-4 -68 14 -45 L-3 -83 Q21 -78 24 -64 L44 -75 25 -48 55 -51 37 -37 49 -9 75 -5 64 19 46 21 36 9 14 5 33 23 47 28 38 38 10 19 -4 13 -12 -2 -10 -12 Q-34 -1 -32 32 C-33 57 34 67 57 36Z" fill="url(#ice)"/>
        <path d="M-47 57 Q-69 28 -19 -10 Q-36 -8 -43 2 Q-23 -33 12 -32 L33 -18 22 -15 29 -5 11 -10 5 -1 0 -12 Q-35 14 -13 40 Q7 59 57 36 Q4 79 -35 40 L-42 26Z" fill="url(#edge)"/>
        <path d="M3 -33 L34 -18 16 -18Z M40 -25 L40 -12 77 -5 50 1 41 -4 M-35 -60L-5 -41 -15 -54 -71 -65 -37 -48 M-7 4L43 21 25 7Z" fill="#fff7c3"/>
        <path d="M12 -31 L31 -19Q18 -18 12 -31 M48 -5L60 -1 53 1Z" fill="#1a173c"/>
        <path d="M45 9 Q26 45 -14 26 T-71 47 M47 12Q27 68 56 71 T76 50" fill="none" stroke="#ffe28f" stroke-width="1.7"/>
        <circle cx="61" cy="35" r="9" fill="url(#metal)"/><circle cx="64" cy="31" r="4" fill="white"/>"""
    if index == 2:
        return (
            saber(-37, -1, -22, 0.78)
            + saber(37, -1, 22, 0.78)
            + saber(0, 0, 0, 1.14)
            + """<path d="M-66 22C-99 105 119 17 67 -14 C142 13 -119 121 -66 22 M-64 6Q-114 47 40 16Q-117 61 -64 6" fill="url(#metal)"/>"""
        )
    arm = """<path d="M0 -85L13 -49 3 -29 26 -42 26 -33 8 -21 4 -5 -4 -6 -9 -21 -26 -33 -25 -42 -4 -29 -13 -49Z" fill="url(#ice)"/>
    <path d="M0 -84L13 -49 1 -29 0 -2Z" fill="url(#edge)"/>
    <path d="M0 -73L5 -48 0 -32 -5 -48Z" fill="#fff"/>
    <path d="M19 -56 L26 -69 40 -73 34 -60Z" fill="url(#metal)"/>"""
    return (
        "".join(f'<g transform="rotate({n*60})">{arm}</g>' for n in range(6))
        + """
    <path d="M0 -27L20 -12 20 13 0 26 -20 13 -20 -12Z" stroke="white" stroke-width="2" fill="#5533c1"/>
    <path d="M5 -19L-11 3 -1 3 -6 19 13 -5 3 -5Z" fill="#ffedb5"/>"""
    )


def dial(index):
    main, rim, shade = [
        ("6be2ff", "5081fa", "08297b"),
        ("ffca57", "f65530", "84182c"),
        ("60ffce", "13b497", "005346"),
        ("c5b0ff", "649bfa", "39218d"),
    ][index]
    rng = Random(index + 240)
    dust = "".join(
        f'<circle cx="{u:.2f}" cy="{v:.2f}" r="{rng.uniform(.36,1.12):.3f}" fill="#{main}" opacity="{rng.random():.2f}"/>'
        for _ in range(117)
        for d, a in [(rng.uniform(44, 103), rng.uniform(0, 6.283))]
        for u, v in [(d * cos(a), d * sin(a))]
    )
    beads = "".join(
        f'<g transform="rotate({n*15})"><path d="M0 -108V-97" stroke="#f1d195" stroke-width=".8"/><path d="M0 -106L2 -101 0 -96 -2 -101Z" fill="#fffae1"/></g>'
        for n in range(24)
    )
    figure = design(index)
    txt = f"""<g transform="translate({128+index*256} 128)"><defs>
    <radialGradient id="bg"><stop stop-color="#{rim}" stop-opacity=".73"/><stop offset=".6" stop-color="#{shade}"/><stop offset=".89" stop-color="#051c2a"/><stop offset="1" stop-color="#{shade}"/></radialGradient>
    <linearGradient id="ice" x2="0" y2="1"><stop stop-color="#fff"/><stop offset=".52" stop-color="#{main}"/><stop offset=".98" stop-color="#ccfdff"/></linearGradient>
    <linearGradient id="edge" x2=".73" y2="1"><stop stop-color="#{main}"/><stop offset=".5" stop-color="#{rim}"/><stop offset="1" stop-color="#{shade}"/></linearGradient></defs>
    <circle r="105" fill="url(#bg)" stroke="url(#metal)" stroke-width="2"/>
    <circle r="92" fill="none" stroke="#{main}" stroke-width=".76" stroke-dasharray="60,6,12,3"/>
    <circle r="112" stroke="#{main}" opacity=".52" stroke-dasharray="4 3" fill="none"/>
    <path d="M-91 -62Q0 -133 91 -62 M-91 62Q0 133 91 62" stroke="url(#metal)" stroke-width="1.8" fill="none"/>
    {dust}{beads}<g filter="url(#mist)">{figure}</g>{figure}
    <path d="M-12 -106L0 -123 12 -106 0 -91Z M-12 106L0 123 12 106 0 91Z" fill="url(#metal)"/>
    <path d="M-5 -106L0 -116 5 -106 0 -96Z M-5 106L0 116 5 106 0 96Z" fill="#{rim}"/></g>"""
    for name in ("ice", "edge", "bg"):
        txt = txt.replace(f'id="{name}"', f'id="{name}{index}"').replace(
            "#" + name + ")", "#" + name + str(index) + ")"
        )
    return txt


if __name__ == "__main__":
    header = """<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="256" viewBox="0 0 1024 256">
    <defs><linearGradient id="metal" x2=".25" y2="1"><stop stop-color="#fffddc"/><stop offset=".4" stop-color="#ffd18a"/><stop offset=".79" stop-color="#b27734"/><stop offset="1" stop-color="#fff2bd"/></linearGradient>
    <filter id="mist" x="-.4" y="-.4" width="1.8" height="1.8"><feGaussianBlur stdDeviation="6"/></filter></defs>"""
    with TemporaryDirectory() as root:
        file = Path(root) / "seals.svg"
        file.write_text(header + "".join(dial(i) for i in range(4)) + "</svg>")
        subprocess.run(["inkscape", str(file), "--export-filename=" + str(DEST)], check=True)
