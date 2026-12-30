"""Bundle the native project, Blender sources, and offline modeling inputs from a Git checkout."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import plistlib
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

from polyhaven import MANIFEST, source

ROOT = Path(__file__).resolve().parents[2]
OUT = Path("output/songfeng")
HERO = Path("output/jianxian")
GAME = Path("native/songfeng")
ART = GAME / "art"
SOURCES = (
    "native",
    "tools/songfeng",
    "tools/jianxian/*.py",
    "tools/jianxian/art.mjs",
    "tools/jianxian/crane.svg",
    "art/jianxian",
    "art/README.md",
)
README = """问剑山海 · 松风台    {version}    创作工程

本包供编辑与重建。只想试玩请使用 Mac 应用包。

Godot 4.7.2
  导入 native/songfeng/project.godot，等待首次资源导入，按 F5 运行。
  启动场景在运行时布置角色与地图。按 K 查看五境，按 I 试穿。
  操作、历练、存档和打包见 native/README.md。建模说明见 tools/songfeng/README.md。

Blender 4.3.2
  output/songfeng/YunWardrobe.blend    云行舟、装备与四次突破外观
  output/songfeng/Shanhai.blend        全景静态地图，含 {count} 个摆件与八处地形
  output/songfeng/Songfeng.blend       松风台与周边山势
  output/songfeng/Finery.blend         云肩、点翠花钿、发束、披帛与 16 段剑招身法
  output/songfeng/Travellers.blend    八位同道、八把兵器与四段市集动作
  output/songfeng/Regalia.blend        24 个独立的可穿戴部件
  output/songfeng/Set1 至 Set12.blend   十二个地域套系，各含二十个可穿戴部件
  output/songfeng/damask/Look0 至 Look11.blend   十二套时装与头饰
  output/jianxian/yun-xingzhou.blend   角色、表情与 12 个动作

  打开 YunWardrobe，展开「装备」「境界」，用显示器和相机开关切换集合。
  每组保留一项可见。回到炼气可关闭全部境界集合。
  选中 YunXingzhou 骨架，在动作编辑器里切换 32 个动作。
  Forms_ 开头的为新版攻击和身法，Cut、Return、Cleave 依次接续。
  依次选择 Lotus、Phoenix、Moon、Sun，查看从筑基到化神的四段突破动作。
  全景与角色工程已打包贴图。各独立模型保留网格、顶点色与材质编号。
  Blender 灯光与材质供编辑参考。实时染色、剑光、天气和交互在 Godot 中查看。

离线重建
  游戏用的 GLB 在 native/songfeng/art，建筑、山石、植被、居民与妖灵在 Stage。
  本包包含模型工具、原画、已转换的贴图及 Poly Haven 源几何，无需再次下载这些素材。
  重建角色可在 Songfeng 目录执行以下命令，产物写入 assets/jianxian.glb。
  mkdir -p assets
  blender -b --factory-startup --python-exit-code 1 --python tools/jianxian/build.py

  环境素材作者、链接与 CC0 许可见 native/songfeng/art/Nature/CREDITS.txt。
  字体授权见 native/songfeng/fonts/OFL.txt。Godot 及依赖的许可见 Third-Party.txt。
  网页游戏、Node 依赖清单与完整仓库见 https://github.com/zhaoleide/wenjian-story
