"""Make a local ad-hoc, universal macOS trial with no credentials or network access."""

import argparse
from hashlib import sha256
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

from check_macos import check
from test import GAME, TOOLS, godot, run

TITLE = "问剑山海 · 松风台"


def package(archive):
    if not __debug__:
        raise SystemExit("Run Python with assertions enabled.")
    if archive.suffix != ".zip":
        raise ValueError("Choose a .zip output file.")
    if not shutil.which("rcodesign"):
        raise SystemExit("Install apple-codesign (rcodesign) to sign the Apple Silicon binary.")
    # Fail before importing large models if release metadata is out of sync.
    project = (GAME / "project.godot").read_text()
    expected = re.search(r'^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$', project, re.M)
    assert expected, "Missing semantic version in project.godot"
    version = expected.group(1)
    preset = (GAME / "export_presets.cfg").read_text().splitlines()
    for field in ("short_version", "version"):
        assert (
            f'application/{field}="{version}"' in preset
        ), f"Update {field} in export_presets.cfg to {version}"
    assert version in (TOOLS / "play-mac.txt").read_text().splitlines()[0]
    archive.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=archive.parent) as tmpdir:
        work = Path(tmpdir)
        raw = work / "from-editor.zip"
        print("Importing Godot project and building the universal player...", flush=True)
        godot("--editor", "--import")
        godot("--export-release", "macOS", raw)
        dest = work / "package"
        dest.mkdir()
        with ZipFile(raw) as z:
            for item in z.infolist():
                file = Path(z.extract(item, dest))
                if file.is_file():
                    file.chmod(0o755 if (item.external_attr >> 16) & 0o111 else 0o644)
        app = dest / (TITLE + ".app")
        bundle = app / "Contents"
        meta = plistlib.loads((bundle / "Info.plist").read_bytes())
        assert version == meta["CFBundleShortVersionString"] == meta["CFBundleVersion"]
        assert meta["CFBundleExecutable"] == TITLE
        subprocess.run(["rcodesign", "sign", str(app)], check=True, cwd=work)
        check(app)
        print("Checking game data directly from the macOS bundle...", flush=True)
        run(pack=bundle / "Resources" / (TITLE + ".pck"))
        godot("--script", TOOLS / "notices.gd", "--", dest / "Third-Party.txt")
        shutil.copyfile(TOOLS / "play-mac.txt", dest / "试玩说明.txt")
        notices = (dest / "Third-Party.txt").read_text()
        assert all(
            key in notices for key in ["Godot Engine", "SIL OPEN FONT LICENSE", "Poly Haven", "CC0"]
        )
        # The archive must preserve Unix executable bits and UTF-8 filenames.
        build = work / "verified.zip"
        with ZipFile(build, "w", compression=ZIP_DEFLATED, compresslevel=5) as output:
            for path in sorted(dest.rglob("*")):
                if path.is_file():
                    path.chmod(0o755 if path.parent.name == "MacOS" else 0o644)
                    output.write(path, path.relative_to(dest))
        check(build)
        build.replace(archive)
    print(
        f"{archive} · {archive.stat().st_size / 1048576:.2f} MiB\nSHA-256 {sha256(archive.read_bytes()).hexdigest()}"
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "archive",
        nargs="?",
        type=Path,
        default=GAME.parents[1] / "output" / "songfeng" / "问剑山海-松风台-Mac.zip",
    )
    package(parser.parse_args().archive.resolve())
