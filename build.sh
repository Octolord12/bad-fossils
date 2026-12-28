#!/bin/bash
# Vercel runs this: it downloads Godot, then exports the game for the browser into public/.
# Stop at the first error.
set -euo pipefail
# Which Godot version to download, and where to work and put the result.
V=4.8-stable
BASE=https://github.com/godotengine/godot/releases/download/$V
WORK=$(mktemp -d)
OUT=$PWD/public
mkdir -p "$OUT" "$WORK/game"

# Download Godot and its web export templates.
curl -fsSL -o "$WORK/godot.zip" "$BASE/Godot_v${V}_linux.x86_64.zip"
unzip -q "$WORK/godot.zip" -d "$WORK"
curl -fsSL -o "$WORK/templates.tpz" "$BASE/Godot_v${V}_export_templates.tpz"
TPL="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"
mkdir -p "$TPL"
unzip -oqj "$WORK/templates.tpz" templates/web_nothreads_release.zip templates/web_nothreads_debug.zip -d "$TPL"
rm "$WORK/templates.tpz"

# Build from a copy without the time-tracking plugin, which only matters in the editor.
cp -r addons art audio fonts scripts *.png *.godot *.tscn *.cfg web_shell.html "$WORK/game/" 2>/dev/null || cp -r art audio fonts scripts *.png *.godot *.tscn *.cfg web_shell.html "$WORK/game/"
rm -rf "$WORK/game/addons/godot_super-wakatime"
sed -i '/godot_super-wakatime/d' "$WORK/game/project.godot"

# Import the art and sound, export the web game, and check the files were made.
G="$WORK/Godot_v${V}_linux.x86_64"
"$G" --headless --path "$WORK/game" --import
"$G" --headless --path "$WORK/game" --export-release Web "$OUT/index.html"
test -s "$OUT/index.pck"
test -s "$OUT/index.wasm"
ls -l "$OUT"