"""


def inputs():
    # Use a narrow Git manifest. Never traverse editor caches, saves or the full output directory.
    names = subprocess.check_output(["git", "ls-files", "-z", "--", *SOURCES], cwd=ROOT)
    files = {Path(name) for name in names.decode().split("\0") if name}
    models = {p.stem for p in files if p.parent == ART / "Stage" and p.suffix == ".glb"}
    if not models or GAME / "project.godot" not in files or ART / "Regalia.glb" not in files:
        raise ValueError("Missing game sources. Stage the native project and tools first.")
    files.update(
        OUT / (model + ".blend")
        for model in models | {"Regalia", "Finery", "Travellers", "YunWardrobe", "Songfeng", "Shanhai"}
    )
    for index in range(1, 13):
        outfit = ART / "Robes" / f"Set{index}.glb"
        if (
            outfit not in files
            or (ROOT / outfit).read_bytes() != (ROOT / OUT / outfit.name).read_bytes()
        ):
            raise ValueError(f"Missing or stale outfit: {outfit}")
        files.add(OUT / f"Set{index}.blend")
    for index in range(12):
        for name in (f"Look{index}.glb", f"Pattern{index}.png"):
            model = ART / "Silk" / name
            export = ROOT / OUT / "damask" / name
            if model not in files or (ROOT / model).read_bytes() != export.read_bytes():
                raise ValueError(f"Missing or stale costume: {model}")
        files.add(OUT / "damask" / f"Look{index}.blend")
    files.update([OUT / "Regions.json", OUT / "Terrace.json", HERO / "yun-xingzhou.blend"])
    files.update(HERO / file for file in ("face.jpg", "brocade.jpg", "comb.jpg", "fibres.png"))
    for name in MANIFEST:
        source(name)  # Validate geometry and texture hashes.
        if name.endswith((".gltf", ".bin")):
            files.add(OUT / "polyhaven" / name)
    for name in ("Terrace.json", "Regalia.glb", "Finery.glb", "Travellers.glb"):
        if (ROOT / OUT / name).read_bytes() != (ROOT / ART / name).read_bytes():
            raise ValueError(f"Source differs from Godot copy: {name}")
    for path in files:
        local = ROOT / path
        if not local.is_file() or local.resolve() != local or not local.is_relative_to(ROOT):
            raise ValueError(path)
        if {".godot", ".git", ".env", "node_modules", "__pycache__"} & set(path.parts):
            raise ValueError(path)
    return sorted(files)


def package(archive, mac):
    if archive.suffix != ".zip" or archive.resolve() == mac.resolve():
        raise ValueError("Choose a separate .zip for the studio project")
    files = inputs()
    with ZipFile(mac) as app:
        metadata = next(name for name in app.namelist() if name.endswith(".app/Contents/Info.plist"))
        version = plistlib.loads(app.read(metadata))["CFBundleShortVersionString"]
        if f'config/version="{version}"' not in (ROOT / GAME / "project.godot").read_text():
            raise ValueError("macOS player and project versions differ")
        notices = app.read("Third-Party.txt")
    count = sum(
        len(json.loads((ROOT / OUT / file).read_text())["pieces"])
        for file in ("Terrace.json", "Regions.json")
    )
    archive.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=archive.parent) as work:
        temp = Path(work) / "source.zip"
        with ZipFile(temp, "w", ZIP_DEFLATED, compresslevel=5) as output:
            output.writestr("Songfeng/请先读我.txt", README.format(version=version, count=count))
            output.writestr("Songfeng/Third-Party.txt", notices)
            for path in files:
                output.write(ROOT / path, "Songfeng/" + path.as_posix())
        with ZipFile(temp) as check:
            if len(set(check.namelist())) != len(files) + 2 or check.testzip() is not None:
                raise ValueError("Invalid archive")
        temp.replace(archive)
    for suffix in (".glb", ".blend"):
        print(sum(path.suffix == suffix for path in files), suffix)
    digest = sha256()
    with archive.open("rb") as stream:
        for block in iter(lambda: stream.read(1 << 20), b""):
            digest.update(block)
    archive.with_suffix(".sha256").write_text(f"{digest.hexdigest()}  {archive.name}\n")
    print(f"{archive} · {archive.stat().st_size/1048576:.2f} MiB · {digest.hexdigest()}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument(
        "--mac", type=Path, required=True, help="Corresponding Mac zip for the exact engine notices"
    )
    args = cli.parse_args()
    package(args.archive, args.mac)
