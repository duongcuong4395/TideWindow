#!/bin/bash
# ═══════════════════════════════════════════════════════════════════
# plugins/install.sh — Plugin installer for v24.8-OPTIMAL
# Usage: bash plugins/install.sh [--all | plugin-name] [--target /path]
# ═══════════════════════════════════════════════════════════════════

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TARGET="${PROJECT_ROOT}"
INSTALL_ALL=false
PLUGIN_NAME=""

# Parse args
while [[ $# -gt 0 ]]; do
  case $1 in
    --all) INSTALL_ALL=true; shift ;;
    --target) TARGET="$2"; shift 2 ;;
    *) PLUGIN_NAME="$1"; shift ;;
  esac
done

install_plugin() {
  local plugin="$1"
  local plugin_dir="${SCRIPT_DIR}/${plugin}"
  
  if [ ! -d "$plugin_dir" ]; then
    echo "❌ Plugin not found: $plugin"
    exit 1
  fi
  
  echo "📦 Installing plugin: $plugin"
  
  # Install skills
  if [ -d "${plugin_dir}/skills" ]; then
    mkdir -p "${TARGET}/skills"
    cp -r "${plugin_dir}/skills/"* "${TARGET}/skills/"
    echo "  ✅ Skills installed"
  fi
  
  # Install agents
  if [ -d "${plugin_dir}/agents" ]; then
    mkdir -p "${TARGET}/.claude/agents"
    cp "${plugin_dir}/agents/"*.md "${TARGET}/.claude/agents/" 2>/dev/null || true
    echo "  ✅ Agents installed"
  fi
  
  # Install commands
  if [ -d "${plugin_dir}/commands" ]; then
    mkdir -p "${TARGET}/.claude/commands"
    cp "${plugin_dir}/commands/"*.md "${TARGET}/.claude/commands/" 2>/dev/null || true
    echo "  ✅ Commands installed"
  fi
  
  # Install hooks
  if [ -d "${plugin_dir}/hooks" ]; then
    mkdir -p "${TARGET}/.claude/hooks"
    cp "${plugin_dir}/hooks/"*.sh "${TARGET}/.claude/hooks/" 2>/dev/null || true
    chmod +x "${TARGET}/.claude/hooks/"*.sh 2>/dev/null || true
    echo "  ✅ Hooks installed"
  fi
  
  echo "✅ Plugin '$plugin' installed to: $TARGET"
}

if $INSTALL_ALL; then
  for plugin_dir in "$SCRIPT_DIR"/*/; do
    plugin=$(basename "$plugin_dir")
    [[ "$plugin" == "README.md" ]] && continue
    install_plugin "$plugin"
  done
elif [ -n "$PLUGIN_NAME" ]; then
  install_plugin "$PLUGIN_NAME"
else
  echo "Usage: bash plugins/install.sh [--all | plugin-name] [--target /path]"
  echo "Available plugins:"
  ls -d "$SCRIPT_DIR"/*/ 2>/dev/null | xargs -I{} basename {}
fi

echo ""
echo "🎉 Installation complete!"
