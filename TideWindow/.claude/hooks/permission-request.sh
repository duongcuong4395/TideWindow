#!/bin/bash
# PermissionRequest Hook — BLOCKING — runs when Claude requests a new permission
# Block unexpected permission escalations. Exit non-zero = DENY permission.

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # v25.2: consume stdin ONCE, at top level, before any $(hook_field)

PERMISSION="$(hook_field permission_type unknown)"
[ "$PERMISSION" = "unknown" ] && PERMISSION="$(hook_field tool_name unknown)"
RESOURCE="$(hook_field permission_resource unknown)"
[ "$RESOURCE" = "unknown" ] && RESOURCE="$(hook_field tool_input.file_path unknown)"

echo "🔐 [PermissionRequest] Claude requesting: ${PERMISSION} on ${RESOURCE}"

# Block filesystem writes outside project root
if [ "$PERMISSION" = "write" ] && echo "$RESOURCE" | grep -qE "^/etc|^/usr|^/System|^/private"; then
  echo "🚫 [PermissionRequest] DENIED: Write outside project root"
  exit 1
fi

# Block network access to non-Apple domains during build (allow MCP, package resolution)
if [ "$PERMISSION" = "network" ] && echo "$RESOURCE" | grep -qvE "apple\.com|swift\.org|anthropic\.com|github\.com|npmjs"; then
  echo "⚠️  [PermissionRequest] WARNING: Network request to external domain: ${RESOURCE}"
  # Don't block — just warn. Remove exit 0 and add exit 1 for strict mode.
fi

echo "✅ [PermissionRequest] Approved: ${PERMISSION} on ${RESOURCE}"
exit 0
