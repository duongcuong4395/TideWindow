#!/bin/bash
# security-scan.sh — iOS Claude Code Framework v26.7
# Binary security scan on built Release product
# Usage: bash scripts/security-scan.sh <path-to-.app-or-binary>
# Run after: xcodebuild archive -configuration Release

set -euo pipefail

BINARY="${1:-}"
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

if [ -z "$BINARY" ]; then
  # v25.2: the old lookup searched ONLY */Release-iphonesimulator/*. CI runs
  # build-for-testing (Debug), so that path never exists there and this script
  # hard-failed on every CI run. Search local DerivedData AND ./DerivedData,
  # Release first, then Debug, and say which one was used.
  for cfg in Release-iphoneos Release-iphonesimulator Debug-iphonesimulator; do
    for root in "./DerivedData" "$HOME/Library/Developer/Xcode/DerivedData"; do
      [ -d "$root" ] || continue
      CAND=$(find "$root" -name "*.app" -path "*/$cfg/*" 2>/dev/null | head -1)
      if [ -n "$CAND" ]; then BINARY="$CAND"; FOUND_CFG="$cfg"; break 2; fi
    done
  done
  if [ -z "$BINARY" ]; then
    echo "⊘ INCONCLUSIVE — no built .app found in ./DerivedData or ~/Library/Developer/Xcode/DerivedData"
    echo "  A security scan that finds no binary is not a passing security scan."
    echo "  Build first:  xcodebuild build -scheme \"\$SCHEME\" -configuration Release -derivedDataPath ./DerivedData"
    echo "  Or pass one:  bash scripts/security-scan.sh <path/to/App.app>"
    exit 78
  fi
  echo "ℹ️  Scanning auto-discovered binary ($FOUND_CFG): $BINARY"
  case "$FOUND_CFG" in
    Debug-*) echo "⚠️  This is a DEBUG build. Release-only hardening (stripped symbols," ;
             echo "    optimisation, no DEBUG code paths) cannot be verified here." ;;
  esac
fi

# If .app bundle, find the binary inside
if [[ "$BINARY" == *.app ]]; then
  APP_NAME=$(basename "$BINARY" .app)
  BINARY="$BINARY/$APP_NAME"
fi

if [ ! -f "$BINARY" ]; then
  echo -e "${RED}Binary not found: $BINARY${NC}"
  exit 1
fi

