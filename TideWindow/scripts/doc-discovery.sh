#!/bin/bash
# ═══════════════════════════════════════════════════════════════
# doc-discovery.sh — iOS Documentation Tier Discovery
# Part of: iOS Framework v26.7
# Run: bash scripts/doc-discovery.sh
# ═══════════════════════════════════════════════════════════════

echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║   iOS Documentation Discovery v5.0              ║"
echo "║   Part of: iOS Framework v24.8-OPTIMAL           ║"
echo "╚══════════════════════════════════════════════════╝"
echo ""

# ── Swift files & LOC ──────────────────────────────────────────
SWIFT_FILES=$(find . -name "*.swift" \
  -not -path "*/build/*" \
  -not -path "*/.build/*" \
  -not -path "*/Pods/*" \
  -not -path "*/DerivedData/*" \
  2>/dev/null)

FILE_COUNT=$(echo "$SWIFT_FILES" | grep -c "\.swift" 2>/dev/null || echo 0)
LOC=$(echo "$SWIFT_FILES" | xargs wc -l 2>/dev/null | tail -1 | awk '{print $1}' | tr -d ' ')
LOC=${LOC:-0}

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 SCALE METRICS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Swift files:    $FILE_COUNT"
echo "  Lines of code:  $LOC"

# ── Test files ─────────────────────────────────────────────────
TEST_COUNT=$(find . -name "*Tests.swift" -o -name "*Test.swift" \
  -not -path "*/build/*" 2>/dev/null | wc -l | tr -d ' ')
echo "  Test files:     $TEST_COUNT"

# ── Architecture signals ───────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🏗  ARCHITECTURE SIGNALS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

VM_COUNT=$(find . -name "*ViewModel.swift" -not -path "*/build/*" 2>/dev/null | wc -l | tr -d ' ')
UC_COUNT=$(find . \( -name "*UseCase.swift" -o -name "*Interactor.swift" \) -not -path "*/build/*" 2>/dev/null | wc -l | tr -d ' ')
REPO_COUNT=$(find . -name "*Repository.swift" -not -path "*/build/*" 2>/dev/null | wc -l | tr -d ' ')
SERVICE_COUNT=$(find . -name "*Service.swift" -not -path "*/build/*" 2>/dev/null | wc -l | tr -d ' ')

echo "  ViewModels:     $VM_COUNT"
echo "  UseCases:       $UC_COUNT"
echo "  Repositories:   $REPO_COUNT"
echo "  Services:       $SERVICE_COUNT"

# Detect architecture pattern
if [ "$UC_COUNT" -gt 0 ] && [ "$REPO_COUNT" -gt 0 ]; then
  ARCH="Clean Architecture (UseCase + Repository pattern detected)"
elif [ "$VM_COUNT" -gt 0 ] && [ "$REPO_COUNT" -gt 0 ]; then
  ARCH="MVVM + Repository"
elif [ "$VM_COUNT" -gt 0 ]; then
  ARCH="MVVM (no explicit Repository layer)"
else
  ARCH="MVC or unclear pattern (no ViewModels detected)"
fi
echo "  Detected:       $ARCH"

# ── Modularization ─────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📦 MODULARIZATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f Package.swift ]; then
  MODULE_COUNT=$(grep -c "\.target(" Package.swift 2>/dev/null || echo 0)
  echo "  SPM modules:    $MODULE_COUNT"
  echo "  Targets:"
  grep "\.target(" Package.swift | sed 's/.*name: "\([^"]*\)".*/    - \1/' | head -10
else
  echo "  No Package.swift found"
fi

if [ -f Podfile.lock ]; then
  POD_COUNT=$(grep -E "^  - " Podfile.lock 2>/dev/null | wc -l | tr -d ' ')
  echo "  CocoaPods:      $POD_COUNT dependencies"
fi

if [ -f Package.resolved ]; then
  SPM_DEP=$(grep -c '"identity"' Package.resolved 2>/dev/null || echo 0)
  echo "  SPM deps:       $SPM_DEP external packages"
fi

# ── Security signals ───────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔒 SECURITY SIGNALS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

KEYCHAIN=$(grep -rl "SecItem\|kSecClass\|Keychain" --include="*.swift" . 2>/dev/null | wc -l | tr -d ' ')
BIOMETRIC=$(grep -rl "LAContext\|localAuthentication" --include="*.swift" . 2>/dev/null | wc -l | tr -d ' ')
SECRETS=$(grep -rn "api_key\|apiKey\|API_KEY\|secret\|SECRET\|password\|PASSWORD" --include="*.swift" . 2>/dev/null | grep -v "//\|Test\|Mock" | wc -l | tr -d ' ')

echo "  Keychain usage: $KEYCHAIN files"
echo "  Biometric auth: $BIOMETRIC files"
if [ "$SECRETS" -gt 0 ]; then
  echo "  ⚠️  Possible hardcoded secrets: $SECRETS occurrences (review before docs)"
else
  echo "  ✅ No obvious hardcoded secrets found"
fi

# ── Tier recommendation ────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║   DOCUMENTATION TIER RECOMMENDATION             ║"
echo "╠══════════════════════════════════════════════════╣"

if [ "$LOC" -lt 2000 ]; then
  echo "║  ✅ LITE TIER (8 files, ~3–4 hours)             ║"
  echo "║  Reason: $LOC LOC < 2,000                       ║"
  echo "║  Files: 01, 02, 04, 08, 12 + diagram + career  ║"
elif [ "$LOC" -lt 10000 ]; then
  echo "║  ✅ STANDARD TIER (17 files, ~8–10 hours)       ║"
  echo "║  Reason: $LOC LOC in 2,000–10,000 range         ║"
  echo "║  Files: 01–13 + 3 diagrams + 4 career files    ║"
else
  echo "║  ✅ ENTERPRISE TIER (23 files, ~10–12 hours)    ║"
  echo "║  Reason: $LOC LOC > 10,000                      ║"
  echo "║  Files: 01–19 + 3 diagrams + 4 career files    ║"
fi

echo "╠══════════════════════════════════════════════════╣"
echo "║  To generate docs:                              ║"
echo "║  Claude Code: /docs                             ║"
echo "║  VS Code:     Follow SKILL.md prompts           ║"
echo "╚══════════════════════════════════════════════════╝"
echo ""
