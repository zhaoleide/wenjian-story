"""Portable checks for the geometry, articulation points and runtime attributes."""

import argparse
import json
from pathlib import Path
from struct import iter_unpack, unpack_from
from roster import RECIPES, ROWS, PLAIN, SKY

BESTIARY = {row[0] for zone in ROWS for row in zone} | {row[1] for row in PLAIN} | set(SKY)

ROOT = Path(__file__).resolve().parents[2]
LANDMARKS = {
    "AetherBase": {"Karst"},
    "AetherNeedle": {"CloudKarst"},
    "CloudCourier": {"Courier", "PaperL", "PaperR"},
    "FrostBank": {"FrostBank"},
    "FulguriteBank": {"FulguriteBank"},
    "HighLamp": {"LanternStone"},
    "JadeRail": {"MoonRail"},
    "PeachBank": {"PeachBank"},
    "PhoenixWay": {"SolarGate"},
    "StarPavilion": {"StarPavilion"},
    "StormEye": {"ThunderReliquary"},
    "SunPalace": {"HallOfNineSuns"},
    "SunWheel": {"CelestialClock"},
    "WinterJian": {"SwordOfWinter"},
    "WishLamp": {"Votive"},
    "WaterRow": {"Waterside"},
    "QuayRail": {"Wharf"},
    "LightRope": {"TempleFair"},
    "JianStand": {"SwordRack"},
    "WillowPost": {"PracticePost", "WindingArms"},
    "RiverGate": {"DrumGate"},
    "WardWall": {"Battlements"},
    "LanternArch": {"FestivalArch"},
    "RiverInn": {"MerchantInn"},
    "PhoenixHall": {"VermilionHall"},
    "ShellPavilion": {"PearlPorch"},
    "TeaBooth": {"TeaCounter"},
    "LionPlinth": {"JadeLion"},
    "OchreStack": {"Windstone"},
    "RainSpan": {"Causeway", "VermilionRails"},
    "DrownedHouse": {"Tenements"},
    "StormPost": {"Waystone", "SpiritKey"},
    "SummitDial": {"Altar", "Meridian", "Lodestar"},
    "TempestGate": {"TempleSeal"},
    "MistCedar": {"CloudPine"},
    "Islet": {
        "Carapace",
        "Head",
        "Jaw",
        "WhiskerL",
        "WhiskerR",
        "Temple",
        "Tail",
        "ForeL",
        "ForeR",
        "RearL",
        "RearR",
    }
    | {f"TideLamp{j}" for j in range(2, 15)},
    "Drummer": {"Chest", "Head", "Jaw", "Tail", "ThunderWheel", "Clapper"}
    | {s + side for side in "LR" for s in ("Fore", "Rear", "HoofFore", "HoofRear", "Horn", "Seal")},
    "Cinnabar": {"Chest", "Head", "Jaw", "SolarSeal"}
    | {f"Tail{j}" for j in range(9)}
    | {name + side for side in "LR" for name in ("Pinion", "Fan", "Talon")},
    "Astrologer": {"Harness", "Mask", "Clock", "Epicycle"}
    | {p + side for side in "LR" for p in ("Sash", "Veil", "Sun", "Sleeve")},
    "FallsMill": {"Mill", "Waterwheel"},
    "SilkBarge": {"PaintedHull"},
    "StarCourt": {"StarGallery", "Sunwheel"},
    "FrostAbbey": {"SnowHall"},
    "Brazier": {"Ironworks"},
    "MoonShrine": {"MoonWatch"},
    "WindChime": {"Eaves", "StormBells"},
    "PearlScreen": {"LanternFan"},
    "AutumnBell": {"ScarletBelfry", "CopperBell"},
    "MoonKite": {"SilkFinch", "PaperRibbons"},
    "Foxtail": {"FoxFires"},
    "WardenStatue": {"StoneWarden"},
    "HangingSeal": {"ThunderFrame", "Capacitor"},
    "SwordHalo": {"SwordOrbit"},
    "PearlCurrent": {"ReedSerpents"},
    "AmberLily": {"AmberLilySprig"},
    "WhorlFern": {"WhorlFernSprig"},
    "SilkLotus": {"SilkLotusSprig"},
    "CapePeony": {"CapePeonySprig"},
    "GoldenReed": {"GoldenReedSprig"},
    "SpringIris": {"SpringIrisSprig"},
    "BlueOrchid": {"BlueOrchidSprig"},
    "SnowStar": {"SnowStarSprig"},
    "EmberFern": {"EmberFernSprig"},
    "Longyin": {"CloudMaw", "JadeFang", "BarbelL", "BarbelR", "ThunderSpine", "ClawL", "ClawR"},
    "ThunderHall": {"ThunderHall", "Pennants"},
    "CloudSpire": {"CloudSpire", "SilkStreamers"},
    "DragonPier": {"DragonPier"},
    "Span": {"Span"},
    "SkyClock": {"Armillary", "Ecliptic", "Thunderheart", "Astrolabe"},
    "RiverLight": {"RiverLight"},
    "Supper": {"Supper"},
    "Keeper": {"Harness", "Sundial", "ArmR", "ArmL", "Mask", "Vestment"},
    "SealedWish": {"Cage", "Halo", "CordL", "CordR"},
    "Holiday": {"Holiday"},
    "Wish": {"Wish"},
    "Grotto": {"Vault", "Druses", "Lattice", "Roof"},
    "Wayflag": {"Wayflag"},
    "OathLamp": {"OathLamp"},
    "RiftBell": {"RiftBell"},
    "TideMirror": {"TideMirror"},
    "StormSeal": {"StormSeal"},
    "DeepPearl": {"DeepPearl"},
    "DragonGate": {"DragonGate"},
    "SkyJian": {"SkyJian"},
    "StormWheel": {"StormWheel"},
    "GraveArch": {"GraveArch"},
    "SoulLight": {"SoulLight"},
    "VixenArch": {"VixenArch"},
    "Dais": {"Dais"},
    "Crucible": {"Crucible"},
    "CinderCrag": {"CinderCrag"},
    "GlassIce": {"GlassIce"},
    "FrostFir": {"FrostFir"},
    "StormMast": {"StormMast"},
    "MoonBridge": {"MoonBridge"},
    "Blossom": {"Blossom"},
    "MoonDrum": {"MoonDrum"},
    "WolfStockade": {"WolfStockade"},
    "Reliquary": {"Reliquary"},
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
    "Bamboo": {"Bamboo"},
    "Bank": {"Shore"},
    "Bridge": {"Bridge"},
    "Calendula": {"Ursinia"},
    "Forge": {"Furnace"},
    "Grass": {"Meadow"},
    "House": {"House"},
    "Lace": {"Lace"},
    "Lamp": {"Lamp"},
    "Lantern": {"Lantern"},
    "Parapet": {"Rail"},
    "Pillar": {"SwordPillar"},
    "Pottery": {"Dyehouse"},
    "Quay": {"Quay"},
    "Stall": {"Fruits"},
    "Stele": {"Stele"},
    "Steps": {"Steps"},
    "Strings": {"Catenary"},
    "Wisteria": {"Wisteria"},
    "Tinker": {"Mask", "Hammer", "Brush", "Coat"},
    "Host": {"Mask", "Hammer", "Brush", "Coat"},
    "Luan": {"Chest", "Head", "WingL", "WingR", "Tail1", "Tail5"},
    "Empress": {"Chest", "Head", "WingL", "WingR", "Tail1", "Tail6"},
    "Swordguard": {"Harness", "Mask", "ArmL", "ArmR"},
    "Warden": {"Harness", "Mask", "ArmL", "ArmR", "Halo"},
}
PIVOTS = {
    "bird": {"Chest", "Head", "WingL", "WingR"},
    "moth": {"Chest", "Head", "WingL", "WingR"},
    "knight": {"Harness", "Mask", "ArmL", "ArmR"},
    "titan": {"Harness", "Mask", "ArmL", "ArmR", "LegR", "LegL"},
    "beast": {"Chest", "Head", "Tail"}
    | {p + k + s for p in ("", "Paw") for k in ("Fore", "Rear") for s in "LR"},
    "wisp": {"Light", "Halo", "CordL", "CordR"},
    "wyrm": {"Chest", "Head", "ManeL", "ManeR", "Tail"},
    "crawler": {"Shell", "Head"} | {"Leg" + s + str(i) for i in range(4) for s in "LR"},
}
for creature, spec in RECIPES.items():
    LANDMARKS[creature] = PIVOTS[spec[0]]
