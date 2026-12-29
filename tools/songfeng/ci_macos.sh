#!/usr/bin/env bash
# Cross-build on Ubuntu x86_64, using the same exporter and tests as a local build.
set -euo pipefail
cd "$(dirname "$0")/../.."

work="$PWD/output/mac-tools"
dest="$PWD/output/mac-release"
export XDG_DATA_HOME="$work/share"
export XDG_CONFIG_HOME="$work/config"
export XDG_CACHE_HOME="$work/cache"
export XDG_RUNTIME_DIR="$work/run"
export PATH="$work/bin:$PATH"
templates="$XDG_DATA_HOME/godot/export_templates/4.7.2.stable"
mkdir -p "$work/bin" "$templates" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR" "$dest"
chmod 700 "$XDG_RUNTIME_DIR"

fetch() {
    local url="$1" file="$work/$2" expected="$3"
    if [[ ! -f "$file" ]]; then
        curl --fail --silent --show-error --location --retry 3 --max-time 600 \
            --output "$file.part" "$url"
        mv "$file.part" "$file"
    fi
    printf '%s  %s\n' "$expected" "$file" | sha256sum --check -
}

godot_release="https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable"
fetch "${godot_release}_linux.x86_64.zip" godot.zip \
    cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4
fetch "${godot_release}_export_templates.tpz" templates.tpz \
    f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011
fetch "https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign/0.29.0/apple-codesign-0.29.0-x86_64-unknown-linux-musl.tar.gz" rcodesign.tar.gz \
    dbe85cedd8ee4217b64e9a0e4c2aef92ab8bcaaa41f20bde99781ff02e600002

unzip -p "$work/godot.zip" Godot_v4.7.2-stable_linux.x86_64 > "$work/bin/godot"
chmod +x "$work/bin/godot"
unzip -oqj "$work/templates.tpz" templates/macos.zip templates/version.txt -d "$templates"
tar -xzf "$work/rcodesign.tar.gz" --strip-components=1 -C "$work/bin" \
    apple-codesign-0.29.0-x86_64-unknown-linux-musl/rcodesign
godot --version
rcodesign --version

asset="Wenjian-Songfeng-macOS.zip"
python3 tools/songfeng/package_mac.py "$dest/$asset"
cd "$dest"
sha256sum "$asset" > "$asset.sha256"
