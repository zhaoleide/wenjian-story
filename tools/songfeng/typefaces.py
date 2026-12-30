"""Subset the SIL Open Font License CJK fonts to the strings used in the Godot client."""

import re
import sys
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
PROJECT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "native/songfeng"
FONT_HOME = Path("/usr/share/fonts/opentype/noto")
DEST = PROJECT / "fonts"
DEST.mkdir(exist_ok=True, parents=True)
strokes = "".join(chr(n) for n in range(32, 127))
strokes += "问剑山海云行舟松風臺松风台归灯玄灵穿林燕回雪逐风踏流剑心天门一二三四五六七八九十百千零万亿两第层玄青凝丹金灵药月澄绫袖枫斩"
strokes += "·—–「」『』… × ÷ ≈ ◆ ◇ • 。《》，、！？（）／％Ｕ ⅠⅡⅢ ↑ ↓ ← → ＋ －　"
for script in sorted((PROJECT / "scripts").glob("*.gd")):
    strokes += "".join(re.findall(r"[^\x00-\x7F]", script.read_text()))
for source in ("StormSpirits.json", "SkyHosts.json"):
    strokes += (PROJECT / "art" / source).read_text().strip()
strokes = "".join(sorted(set(strokes)))
copyrights = set()
for family, style, label in [
    ("NotoSerifCJK", "Bold", "Pine"),
    ("NotoSansCJK", "Regular", "Mist"),
    ("NotoSansCJK", "Bold", "Bronze"),
]:
    font = TTFont(FONT_HOME / (family + "-" + style + ".ttc"), fontNumber=2, recalcTimestamp=False)
    copyrights.add(font["name"].getDebugName(0))
    options = subset.Options()
    options.layout_features = ["kern", "liga", "ccmp"]
    options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
    options.name_languages = ["*"]
    options.notdef_glyph = True
    options.notdef_outline = True
    sub = subset.Subsetter(options=options)
    sub.populate(text=strokes)
    sub.subset(font)
    for record in font["name"].names:
        if record.nameID in (1, 3, 4, 6):
            name = "Songfeng " + label
            record.string = (name.replace(" ", "") if record.nameID == 6 else name).encode(
                record.getEncoding()
            )
    face = font["CFF "].cff
    face.fontNames[0] = "Songfeng" + label
    face.topDictIndex[0].FullName = "Songfeng " + label
    face.topDictIndex[0].FamilyName = "Songfeng " + label
    table = font.getBestCmap()
    missing = [char for char in strokes if ord(char) not in table]
    font.save(DEST / (label + ".otf"))
    print(label, len(table), "glyphs, missing", "".join(missing))
license_text = (
    Path("/usr/share/doc/fonts-noto-cjk/copyright")
    .read_text()
    .split("\nLicense: SIL-1.1\n")[-1]
    .split("\nLicense: GPL-3+")[0]
)
license_text = "\n".join("" if line.strip() == "." else line[1:] for line in license_text.splitlines())
(DEST / "OFL.txt").write_text(
    "Noto Serif CJK SC and Noto Sans CJK SC subsets for Songfeng Terrace\n"
    + "\n".join(sorted(copyrights))
    + "\n\n"
    + license_text
    + "\n"
)
