"""blender --background --factory-startup --python-exit-code 1 --python tools/songfeng/build.py -- [models]"""

import sys
from pathlib import Path
from importlib import import_module

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from forge import make, OUT
from check_models import inspect
from roster import RECIPES
from relief import finish
from functools import partial

from vistas import KIT as VIEWS
from rainworks import KIT as PLAIN
from watertown import KIT as TOWN
from flora import KIT as WILD
from divinities import KIT as WARDENS
from upper_air import KIT as HEAVEN

LIBRARY = {
    **{k: "upper_air." + f.__name__ for k, f in HEAVEN.items()},
    **{k: "watertown." + f.__name__ for k, f in TOWN.items()},
    **{k: "rainworks." + f.__name__ for k, f in PLAIN.items()},
    **{k: "divinities." + f.__name__ for k, f in WARDENS.items()},
    **{k: "flora." + f.__name__ for k, f in WILD.items()},
    **{k: "vistas." + f.__name__ for k, f in VIEWS.items()},
    "Keeper": "festival.keeper",
    "SealedWish": "festival.seals",
    "Holiday": "festival.streetlight",
    "Wish": "festival.lantern",
    "RiverLight": "festival.lotus",
    "Supper": "festival.supper",
    "Grotto": "wayside.grotto",
    "Wayflag": "wayside.wayflag",
    "OathLamp": "wayside.oath_lamp",
    "RiftBell": "wayside.rift_bell",
    "TideMirror": "talismans.mirror",
    "StormSeal": "talismans.seal",
    "DeepPearl": "talismans.pearl",
    "DragonGate": "sanctuaries.dragon_gate",
    "SkyJian": "sanctuaries.sky_jian",
    "Longyin": "longyin.dragon",
    "ThunderHall": "fulmination.palace",
    "CloudSpire": "fulmination.conductor",
    "DragonPier": "fulmination.pier",
    "Span": "fulmination.span",
    "SkyClock": "fulmination.armillary",
    "StormWheel": "sanctuaries.thunder_drum",
    "GraveArch": "sanctuaries.grave_arch",
    "SoulLight": "sanctuaries.soul_light",
    "VixenArch": "sanctuaries.vixen_arch",
    "Dais": "sanctuaries.dais",
    "Crucible": "landscapes.crucible",
    "CinderCrag": "landscapes.crag",
    "GlassIce": "landscapes.ice",
    "FrostFir": "landscapes.fir",
    "StormMast": "landscapes.storm_mast",
    "MoonBridge": "landscapes.moon_bridge",
    "Blossom": "landscapes.peach",
    "MoonDrum": "landscapes.moon_drum",
    "WolfStockade": "landscapes.stockade",
    "Reliquary": "landscapes.reliquary",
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
assert not RECIPES.keys() & LIBRARY.keys(), "An environment model shadows a creature"
LIBRARY.update({name: "menagerie.make_creature" for name in RECIPES})
for name in (sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []) or LIBRARY:
    module, fn = LIBRARY[name].split(".")
    build = getattr(import_module(module), fn)
    model = partial(build, *RECIPES[name]) if name in RECIPES else build
    make(name, partial(finish, name, model))
    inspect(OUT / "models" / f"{name}.glb")
