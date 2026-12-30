"""Run the isolated native checks against the source project or an exported PCK."""

import argparse
import os
from pathlib import Path
import subprocess

TOOLS = Path(__file__).resolve().parent
GAME = TOOLS.parents[1] / "native" / "songfeng"
SUITES = {
    "sky_post": "SKY_POST 0 failures",
    "sky_letters": "SKY_LETTERS 0 failures",
    "sky_silk": "SKY_SILK 0 failures",
    "sky_effects": "SKY_EFFECTS 0 failures",
    "sky_clearance": "SKY_CLEARANCE 0 failures",
    "sky_codex": "SKY_CODEX 0 failures",
    "sky_input": "SKY_INPUT 0 failures",
    "sky_world": "SKY_WORLD 0 failures",
    "sky_hosts": "SKY_HOSTS 0 failures",
    "mandate": "MANDATE 0 failures",
    "cloud_hunt": "CLOUD_HUNT 0 failures",
    "celestial_record": "CELESTIAL_RECORD 0 failures",
    "skyways": "SKYWAYS 0 failures",
    "dueltest": "CHECKS 0 failures",
    "profiletest": "PROFILE 0 failures",
    "ranks": "RANKS 0 failures",
    "treasury": "TREASURY 0 failures",
    "hinterland": "HINTERLAND 0 failures",
    "journey": "JOURNEY 0 failures",
    "practice": "PRACTICE 0 failures",
    "thunder": "THUNDER 0 failures",
    "regalia": "REGALIA 0 failures",
    "finale": "FINALE 0 failures",
    "lanterns": "LANTERNS 0 failures",
    "pages": "PAGES 0 failures",
    "curtain": "CURTAIN 0 failures",
    "stagecraft": "STAGECRAFT 0 failures",
    "volumes": "VOLUMES 0 failures",
    "atelier": "ATELIER 0 failures",
    "portraits": "PORTRAITS 0 failures",
    "silk": "SILK 0 failures",
    "survey": "SURVEY 0 failures",
    "wilds": "WILDS 0 failures",
    "trails": "TRAILS 0 failures",
    "geography": "GEOGRAPHY 0 failures",
    "landscapes": "LANDSCAPES 0 failures",
    "outskirts": "OUTSKIRTS 0 failures",
    "stormcoast": "STORMCOAST 0 failures",
    "stormroad": "STORMROAD 0 failures",
    "fieldbook": "FIELDBOOK 0 failures",
    "fieldforms": "FIELDFORMS 0 failures",
    "stormterrain": "STORMTERRAIN 0 failures",
    "stormhills": "STORMHILLS 0 failures",
    "stormgates": "STORMGATES 0 failures",
    "stormspirits": "STORMSPIRITS 0 failures",
    "stormchart": "STORMCHART 0 failures",
    "gazetteer": "GAZETTEER 0 failures",
    "citylife": "CITYLIFE 0 failures",
    "stormscroll": "STORMSCROLL 0 failures",
    "breaker": "BREAKER 0 failures",
    "insignia": "INSIGNIA 0 failures",
    "charge": "CHARGE 0 failures",
    "legibility": "LEGIBILITY 0 failures",
    "resonators": "RESONATORS 0 failures",
    "apparition": "APPARITION 0 failures",
    "drake": "DRAKE 0 failures",
    "prelude": "PRELUDE 0 failures",
    "peal": "PEAL 0 failures",
    "skyfall": "SKYFALL 0 failures",
    "thump": "THUMP 0 failures",
    "stormfx": "STORMFX 0 failures",
    "scholar": "SCHOLAR 0 failures",
    "menagerie": "MENAGERIE 0 failures",
    "raiments": "RAIMENTS 0 failures",
    "fitting": "FITTING 0 failures",
    "controls": "INPUT 0 failures",
    "vista": "VISTA 0 failures",
    "advancement": "ADVANCEMENT 0 failures",
    "pilgrimage": "PILGRIMAGE 0 failures",
    "siege": "SIEGE 0 failures",
    "navigation": "NAVIGATION 0 failures",
    "expedition": "EXPEDITION 0 failures",
    "landmarks": "LANDMARKS 0 failures",
    "flighttest": "FLIGHT 0 failures",
    "spells": "SPELLS 0 failures",
    "resonance": "RESONANCE 0 failures",
    "recital": "RECITAL 0 failures",
    "pursuit": "PURSUIT 0 failures",
    "trophies": "TROPHIES 0 failures",
    "patrol": "PATROL 0 failures",
    "clearance": "CLEARANCE 0 intersections",
    "finery": "FINERY 0 failures",
    "forms": "FORMS 0 failures",
    "reactions": "REACTIONS 0 failures",
    "impacts": "IMPACTS 0 failures",
    "cinema": "CINEMA 0 failures",
    "contact": "CONTACT 0 failures",
    "sunlight": "SUNLIGHT 0 failures",
    "monsoon": "MONSOON 0 failures",
    "travellers": "TRAVELLERS 0 failures",
    "encounters": "ENCOUNTERS 0 failures",
    "budget": "BUDGET 0 failures",
    "awaken": "AWAKEN 0 failures",
    "loadout": "LOADOUT 0 failures",
    "schools": "SCHOOLS 0 failures",
    "phenomena": "PHENOMENA 0 failures",
    "ascension": "ASCENSION 0 failures",
    "duels": "DUELS 0 failures",
    "lineage": "LINEAGE 0 failures",
    "reflections": "REFLECTIONS 0 failures",
    "ninefold": "NINEFOLD 0 failures",
    "illuminations": "ILLUMINATIONS 0 failures",
    "challenge": "CHALLENGE 0 failures",
    "directions": "DIRECTIONS 0 failures",
    "adornments": "ADORNMENTS 0 failures",
    "regents": "REGENTS 0 failures",
    "guardians": "GUARDIANS 0 failures",
    "incursions": "INCURSIONS 0 failures",
    "sigils": "SIGILS 0 failures",
    "portents": "PORTENTS 0 failures",
    "starboard": "STARBOARD 0 failures",
    "omens": "OMENS 0 failures",
    "starhunt": "STARHUNT 0 failures",
    "scenic": "SCENIC 0 failures",
    "ornaments": "ORNAMENTS 0 failures",
    "footfalls": "FOOTFALLS 0 failures",
    "wildflowers": "WILDFLOWERS 0 failures",
    "vistas": "VISTAS 0 failures",
    "edition": "EDITION 0 failures",
    "smoke": "SMOKE 0 problems",
    "shutdown": "CLOSE pending loot saved",
    "endurance": "ENDURANCE auto=true stale=0",
}


