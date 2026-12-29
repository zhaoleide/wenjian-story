"""Portable checks for the geometry, articulation points and runtime attributes."""

import argparse
import json
from pathlib import Path
from struct import iter_unpack, unpack_from

ROOT = Path(__file__).resolve().parents[2]
LANDMARKS = {
    "Pine": {"Pine", "Needles"},
    "RedCrown": {"WhiteCrane", "WingL", "FanL", "WingR", "FanR"},
    "Thicket": {"Fern", "Sorrel", "MossRock"},
    "Shoal": {"MossRock"},
    "Peak": {"Granite"},
    "Ridge": {"Granite", "Slate", "Limestone"},
    "Cloudblade": {"Xuan"},
    "Gate": {"Door", "Cloth", "Inscription"},
    "Court": {"Paving", "CloudRim", "Foundation"},
    "Maple": {"Tree", "Leaves"},
    "Hall": {"Hall"},
    "Tower": {"Tower"},
    "Garden": {"Grass", "Flowers", "Stones"},
    "MistFox": {"Chest", "Head", "ForeL", "ForeR", "RearL", "RearR", "Tail"},
    "SnowQueen": {
        "Chest",
        "Head",
        "ForeL",
        "ForeR",
        "RearL",
        "RearR",
        "Tail",
        "Tail2",
        "Tail3",
        "Tail4",
        "Tail5",
    },
    "Wick": {"Light", "Halo", "CordL", "CordR"},
}


def inspect(path):
    blob = path.read_bytes()
    magic, version, size, n, typ = unpack_from("<5I", blob)
    assert (magic, version, size, typ) == (0x46546C67, 2, len(blob), 0x4E4F534A)
    doc = json.loads(blob[20 : 20 + n])
    binary = memoryview(blob)[28 + n :]

    def values(accessor):
        a = doc["accessors"][accessor]
        view = doc["bufferViews"][a["bufferView"]]
        pos = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        fmt = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[a["componentType"]]
        assert not view.get("byteStride") and not a.get("sparse")
        dim = {"VEC2": 2, "VEC3": 3, "VEC4": 4, "SCALAR": 1}[a["type"]]
        unit = {"B": 1, "H": 2, "I": 4, "f": 4}[fmt]
        end = pos + a["count"] * dim * unit
        return iter_unpack("<" + str(dim) + fmt, binary[pos:end])

    found = {n["name"] for n in doc["nodes"] if "mesh" in n}
    assert not LANDMARKS.get(path.stem, set()) - found, (path.stem, found)
    triangle_count = 0
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            a = primitive["attributes"]
            assert {"POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "TEXCOORD_1"} <= a.keys(), (
                mesh["name"],
                a,
            )
            count = doc["accessors"][a["POSITION"]]["count"]
            assert count > 0 and all(doc["accessors"][a[k]]["count"] == count for k in a)
            assert all(-250 < v < 250 for xyz in values(a["POSITION"]) for v in xyz)
            assert all(0.97 < x * x + y * y + z * z < 1.03 for x, y, z in values(a["NORMAL"])), mesh[
                "name"
            ]
            assert all(0 <= v < count for (v,) in values(primitive["indices"]))
            triangle_count += doc["accessors"][primitive["indices"]]["count"] // 3
    assert not doc.get("images"), "Keep reusable map textures separate from mesh data"
    print(f"{path.stem:12} {len(found):3} parts  {triangle_count:7} tris   {size / 1048576:.2f} MiB")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("files", type=Path, nargs="*")
    args = parser.parse_args()
    if not __debug__:
        raise SystemExit("Run Python with assertions enabled")
    if args.files:
        sources = args.files
    else:
        art = ROOT / "native/songfeng/art"
        sources = sorted((art / "Stage").glob("*.glb"))
        required = {p["model"] for p in json.loads((art / "Terrace.json").read_text())["pieces"]}
        missing = (required | set(LANDMARKS)) - {s.stem for s in sources}
        assert not missing, missing
    for file in sources:
        inspect(file)
