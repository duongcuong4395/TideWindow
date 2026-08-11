#!/bin/bash
# verify.sh — Health-check framework installation
TARGET_DIR="${1:-$(pwd)}"
PASS=0; FAIL=0; WARN=0
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'; BOLD='\033[1m'

check() { local label="$1" path="$2"
  if [ -e "$TARGET_DIR/$path" ]; then echo -e "  ${GREEN}✓${NC} $label"; ((PASS++))
  else echo -e "  ${RED}✗${NC} $label ($path missing)"; ((FAIL++)); fi
}
warn() { local label="$1" path="$2"
  if [ ! -e "$TARGET_DIR/$path" ]; then echo -e "  ${YELLOW}⚠${NC} $label (optional)"; ((WARN++)); fi
}

echo -e "\n${BOLD}v24.8-OPTIMAL — Installation Verify${NC}"
echo "Target: $TARGET_DIR"; echo "─────────────────────────────────────"
echo -e "\n${BOLD}Core files:${NC}"
check "CLAUDE.md" "CLAUDE.md"
check ".claude/settings.json" ".claude/settings.json"
check ".claudeignore" ".claudeignore"
check ".mcp.json" ".mcp.json"
check "CLAUDE.local.md" "CLAUDE.local.md"
echo -e "\n${BOLD}Skills (sample):${NC}"
check "emotion-design skill" ".claude/../skills/ui/emotion-design/SKILL.md"
check "swift-security-expert" ".claude/../skills/advanced/swift-security-expert/SKILL.md"
echo -e "\n${BOLD}Hooks:${NC}"
for h in session-start session-end pre-tool-use post-edit pre-commit subagent-start subagent-stop pre-compact; do
  check "$h.sh" ".claude/hooks/$h.sh"
done
echo -e "\n${BOLD}Agent Memory:${NC}"
check "agent-memory/README.md" ".claude/agent-memory/README.md"
warn "api-contracts.md" ".claude/agent-memory/api-contracts.md"
echo ""
echo "─────────────────────────────────────"
echo -e "Results: ${GREEN}$PASS passed${NC} · ${RED}$FAIL failed${NC} · ${YELLOW}$WARN warnings${NC}"
[ "$FAIL" -eq 0 ] && echo -e "${GREEN}✅ Installation OK${NC}" || echo -e "${RED}❌ Fix failures above${NC}"