def godot(*flags, expected=None, pack=None):
    cmd = [os.getenv("GODOT", "godot"), "--headless"]
    workdir = GAME
    if pack is None:
        cmd.extend(["--path", str(GAME)])
    else:
        workdir = pack.resolve().parent
        cmd.extend(["--main-pack", str(pack.resolve())])
    proc = subprocess.run(
        [*cmd, *map(str, flags)], cwd=workdir, capture_output=True, text=True, timeout=240
    )
    lines = proc.stdout + proc.stderr
    if (
        proc.returncode
        or (expected and expected not in lines)
        or any(word in lines for word in ("ERROR:", "WARNING:", "FAIL "))
    ):
        print(lines[-6000:])
        raise SystemExit(f"Failed to run {cmd[0]} {' '.join(map(str, flags))}")
    if expected:
        print(lines.strip(), flush=True)


def run(pack=None, skip_import=False):
    if pack is None and not skip_import:
        godot("--editor", "--import")
    for suite, marker in SUITES.items():
        print(f"\n--- {suite} ---", flush=True)
        godot(
            "--script",
            TOOLS / "tests" / (suite + ".gd"),
            "--quit-after",
            260,
            "--",
            "--probe",
            expected=marker,
            pack=pack,
        )
    print(f"All {len(SUITES)} suites passed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pack", type=Path, help="Test the exact game pack in an exported application.")
    parser.add_argument("--skip-import", action="store_true", help="Use already imported assets.")
    args = parser.parse_args()
    run(args.pack, args.skip_import)
