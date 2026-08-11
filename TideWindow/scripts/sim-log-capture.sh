#!/bin/bash
# sim-log-capture.sh — iOS Claude Code Framework v26.7
#
# Captures structured console output from the booted iOS Simulator, filtered
# to a process/subsystem, for a bounded duration. Lets an agent inspect real
# runtime logs (crashes, os_log/Logger output, network errors) instead of
# asking the user to copy-paste Console.app output by hand.
#
# Loosely inspired by the *purpose* of Axiom's `xclog` tool
# (https://github.com/CharlesWiltgen/Axiom) — this is an original, much
# simpler bash wrapper around `xcrun simctl`/`log`, not a port of that tool.
#
# Usage:
#   bash scripts/sim-log-capture.sh <process-name> [duration-seconds] [subsystem]
#
# Examples:
#   bash scripts/sim-log-capture.sh CoinTrack 15
#   bash scripts/sim-log-capture.sh CoinTrack 20 com.myapp.cointrack
#
# Output: plain text to stdout, and a timestamped copy under
#   .claude/tmp/sim-logs/<process>-<timestamp>.log
# Exit code: 0 = captured successfully, 1 = no booted simulator / bad args

set -euo pipefail

PROCESS_NAME="${1:-}"
DURATION="${2:-10}"
SUBSYSTEM="${3:-}"

if [ -z "$PROCESS_NAME" ]; then
  echo "Usage: bash scripts/sim-log-capture.sh <process-name> [duration-seconds] [subsystem]" >&2
  exit 1
fi

BOOTED_ID=$(xcrun simctl list devices | grep -m1 "(Booted)" | grep -oE '[0-9A-F-]{36}' || true)
if [ -z "$BOOTED_ID" ]; then
  echo "No booted simulator found. Boot one first: xcrun simctl boot <device-id>" >&2
  exit 1
fi

OUT_DIR=".claude/tmp/sim-logs"
mkdir -p "$OUT_DIR"
TS=$(date +%Y%m%d-%H%M%S)
OUT_FILE="$OUT_DIR/${PROCESS_NAME}-${TS}.log"

PREDICATE="processImagePath ENDSWITH \"$PROCESS_NAME\""
if [ -n "$SUBSYSTEM" ]; then
  PREDICATE="$PREDICATE AND subsystem == \"$SUBSYSTEM\""
fi

echo "Capturing $DURATION s of logs for '$PROCESS_NAME' on simulator $BOOTED_ID..."
echo "Predicate: $PREDICATE"
echo ""

# `timeout` isn't on macOS by default; emulate it with a background kill.
xcrun simctl spawn "$BOOTED_ID" log stream \
  --predicate "$PREDICATE" \
  --style compact \
  --level debug > "$OUT_FILE" 2>&1 &
LOG_PID=$!

sleep "$DURATION"
kill "$LOG_PID" 2>/dev/null || true
wait "$LOG_PID" 2>/dev/null || true

LINE_COUNT=$(wc -l < "$OUT_FILE" | tr -d ' ')
echo "Captured $LINE_COUNT lines -> $OUT_FILE"
echo ""
echo "--- last 40 lines ---"
tail -40 "$OUT_FILE"
