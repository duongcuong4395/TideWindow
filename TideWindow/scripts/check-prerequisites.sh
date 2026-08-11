#!/bin/bash
# check-prerequisites.sh — verify all tools before running framework

echo "🔍 Checking iOS Framework v26.7 prerequisites..."
PASS=0; FAIL=0; WARN=0

check() {
  local name="$1"; local cmd="$2"; local install="$3"; local required="$4"
  if eval "$cmd" &>/dev/null; then
    echo "  ✅ $name"
    PASS=$((PASS+1))
  elif [ "$required" = "required" ]; then
    echo "  ❌ $name — REQUIRED: $install"
    FAIL=$((FAIL+1))
  else
    echo "  ⚠️  $name (optional) — Install: $install"
    WARN=$((WARN+1))
  fi
}

echo ""
echo "── Core Tools ──────────────────────"
check "Claude Code"    "claude --version"                         "npm install -g @anthropic-ai/claude-code"  "required"
check "Xcode"          "xcodebuild -version"                      "Install from Mac App Store"                "required"
check "SwiftLint"      "swiftlint version"                        "brew install swiftlint"                    "required"
check "SwiftFormat"    "swiftformat --version"                    "brew install swiftformat"                  "required"
check "Python3"        "python3 --version"                        "brew install python3"                      "required"
check "Git"            "git --version"                            "Built-in or brew install git"              "required"

echo ""
echo "── Optional Tools ──────────────────────"
check "idb-companion"  "idb list-targets"                         "brew install facebook/fb/idb-companion"    "optional"
check "xcpretty"       "xcpretty --version"                       "gem install xcpretty"                      "optional"
check "Node.js"        "node --version"                           "brew install node"                         "optional"

echo ""
echo "── Summary ─────────────────────────"
echo "  ✅ Pass: $PASS | ❌ Fail: $FAIL | ⚠️  Optional: $WARN"
[ $FAIL -gt 0 ] && echo "" && echo "Install missing REQUIRED tools before running framework." && exit 1
echo "" && echo "✅ All required tools present. Framework ready." && exit 0