for creature in ("TempleLord", "SkyRoc", "TempestWyrm"):
    LANDMARKS[creature] = LANDMARKS[creature] | {"StormWheel"}
LANDMARKS["LeiShou"] = PIVOTS["beast"] | {"Mandible", "StormHorn"}
LANDMARKS["ThunderGeneral"] = PIVOTS["titan"] | {"Mallet", "Cincture"} | {f"Drum{k}" for k in range(8)}


for quad in ("MistFox", "SnowQueen", "Roe", "Stag"):
    limbs = {leg + side for side in "LR" for leg in ("Fore", "Rear")}
    LANDMARKS.setdefault(quad, set()).update(
        {"Chest", "Head", "Tail"} | limbs | {"Paw" + n for n in limbs}
    )


def bind_names(document):
    assert len(document["skins"]) == 1
    return [document["nodes"][j]["name"] for j in document["skins"][0]["joints"]]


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
    regional = path.stem.startswith("Set")
    beyond = path.stem == "Beyond"
    fashion = path.stem.startswith("Look")
    clothing = path.stem in ("Regalia", "Finery", "Travellers") or regional or fashion or beyond
    required = {"POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "TEXCOORD_1"}
    if clothing:
        player = (ROOT / "native/songfeng/art/jianxian.glb").read_bytes()
        names = bind_names(json.loads(player[20 : 20 + unpack_from("<I", player, 12)[0]]))
        assert (
            len(set(names)) == 57 and bind_names(doc) == names
        ), "Attachments must match the heroine rig"
        garments = {slot + str(j) for slot in ("Shawl", "Jade", "Blade", "Ring") for j in range(5)}
        if path.stem == "Finery":
            assert found == {"Frostlocks", "Kingfisher", "CloudYoke", "SilkVeil"}
            skills = {
                "Cut",
                "Return",
                "Cleave",
                "Sweep",
                "Ward",
                "Dodge",
                "Thrust",
                "Raise",
                "Vermilion",
                "Frost",
                "Starfall",
                "Thunderbolt",
                "Relay",
                "Flash",
                "Storm",
                "Judgment",
            }
            assert {clip["name"] for clip in doc["animations"]} == {"Forms_" + name for name in skills}
            for clip in doc["animations"]:
                angles = {}
                for track in clip["channels"]:
                    goal = track["target"]
                    if goal["path"] != "rotation":
                        continue
                    joint = doc["nodes"][goal["node"]]["name"]
                    span = clip["samplers"][track["sampler"]]
                    angles[joint] = list(values(span["output"]))
                assert set(angles) == set(names)
                for part in ("ArmR", "ArmL", "ForearmR", "ForearmL", "HandR", "Blade"):
                    keys = angles[part]
                    for a, b in zip(keys, keys[1:]):
                        # Avoid a snapped elbow or grip. The absolute quaternion
                        # dot product must stay above cos(67.5 degrees / 2).
                        assert abs(sum(x * y for x, y in zip(a, b))) > 0.8314, (
                            clip["name"],
                            part,
                            "joint flips",
                        )
        elif path.stem == "Travellers":
            assert found == {k + str(j) for j in range(8) for k in ("Guest", "Edge")}
            assert {clip["name"] for clip in doc["animations"]} == {"Walk", "Bow", "Gather", "Rest"}
            for clip in doc["animations"]:
                joints = {doc["nodes"][t["target"]["node"]]["name"] for t in clip["channels"]}
                assert joints == set(names)
        elif fashion:
            assert not doc.get("animations")
            assert found == {path.stem + suffix for suffix in ("Silk", "Trim", "Comb")}, found
        elif regional:
            assert found == {path.stem + name for name in garments}
            assert not doc.get("animations")
        else:
            if beyond:
                garments = {"Beyond" + str(r) for r in range(5, 9)}
                ceremonies = {"Mist", "Ember", "Crane", "Ascension"}
            else:
                garments.update({"Realm" + str(r) for r in range(1, 5)})
                ceremonies = {"Lotus", "Phoenix", "Moon", "Sun"}
            assert found == garments, found ^ garments
            assert {clip["name"] for clip in doc["animations"]} == ceremonies
            for clip in doc["animations"]:
                targets = [c["target"] for c in clip["channels"]]
                rotation = {doc["nodes"][c["node"]]["name"] for c in targets if c["path"] == "rotation"}
                assert rotation == set(names), (clip["name"], rotation ^ set(names))
                for sampler in clip["samplers"]:
                    times = [t for t, in values(sampler["input"])]
                    assert times[0] == 0 and abs(times[-1] - 2.6) < 0.001
                    assert all(a < b for a, b in zip(times, times[1:]))
        assert all(n.get("skin") == 0 for n in doc["nodes"] if "mesh" in n)
        required = {"POSITION", "NORMAL", "COLOR_0", "WEIGHTS_0", "JOINTS_0"}
    if fashion or beyond:
        required.add("TEXCOORD_0")
    triangle_count = 0
    facets = 0
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            a = primitive["attributes"]
            if path.stem in BESTIARY:
                facets += sum(round(brush * 16) == 15 for brush, _ in values(a["TEXCOORD_1"]))
            if fashion or beyond:
                # Palette roles must be discrete. All UVs are normalized after packing.
                roles = set(tuple(row[:3]) for row in values(a["COLOR_0"]))
                assert all(set(row) <= {0, 1} for row in roles)
                assert len(roles) >= 3
                assert doc["accessors"][a["TEXCOORD_0"]]["normalized"]
                used = {
                    names[bone]
                    for indices, weights0 in zip(values(a["JOINTS_0"]), values(a["WEIGHTS_0"]))
                    for bone, weight in zip(indices, weights0)
                    if weight
                }
                if beyond:
                    assert {
                        "Head",
                        "Train1",
                        "Sash2L",
                        "Ribbon1R",
                        "PendantR",
                        "ShoulderR",
                        "ShoulderL",
                    } <= used
                if beyond or mesh["name"].endswith("Silk"):
                    assert {
                        "Hips",
                        "Spine",
                        "Chest",
                        "ArmL",
                        "ArmR",
                        "CalfR",
                        "CalfL",
                        "Hem3L",
                        "Hem3R",
                        "FootL",
                        "FootR",
                    } <= used
                if mesh["name"].endswith("Comb"):
                    assert "Head" in used
            if clothing:
                assert all(sum(row) == 255 for row in values(a["WEIGHTS_0"])), mesh["name"]
                assert all(max(row) < len(names) for row in values(a["JOINTS_0"])), mesh["name"]
            assert required <= a.keys(), (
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
    if beyond:
        assert 310000 <= triangle_count <= 490000 and size < 18 * 1048576
    if fashion:
        assert 45000 <= triangle_count <= 120000 and size < 4 * 1048576
    if path.stem in ("Islet", "Drummer", "Cinnabar", "Astrologer"):
        assert 32000 <= triangle_count <= 90000 and size < 4 * 1048576
    if path.stem in BESTIARY:
        assert {"FinL", "FinR"} <= found, (path.stem, "missing paired attachments")
        assert facets >= 64, (path.stem, "missing fine carving")
        if path.stem in SKY:
            z, role = SKY[path.stem]
            assert role != 5 and (z < 18 or role != 2) or {"Mandala", "Ephemeris"} <= found
        if path.stem in ("MistFox", "SnowQueen", "IceFox", "PeachFox", "CinderFox", "NineTails"):
            assert {"EarL", "EarR"} <= found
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
        sources.append(art / "Regalia.glb")
        sources.append(art / "Beyond.glb")
        sources.append(art / "Finery.glb")
        sources.extend(art / "Silk" / f"Look{j}.glb" for j in range(12))
        sources.append(art / "Travellers.glb")
        sources.extend(art / "Robes" / f"Set{j}.glb" for j in range(1, 13))
    for file in sources:
        inspect(file)
