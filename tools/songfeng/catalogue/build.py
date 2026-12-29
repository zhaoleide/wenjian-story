"""Embed all front and back poses, inputs and icons in a single offline page."""

import argparse
from base64 import b64encode
from pathlib import Path
import json

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parents[2]
ART = ROOT / "native/songfeng/art"


def embed(file):
    blob = file.read_bytes()
    if blob[:4] != b"RIFF" or blob[8:12] != b"WEBP":
        raise ValueError(file)
    return "data:image/webp;base64," + b64encode(blob).decode()


def build(frames, output):
    data = json.loads((frames / "index.json").read_text())
    poses = {}
    for view in ["front", "rear"]:
        poses[view] = [
            [embed(frames / f"{view}-{realm}-{tier}.webp") for tier in range(6)] for realm in range(5)
        ]
    if len({pose for entries in poses.values() for row in entries for pose in row}) != 60:
        raise ValueError("One or more views are duplicates.")
    template = (TOOLS / "page.html").read_text()
    for key, value in {
        "LOGO": embed(ART / "logo.webp"),
        "SPELLS": embed(ART / "arts.webp"),
        "BOOK": json.dumps(data, ensure_ascii=False).replace("<", r"\u003c"),
        "IMAGES": json.dumps(poses, separators=(",", ":")),
    }.items():
        template = template.replace("__" + key + "__", value)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(template)
    print(output, output.stat().st_size, "bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("frames", type=Path)
    parser.add_argument("output", type=Path)
    argv = parser.parse_args()
    build(argv.frames, argv.output)
