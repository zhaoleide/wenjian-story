"""One shared roster maps each area/role to a mesh, rig and paint recipe."""

import json
from pathlib import Path

STOCK = Path(__file__).resolve().parents[2] / "native/songfeng/art/Spirits.json"
ROWS = json.loads(STOCK.read_text())
RECIPES = {
    row[0]: (row[1], row[2], *(int(h, 16) for h in row[3:]))
    for group in ROWS
    for row in group
    if len(row) > 2
}
assert len(ROWS) == 15 and len({row[0] for group in ROWS for row in group}) == 70
assert len(RECIPES) == 61

PLAIN = json.loads(STOCK.with_name("StormSpirits.json").read_text())
assert len({row[0] for row in PLAIN}) == len({row[1] for row in PLAIN}) == 12
assert all(row[1] not in RECIPES and len(row) == 8 for row in PLAIN)
RECIPES.update({row[1]: (row[2], row[3], *(int(h, 16) for h in row[4:7])) for row in PLAIN})
