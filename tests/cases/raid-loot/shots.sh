#!/usr/bin/env bash
# shots.sh <scenario> <prefix> [scene ...]: draws the saved scenes of ONE scenario into reports/raid-loot/shots as <prefix>-<scene>.png.
# Safe to run side by side: each call draws in its own copy of the project folder.
set -euo pipefail
S="${WOW_SANDBOX_SH:-$(ls -d "$HOME"/.claude/plugins/synced/*/wow-sandbox/scripts/sandbox.sh | head -1)}"
here="$(cd "$(dirname "$0")" && pwd)"; box="$here/../sandbox"; out="$here/../../../reports/raid-loot/shots"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir -p "$out" "$work/sim/scenarios/.last-run"
root="$(cd "$here/../../.." && pwd)"
printf 'export default { addons: ["%s/RaidManagerForever", "%s/RaidManagerForever_Dev"] };\n' "$root" "$root" > "$work/addonsim.config.ts"
cp -r "$box/sim/scenarios/.last-run/$1" "$work/sim/scenarios/.last-run/"
scenario="$1"; prefix="$2"; shift 2
( cd "$work" && bash "$S" render "$@" )
for f in "$work"/renders/*.png; do cp "$f" "$out/$prefix-$(basename "$f")"; done
