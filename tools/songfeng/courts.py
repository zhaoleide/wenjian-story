"""Draw the six chamber inlays. Red carries the recessed enamel, green
the gilding and blue the lit jewels, combined in the stone shader."""

from math import sin, cos, tau, pi
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

DEST = Path(__file__).resolve().parents[2] / "native/songfeng/art/Courts"
GOLD = "#00ff00"
GEM = "#0082ff"
RUBY = "#e52300"


def path(d, w=3, stroke=GOLD, fill="none"):
    return f'<path d="{d}" stroke="{stroke}" fill="{fill}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'


def circle(r, w=2, c=GOLD, y=0, x=0, fill="none"):
    return f'<circle cx="{x}" cy="{y}" r="{r}" stroke="{c}" stroke-width="{w}" fill="{fill}"/>'


def repeat(n, lines, turn=0):
    return "".join(f'<g transform="rotate({turn+i*360/n})">{lines}</g>' for i in range(n))


def mirrored(lines):
    return lines + '<g transform="scale(-1,1)">' + lines + "</g>"


def diamond(y, w, h):
    return path(f"M0 {y-h} l{w} {h} -{w} {h} -{w} -{h} Z", 2.8, GOLD, GEM)


def star(n, r, step):
    points = [(r * sin(i * step * tau / n), r * cos(i * step * tau / n)) for i in range(n)]
    return "M" + " ".join(f"{x:.3f},{y:.3f}" for x, y in points) + "Z"


def cloud():
    return path(
        "M-17,-432Q-49,-437 -45,-454C-40,-472 -15,-461 -22,-450Q-30,-443 -34,-453 M-41,-461Q-11,-479 0,-451 M-4,-433Q-21,-446 -4,-452Q14,-456 22,-445Q16,-432 8,-444",
        2.43,
    )


def roof():
    mountain = path(
        "M-227 -225L-144 -226 -97 -278 -68 -245 -28 -334 37 -229 89 -312 173 -238 232 -221Q91 -173 0 -212T-227 -225Z",
        3,
        GOLD,
        RUBY,
    )
    mountain += path(
        "M-87 -228L-33 -312 -48 -258 -17 -273 8 -247M61 -248L92 -294 91 -247 112 -268 166 -233 M-187 -216Q-161 -172 -69 -217",
        2,
        GEM,
    )
    return mountain


