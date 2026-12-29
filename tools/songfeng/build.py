"""blender --background --factory-startup --python-exit-code 1 --python tools/songfeng/build.py -- [models]"""

import sys
from pathlib import Path
from importlib import import_module

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from forge import make, OUT
from check_models import inspect

LIBRARY = {
    "Forge": "artisan.smithy",
    "Strings": "artisan.strings",
    "Tinker": "artisan.tinker",
    "Host": "artisan.host",
    "Swordguard": "bestiary.sentinel",
    "Warden": "bestiary.lord",
    "Luan": "bestiary.bird",
    "Empress": "bestiary.firebird",
    "Roe": "bestiary.roe",
    "Stag": "bestiary.stag",
    "House": "settlement.dwelling",
    "Stall": "settlement.fruits",
    "Pottery": "settlement.ceramics",
    "Stele": "settlement.stone",
    "Pillar": "settlement.needle",
    "Grass": "grove.pasture",
    "Calendula": "grove.calendula",
    "Lace": "grove.lace",
    "Bamboo": "grove.bamboo",
    "Wisteria": "grove.blossom",
    "Court": "terrace.court",
    "Parapet": "terrace.parapet",
    "Steps": "terrace.steps",
    "Gate": "timbers.gate",
    "Hall": "timbers.hall",
    "Tower": "timbers.tower",
    "Lantern": "timbers.lantern",
    "Lamp": "timbers.lamp",
    "Bridge": "timbers.bridge",
    "Maple": "garden.maple",
    "Garden": "garden.garden",
    "Peak": "natural.peak",
    "Ridge": "natural.ridge",
    "Thicket": "natural.thicket",
    "Shoal": "natural.shoal",
    "Pine": "garden.pine",
    "RedCrown": "crane.crane",
    "Cloudblade": "sword.cloud",
    "Quay": "garden.quay",
    "Bank": "garden.bank",
    "MistFox": "spirits.fox",
    "SnowQueen": "spirits.queen",
    "Wick": "spirits.wick",
}
for name in (sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []) or LIBRARY:
    module, fn = LIBRARY[name].split(".")
    make(name, getattr(import_module(module), fn))
    inspect(OUT / "models" / f"{name}.glb")
