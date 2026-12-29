"""Validate our universal ad hoc Mac bundle or its ZIP on the build host.

Checks the distribution artifact, architectures, signed resources, metadata and
every signed page. Apple notarization and a real Metal run are separate tests.
"""

import argparse
from hashlib import sha256
from pathlib import Path, PurePosixPath
import plistlib
from struct import unpack_from
from zipfile import ZipFile

ARCH = {0x01000007: "x86_64", 0x0100000C: "arm64"}


def verify_binary(binary, info, resources, identity):
    magic, n = unpack_from(">2I", binary)
    assert magic == 0xCAFEBABE and n == 2, "Expected a universal binary"
    slices = set()
    for i in range(n):
        cpu, _, offset, length, align = unpack_from(">5I", binary, 8 + i * 20)
        name = ARCH[cpu]
        assert offset % (1 << align) == 0 and offset + length <= len(binary)
        image = memoryview(binary)[offset : offset + length]
        header = unpack_from("<8I", image)
        assert header[0] == 0xFEEDFACF and header[1] == cpu and header[3] == 2
        pos = 32
        signature = None
        for _ in range(header[4]):
            cmd, size = unpack_from("<2I", image, pos)
            if cmd == 0x1D:  # LC_CODE_SIGNATURE
                start, size_sig = unpack_from("<2I", image, pos + 8)
                signature = image[start : start + size_sig]
            if cmd == 0x32:  # LC_BUILD_VERSION
                platform, minimum = unpack_from("<II", image, pos + 8)
                assert platform == 1
                print(f"{name} Mach-O deployment target {minimum >> 16}.{(minimum >> 8) & 255}")
            assert size >= 8
            pos += size
        assert signature and pos == header[5] + 32
        magic, length, count = unpack_from(">3I", signature)
        assert magic == 0xFADE0CC0 and length <= len(signature)
        blobs = {}
        for j in range(count):
            slot, off = unpack_from(">2I", signature, 12 + j * 8)
            size = unpack_from(">I", signature, off + 4)[0]
            blobs[slot] = signature[off : off + size]
        cd = blobs[0]
        magic, _, _, flags, hashes, ident, special, pages, limit, size, kind, _, log2 = unpack_from(
            ">9I4B", cd
        )
        assert magic == 0xFADE0C02 and flags & 2 and special >= 3, "Expected CS_ADHOC"
        assert bytes(cd[ident:]).split(b"\0", 1)[0].decode() == identity
        assert kind == 2 and size == 32 and limit == start
        step = 1 << log2
        assert pages == (limit + step - 1) // step
        for index, blob in enumerate((info, blobs[2], resources), start=1):
            expected = cd[hashes - index * size : hashes - (index - 1) * size]
            assert sha256(blob).digest() == expected, (name, "special slot", index)
        for index in range(pages):
            segment = image[index * step : min((index + 1) * step, limit)]
            expected = cd[hashes + index * size : hashes + (index + 1) * size]
            assert sha256(segment).digest() == expected, (name, "page", index)
        print(f"{name} verified {pages} code pages, Info.plist, requirements and resource seal")
        slices.add(name)
    assert slices == set(ARCH.values())


def verify_bundle(read, mode, paths):
    info = read("Info.plist")
    meta = plistlib.loads(info)
    identity = meta["CFBundleIdentifier"]
    title = meta["CFBundleExecutable"]
    mac = "MacOS/" + title
    assert meta["CFBundlePackageType"] == "APPL" and identity == "io.github.zhaoleide.wenjian.songfeng"
    assert mode(mac) & 0o111 == 0o111, "macOS binary must stay executable"
    resources = read("_CodeSignature/CodeResources")
    seal = plistlib.loads(resources)["files2"]
    assert set(seal) == {p for p in paths if p.startswith("Resources/")}
    assert read("Resources/icon.icns").startswith(b"icns")
    pck = "Resources/" + title + ".pck"
    assert read(pck).startswith(b"GDPC")
    for name, entry in seal.items():
        assert entry["hash2"] == sha256(read(name)).digest(), name
    print(f"{len(seal)} resources verified. Game data SHA-256 {seal[pck]['hash2'].hex()}")
    verify_binary(read(mac), info, resources, identity)
    print(f"OK · {meta['CFBundleDisplayName']} {meta['CFBundleShortVersionString']} · ad hoc")


def check(path):
    if path.is_dir():
        root = path / "Contents"
        verify_bundle(
            lambda name: (root / name).read_bytes(),
            lambda name: (root / name).stat().st_mode,
            [file.relative_to(root).as_posix() for file in root.rglob("*") if file.is_file()],
        )
        return
    with ZipFile(path) as archive:
        names = [item.filename for item in archive.infolist() if not item.is_dir()]
        assert len(names) == len(set(names))
        assert all(
            not PurePosixPath(p).is_absolute() and ".." not in PurePosixPath(p).parts for p in names
        )
        apps = [p[: -len("Info.plist")] for p in names if p.endswith(".app/Contents/Info.plist")]
        assert len(apps) == 1
        prefix = apps[0]
        verify_bundle(
            lambda name: archive.read(prefix + name),
            lambda name: archive.getinfo(prefix + name).external_attr >> 16,
            [p[len(prefix) :] for p in names if p.startswith(prefix)],
        )
        assert archive.testzip() is None


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("path", type=Path)
    if not __debug__:
        raise SystemExit("Run Python with assertions enabled")
    check(parser.parse_args().path)