def chamber(k):
    n = {3: 8, 10: 9, 11: 4, 12: 8, 13: 12, 14: 6}[k]
    ring = (
        circle(474, 4)
        + circle(464, 1.9)
        + circle(423, 2)
        + circle(418, 2.4)
        + circle(147, 2.7)
        + circle(151, 1.3)
    )
    ring += repeat(n * 8, path("M-3 -460V-450H3V-460", 1.92, GOLD, RUBY))
    ring += repeat(n * 2, cloud() + diamond(-446, 7, 13))
    ring += repeat(
        n,
        diamond(-389, 11, 17) + circle(11, 2.2, GEM, -170) + circle(6, 1.3, GOLD, -170, fill=RUBY),
        180 / n,
    )
    if k == 3:
        # Nested mountains and the seven lamps of the dipper.
        ring += repeat(4, roof() + path("M-108,-343Q0,-428 108,-343M-144,-334Q0,-448 144,-334", 2.3))
        ring += path(star(8, 324, 3), 3.7, GOLD) + path(star(8, 307, 3), 2.7, GEM)
        ring += path("M-97 -82L-67 -32 -27 -11 7 10 74 5 92 62 39 78 7 10", 3)
        for x, y in [(-97, -82), (-67, -32), (-27, -11), (7, 10), (74, 5), (92, 62), (39, 78)]:
            ring += circle(11, 2.7, GOLD, y, x, GEM)
    if k == 10:
        tail = path("M0,-185C-115,-236 -48,-364 36,-391Q-21,-338 32,-279Q82,-218 0,-185Z", 3, GOLD, RUBY)
        tail += path(
            "M0 -200C-14 -289 -76 -302 36 -391Q-46 -311 16 -289M-3 -220Q-76 -270 -41 -322M14 -207Q59 -241 19 -280",
            2,
        )
        tail += path("M17 -345Q-39 -323 4 -279Q-14 -307 17 -345Z", 2, GEM, GEM)
        mask = path("M0,-67Q54,-79 99,-124L97,-62 78,-21L102,8Q56,25 22,93L0,112Z", 4, GOLD, RUBY)
        mask += path("M14,18Q56,20 70,-15Q32,-12 14,18Z", 3, GOLD, GEM)
        mask += path("M35,-38L83,-93 69,-42 M15,35Q26,49 54,28M4,83L12,70", 3)
        ring += repeat(9, tail) + mirrored(mask) + diamond(-27, 12, 26)
    if k == 11:
        # Four funeral lanterns suspended between the corners of the seal.
        lamp = path(
            "M0,-412L-6,-345 -54,-308 -49,-231 -23,-211 0,-188 23,-211 49,-231 54,-308 6,-345Z",
            4,
            GOLD,
            RUBY,
        )
        lamp += mirrored(
            path(
                "M0,-343Q64,-329 76,-302L41,-310 31,-221 0,-207 M0,-335L23,-309 0,-217 M0,-197L10,-172 0,-159",
                3,
            )
        )
        lamp += path("M-49,-306H49M-46,-230H46", 3) + diamond(-270, 17, 33)
        ring += repeat(4, lamp) + repeat(
            4,
            path(
                "M0,-405L-37,-361 0,-316 37,-361Z M0,-304V-173 M-16,-310L-15,-244 0,-218 15,-244 16,-310 M0,-388V-343",
                3.1,
                GEM,
            ),
            45,
        )
        ring += path(star(4, 369, 1), 3) + path(star(4, 356, 1), 2.3)
        ring += repeat(
            8, path("M0,-16C-46,-59 -11,-90 0,-130Q42,-68 0,-16Z", 3.7, GOLD, RUBY) + diamond(-72, 6, 27)
        )
    if k == 12:
        bolt = path(
            "M-35,-381H23L-3,-322H33L4,-275H43L-11,-191 1,-254H-31L-14,-301H-46Z", 3.7, GOLD, RUBY
        )
        bolt += path("M-5 -365L-21 -311 -3 -312 -16 -267 11 -263 -8 -203", 3, GEM)
        bolt += mirrored(path("M39,-376L84,-331 57,-301 96,-268 81,-218 29,-195 M60,-335L40,-320", 3.1))
        ring += repeat(8, bolt) + path(star(8, 211, 3), 2.7, GEM) + path(star(8, 407, 1), 3)
        ring += circle(74, 4, GEM) + repeat(8, path("M0,-63L8,-96 0,-114 -8,-96Z", 2, GOLD, RUBY))
    if k == 13:
        blade = path(
            "M0,-404L15,-361 12,-247 5,-230 3,-170 -3,-170 -5,-230 -12,-247 -15,-361Z", 2.8, GOLD, RUBY
        )
        blade += path("M0,-396V-251 M-9,-349L0,-326 9,-349", 2.9, GEM)
        blade += mirrored(
            path(
                "M0,-235Q59,-212 76,-261Q51,-245 34,-254L0,-242 M5,-222L43,-217 18,-202Z",
                2.81,
                GOLD,
                RUBY,
            )
        )
        ring += repeat(12, blade + diamond(-238, 8, 17))
        ring += path(star(12, 371, 5), 2.37) + repeat(
            6, path("M0,-44L18,-59 0,-129 -18,-59Z", 2, GOLD, RUBY) + diamond(-69, 6, 16)
        )
    if k == 14:
        # Two dragons coiling around a pearl. Claws and whiskers interlock.
        body = path(
            "M-379,117C-463,-258 -94,-507 140,-305Q297,-314 379,-198L314,-215 387,-144 311,-159Q337,-97 300,-58L353,24 272,3Q256,67 161,119L213,4Q154,-3 172,-69Q185,-117 137,-158C-7,-324 -321,-178 -379,117Z",
            4,
            GOLD,
            RUBY,
        )
        body += path(
            "M-364,12C-323,-224 -101,-365 117,-241M-357,-51Q-177,-407 52,-292 M109,-232L216,-168 165,-250 302,-188M162,-249Q118,-323 74,-352L125,-333 95,-379 193,-283 M214,-143Q223,-34 289,-5L232,-4 M222,-89Q161,-12 119,-54C73,-139 34,-46 83,-28",
            3.73,
        )
        body += path("M203,-172Q228,-92 282,-87Q270,-132 203,-172Z", 3, GOLD, GEM)
        for i in range(12):
            a = (i - 10) * 0.108
            body += (
                f'<g transform="rotate({a*180/pi})">'
                + path("M0,-364 Q-30,-333 -2,-295 Q-17,-258 8,-218M-9,-278L-26,-248", 2.36)
                + "</g>"
            )
        ring += (
            repeat(2, body)
            + circle(77, 4, GOLD, fill=RUBY)
            + circle(48, 8, GEM)
            + circle(24, 3, GOLD, fill=GEM)
        )
    return ring


def main():
    DEST.mkdir(exist_ok=True)
    with TemporaryDirectory() as temp:
        for k in [3, 10, 11, 12, 13, 14]:
            src = Path(temp) / "inlay.svg"
            src.write_text(
                '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="-500 -500 1000 1000"><rect x="-500" y="-500" width="1000" height="1000"/>'
                + chamber(k)
                + "</svg>"
            )
            subprocess.run(
                ["inkscape", str(src), "--export-filename=" + str(DEST / f"Inlay{k}.png")], check=True
            )


if __name__ == "__main__":
    main()
