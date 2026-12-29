"""Optional, reproducible Blender inputs. The Godot project runs completely offline."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "output" / "songfeng" / "polyhaven"
TEXTURES = ROOT / "native" / "songfeng" / "art" / "Nature"
MANIFEST = json.loads(Path(__file__).with_suffix(".json").read_text())
AGENT = "SongfengStudio/0.3 (https://github.com/zhaoleide/wenjian-story; Godot desktop)"


def source(name):
    path = (TEXTURES if name.endswith(".jpg") else CACHE) / name
    if not path.is_file():
        raise FileNotFoundError(f"Missing {name}. Run python3 tools/songfeng/polyhaven.py")
    blob = path.read_bytes()
    if sha256(blob).hexdigest() != MANIFEST[name]["sha256"]:
        raise ValueError(f"Unexpected contents in {path}")
    return blob


def acquire(offline):
    CACHE.mkdir(parents=True, exist_ok=True)
    for name, entry in MANIFEST.items():
        path = (TEXTURES if name.endswith(".jpg") else CACHE) / name
        if not path.is_file() and not offline:
            url = entry["url"]
            if (
                not url.startswith(
                    (
                        "https://dl.polyhaven.org/file/ph-assets/Models/",
                        "https://dl.polyhaven.org/file/ph-assets/Textures/",
                    )
                )
                or url.split("/")[-1] != name
            ):
                raise ValueError(url)
            with urlopen(Request(url, headers={"User-Agent": AGENT}), timeout=60) as result:
                blob = result.read(8 * 1024 * 1024)
            if sha256(blob).hexdigest() != entry["sha256"]:
                raise RuntimeError(f"Unexpected download from {url}")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(blob)
        print(name, len(source(name)), "bytes verified")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--offline", action="store_true", help="Verify only. Do not download.")
    acquire(parser.parse_args().offline)