FAILURES=0
pass() { echo -e "${GREEN}✅ $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; FAILURES=$((FAILURES + 1)); }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }
header() { echo -e "\n${BLUE}━━━ $1 ━━━${NC}"; }

echo -e "${BLUE}🔍 Binary Security Scan: $(basename $BINARY)${NC}"

# ─── 1. BINARY PROPERTIES ────────────────────────────────────────────────────
header "Binary Properties"

# PIE (Position Independent Executable)
if otool -hv "$BINARY" 2>/dev/null | grep -q "PIE"; then
  pass "PIE enabled (ASLR active)"
else
  fail "PIE NOT enabled — binary vulnerable to fixed-address attacks"
fi

# Stack protector
if otool -Iv "$BINARY" 2>/dev/null | grep -q "stack_chk"; then
  pass "Stack protection (canary) enabled"
else
  fail "Stack protection NOT found"
fi

# ARC (automatic reference counting — all iOS apps should have it)
if otool -Iv "$BINARY" 2>/dev/null | grep -q "objc_release"; then
  pass "ARC enabled"
else
  warn "ARC not detected (unusual for Swift apps)"
fi

# Linked debug frameworks
DEBUG_FRAMEWORKS=$(otool -L "$BINARY" 2>/dev/null | grep -iE "XCTest|libswiftXCTest|SwiftUI_Preview" | wc -l | tr -d ' ')
if [ "$DEBUG_FRAMEWORKS" -gt "0" ]; then
  fail "Debug/test frameworks linked in Release binary!"
  otool -L "$BINARY" | grep -iE "XCTest|Preview"
else
  pass "No debug frameworks linked"
fi

# ─── 2. STRING SECRETS SCAN ──────────────────────────────────────────────────
header "String Secrets Scan"

STRINGS_OUTPUT=$(strings "$BINARY" 2>/dev/null)

# API keys / tokens
SECRET_PATTERNS='sk-[a-zA-Z0-9]{20}|pk_live_|pk_test_|AIza[0-9A-Za-z_-]{35}|[Aa][Pp][Ii][_-]?[Kk][Ee][Yy].*[=:][^,]'
SECRETS=$(echo "$STRINGS_OUTPUT" | grep -E "$SECRET_PATTERNS" | grep -v "example\|placeholder\|YOUR_KEY" | wc -l | tr -d ' ')
if [ "$SECRETS" -gt "0" ]; then
  fail "Potential API key/token in binary strings: $SECRETS matches"
  echo "$STRINGS_OUTPUT" | grep -E "$SECRET_PATTERNS" | grep -v "example\|placeholder" | head -5
else
  pass "No API keys detected in binary strings"
fi

# Bearer tokens / auth headers
BEARER=$(echo "$STRINGS_OUTPUT" | grep -iE "bearer |authorization: |x-api-key:" | wc -l | tr -d ' ')
if [ "$BEARER" -gt "0" ]; then
  fail "Auth header strings found in binary: $BEARER — never hardcode auth headers"
  echo "$STRINGS_OUTPUT" | grep -iE "bearer |authorization:" | head -3
else
  pass "No hardcoded auth headers"
fi

# Password/credential strings
CREDS=$(echo "$STRINGS_OUTPUT" | grep -iE "^password$|^secret$|^private.key$" | wc -l | tr -d ' ')
if [ "$CREDS" -gt "0" ]; then
  warn "Credential-like string literals: $CREDS — review manually"
fi

# Internal API endpoints that shouldn't be in production
INTERNAL=$(echo "$STRINGS_OUTPUT" | grep -iE "localhost|127\.0\.0\.1|staging\.|dev\.|internal\." | wc -l | tr -d ' ')
if [ "$INTERNAL" -gt "0" ]; then
  warn "Internal/dev endpoint strings: $INTERNAL — verify none are active in production"
  echo "$STRINGS_OUTPUT" | grep -iE "localhost|127\.0\.0\.|staging\." | head -3
fi

# ─── 3. SYMBOL TABLE ─────────────────────────────────────────────────────────
header "Symbol Table"

# Check if symbols are stripped
SYMBOL_COUNT=$(nm -arch arm64 "$BINARY" 2>/dev/null | grep -v " U " | wc -l | tr -d ' ')
if [ "$SYMBOL_COUNT" -gt "500" ]; then
  warn "High symbol count: $SYMBOL_COUNT — verify STRIP_SWIFT_SYMBOLS=YES in Release"
elif [ "$SYMBOL_COUNT" -gt "100" ]; then
  warn "Moderate symbol count: $SYMBOL_COUNT — acceptable if dSYM is separate"
else
  pass "Symbol count low: $SYMBOL_COUNT (stripped correctly)"
fi

# Sensitive symbol names exposed
SENSITIVE_SYMS=$(nm -arch arm64 "$BINARY" 2>/dev/null | grep -v " U " \
  | grep -iE "password|credential|privateKey|secretKey|apiKey" \
  | wc -l | tr -d ' ')
if [ "$SENSITIVE_SYMS" -gt "0" ]; then
  warn "Sensitive-sounding symbol names: $SENSITIVE_SYMS — consider renaming"
  nm -arch arm64 "$BINARY" 2>/dev/null | grep -v " U " | grep -iE "password|credential" | head -5
else
  pass "No sensitive-sounding symbol names"
fi

# ─── 4. LINKED LIBRARIES ─────────────────────────────────────────────────────
header "Linked Libraries"

# Unexpected third-party dylibs
UNEXPECTED=$(otool -L "$BINARY" 2>/dev/null \
  | grep -v "/usr/lib\|/System\|@rpath\|@executable_path\|libswift" \
  | grep -v "^\s*$\|$BINARY:" \
  | wc -l | tr -d ' ')
if [ "$UNEXPECTED" -gt "0" ]; then
  warn "Unexpected linked libraries: $UNEXPECTED — verify these are intentional"
  otool -L "$BINARY" | grep -v "/usr/lib\|/System\|@rpath\|@executable_path\|libswift\|^\s*$\|$BINARY:"
else
  pass "Only expected system/Swift libraries linked"
fi

# ─── 5. SUMMARY ──────────────────────────────────────────────────────────────
header "Summary"
echo ""
if [ "$FAILURES" -eq "0" ]; then
  echo -e "${GREEN}✅ Binary scan passed — no critical security issues found${NC}"
  echo -e "   Review any ⚠️  warnings above before App Store submission."
  exit 0
else
  echo -e "${RED}🚫 $FAILURES critical issue(s) found — MUST fix before submission${NC}"
  echo -e "   Document accepted risks in docs/SECURITY_NOTES.md"
  exit 1
fi
