#!/bin/bash
# pre-commit.sh — Runs before every git commit Claude makes
# Configured in settings.json → hooks.PreBashCommand (git commit pattern)
# Purpose: Block commits that contain critical violations

SOURCES=$(find . -name "*.swift" -not -path "*/DerivedData/*" -not -path "*/.build/*" 2>/dev/null)
FAIL=0

# Check 1: UserDefaults with sensitive keys
USERDEFAULTS=$(echo "$SOURCES" | xargs grep -l 'UserDefaults' 2>/dev/null | \
    xargs grep -n 'UserDefaults.*token\|UserDefaults.*password\|UserDefaults.*secret' 2>/dev/null | wc -l | tr -d ' ')
if [ "$USERDEFAULTS" -gt "0" ]; then
    echo "🚨 PRE-COMMIT BLOCKED: Sensitive data in UserDefaults (use Keychain)"
    FAIL=1
fi

# Check 2: Hardcoded API keys / secrets pattern
HARDCODED=$(echo "$SOURCES" | xargs grep -nE '"sk-[A-Za-z0-9]{20,}|"Bearer [A-Za-z0-9]|apiKey\s*=\s*"[^$]' 2>/dev/null | \
    grep -v '^\s*//' | wc -l | tr -d ' ')
if [ "$HARDCODED" -gt "0" ]; then
    echo "🚨 PRE-COMMIT BLOCKED: Hardcoded secret/API key detected"
    FAIL=1
fi

# Check 3: NSLocalizedString usage (must use String(localized:))
NSLOCALIZED=$(echo "$SOURCES" | xargs grep -l 'NSLocalizedString' 2>/dev/null | \
    grep -v 'Test\|Mock\|SKILL' | wc -l | tr -d ' ')
if [ "$NSLOCALIZED" -gt "0" ]; then
    echo "⚠️  PRE-COMMIT: NSLocalizedString found — migrate to String(localized:)"
    # warn only, don't block
fi

if [ "$FAIL" -eq "1" ]; then
    echo ""
    echo "═══════════════════════════════════════"
    echo "  Commit BLOCKED — fix issues above"
    echo "  Run /review for full audit details"
    echo "═══════════════════════════════════════"
    exit 1
fi

exit 0
