#!/bin/bash
# crash-symbolicate.sh — iOS Claude Code Framework v26.7
#
# Symbolicates a crash report (.ips or legacy .crash text) against the app's
# dSYM, auto-discovering the dSYM under DerivedData if not given explicitly.
# Prints readable frames instead of raw hex addresses, so an agent can reason
# about the actual crashing function/line without asking the user to open
# Xcode Organizer manually.
#
# Loosely inspired by the *purpose* of Axiom's `xcsym` tool
# (https://github.com/CharlesWiltgen/Axiom) — this is an original, much
# simpler bash wrapper around `xcrun atos`, not a port of that tool. It does
# not attempt MetricKit payload parsing or pattern categorization, only
# straightforward address-to-symbol resolution.
#
# Usage:
#   bash scripts/crash-symbolicate.sh <crash-file> [dsym-path]
#
# Examples:
#   bash scripts/crash-symbolicate.sh ~/Downloads/CoinTrack-2026-07-05.ips
#   bash scripts/crash-symbolicate.sh crash.ips ./build/CoinTrack.app.dSYM
#
# Exit code: 0 = symbolicated, 1 = crash file or dSYM not found

set -euo pipefail

CRASH_FILE="${1:-}"
DSYM_PATH="${2:-}"

if [ -z "$CRASH_FILE" ] || [ ! -f "$CRASH_FILE" ]; then
  echo "Usage: bash scripts/crash-symbolicate.sh <crash-file> [dsym-path]" >&2
  echo "Crash file not found: '$CRASH_FILE'" >&2
  exit 1
fi

if [ -z "$DSYM_PATH" ]; then
  echo "No dSYM given, searching DerivedData..."
  DSYM_PATH=$(find ~/Library/Developer/Xcode/DerivedData -name "*.dSYM" -mtime -7 2>/dev/null | head -1 || true)
fi

if [ -z "$DSYM_PATH" ] || [ ! -d "$DSYM_PATH" ]; then
  echo "No dSYM found automatically. Pass one explicitly as the 2nd argument." >&2
  echo "(Looked in ~/Library/Developer/Xcode/DerivedData for a .dSYM modified in the last 7 days.)" >&2
  exit 1
fi

echo "Crash file: $CRASH_FILE"
echo "dSYM:       $DSYM_PATH"
echo ""

# Extract the binary's UUID + load address from the .ips JSON payload
# (.ips files are JSON since iOS 17). Fall back to legacy text parsing.
if python3 -c "import json,sys; json.load(open('$CRASH_FILE'))" 2>/dev/null; then
  LOAD_ADDR=$(python3 -c "
import json
d = json.load(open('$CRASH_FILE'))
images = d.get('usedImages', [])
for img in images:
    if img.get('path', '').endswith('$(basename "$DSYM_PATH" .dSYM)') or 'name' in img:
        print(hex(img.get('base', 0)))
        break
" 2>/dev/null || echo "")
  ARCH=$(python3 -c "import json; print(json.load(open('$CRASH_FILE')).get('cpuType', 'arm64'))" 2>/dev/null || echo "arm64")
else
  LOAD_ADDR=$(grep -m1 -oE '0x[0-9a-fA-F]+ -' "$CRASH_FILE" | head -1 | cut -d' ' -f1 || echo "")
  ARCH="arm64"
fi

if [ -z "$LOAD_ADDR" ]; then
  echo "Could not auto-detect the binary load address from the crash report." >&2
  echo "Symbolicate manually with: xcrun atos -arch $ARCH -o <dSYM>/Contents/Resources/DWARF/<binary> -l <load-addr> <addresses...>" >&2
  exit 1
fi

BINARY=$(find "$DSYM_PATH/Contents/Resources/DWARF" -type f | head -1)
echo "Binary:      $BINARY"
echo "Load addr:   $LOAD_ADDR"
echo "Arch:        $ARCH"
echo ""
echo "--- Crashing thread addresses (raw, from crash report) ---"
grep -oE '0x[0-9a-fA-F]{8,}' "$CRASH_FILE" | sort -u | head -30 | while read -r addr; do
  SYMBOL=$(xcrun atos -arch "$ARCH" -o "$BINARY" -l "$LOAD_ADDR" "$addr" 2>/dev/null || echo "(unresolved)")
  echo "$addr  ->  $SYMBOL"
done
