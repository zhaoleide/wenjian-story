#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
client="${CODEX_HOME:-$HOME/.codex}/skills/develop-web-game/scripts/web_game_playwright_client.js"
if [[ -d output/browsers/chromium_headless_shell-1260 ]]; then export PLAYWRIGHT_BROWSERS_PATH="$PWD/output/browsers"; fi
# Evaluate the supplied client unmodified from our project so that Playwright resolves locally.
node --input-type=module - --url "${URL:-http://127.0.0.1:5327/}" --iterations 1 --pause-ms 100 "$@" < "$client"
