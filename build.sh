#!/bin/bash
# Build all native x86_64 plugins from source.
#
# Prerequisites: clang (Xcode CLI tools), codesign.
#
# Usage: ./build.sh              # Builds all plugins into dist/
#        ./build.sh install      # Builds + installs into ~/.osaurus/Tools/
#
# After building, run generate-index.sh to refresh plugins.json.

set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ABI_INCLUDE="$HERE/ABI"
SRC="$HERE/src"
DIST="$HERE/dist"

echo "→ Building Intel x86_64 plugins…"

build_one() {
  local name=$1
  local src_dir="$SRC/$name"
  local dist_dir="$DIST/$name"
  local manifest="$dist_dir/manifest.json"

  [ -f "$manifest" ] || { echo "   ⚠ $name: no manifest.json in dist/ — skipping"; return; }

  local src_files=$(ls "$src_dir"/*.c 2>/dev/null || true)
  [ -n "$src_files" ] || { echo "   ⚠ $name: no .c source — skipping"; return; }

  local plugin_id
  plugin_id=$(/usr/bin/python3 -c "import json; print(json.load(open('$manifest'))['plugin_id'])")

  echo "   • $name → $plugin_id"
  clang -arch x86_64 -dynamiclib -O2 -I "$ABI_INCLUDE" -I "$SRC/common" \
    -o "$dist_dir/plugin.dylib" $src_files
  codesign -s - -f "$dist_dir/plugin.dylib"

  local sha
  sha=$(shasum -a 256 "$dist_dir/plugin.dylib" | awk '{print $1}')
  local size
  size=$(stat -f%z "$dist_dir/plugin.dylib")
  echo "     $(file "$dist_dir/plugin.dylib" | sed 's/.*: //') | sha256:$sha | ${size} bytes"
}

for dir in "$SRC"/*/; do
  name=$(basename "$dir")
  build_one "$name"
done

if [[ "${1:-}" == "install" ]]; then
  echo ""
  echo "→ Installing into ~/.osaurus/Tools/…"
  TOOLS="$HOME/.osaurus/Tools"
  mkdir -p "$TOOLS"
  for dir in "$DIST"/*/; do
    name=$(basename "$dir")
    manifest="$dir/manifest.json"
    [ -f "$manifest" ] || continue
    plugin_id=$(/usr/bin/python3 -c "import json; print(json.load(open('$manifest'))['plugin_id'])")
    dest="$TOOLS/$plugin_id"
    mkdir -p "$dest"
    cp "$dir/plugin.dylib" "$dest/plugin.dylib"
    cp "$manifest" "$dest/manifest.json"
    echo "   ✅ $plugin_id → $dest/"
  done
fi

echo ""
echo "Done. Run generate-index.sh to update plugins.json."
