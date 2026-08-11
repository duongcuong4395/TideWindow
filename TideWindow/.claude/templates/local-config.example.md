# Local Project Config + Personal Preferences (v23.0 — @import pattern)
# ════════════════════════════════════════════════════════════════════════
# SETUP (do this once per machine, in Phase 2):
#   1. Copy this file to: ~/.claude/<your-project-slug>.local.md
#      e.g. ~/.claude/myapp.local.md
#   2. Edit CLAUDE.md's "LOCAL CONFIG" line near the top to point at it:
#      - @~/.claude/myapp.local.md
#   3. Customize the values below. Never commit this file (it lives outside
#      the repo, in your home directory, so there is nothing to .gitignore).
#
# WHY THIS CHANGED FROM CLAUDE.local.md (v21/v22):
#   CLAUDE.local.md lived inside the repo and had to be manually copied into
#   every new `git worktree` (see scripts/new-worktree.sh history) — easy to
#   forget, and edits made in one worktree never reached the others.
#   A home-directory @import is read fresh by every worktree of the same
#   project automatically, since they all reference the same absolute path.
#   Official guidance: imports work better than CLAUDE.local.md across
#   multiple git worktrees — see https://code.claude.com/docs/en/memory
#
#   Legacy fallback: if you don't use worktrees and prefer a repo-local file,
#   you can still create CLAUDE.local.md instead (still supported, still
#   git-ignored) — but @import is the recommended path going forward.
# ════════════════════════════════════════════════════════════════════════


## ── Project Identity ─────────────────────────────────────────────────────
APP_NAME=MyApp
BUNDLE_ID=com.company.myapp
TEAM_ID=XXXXXXXXXX
SCHEME=MyApp
XCODE_SCHEME=MyApp
MINIMUM_IOS=17.0
SWIFT_VERSION=6.2

## ── App Description (used for docs generation) ───────────────────────────
APP_DESCRIPTION=A beautiful iOS app that does X for Y users.

## ── Architecture (uncomment to override MVVM default) ────────────────────
# ARCHITECTURE=TCA
# ARCHITECTURE=VIPER
# ARCHITECTURE=MVP
# ARCHITECTURE=MVI

## ── Swift Concurrency Mode ───────────────────────────────────────────────
# SWIFT_CONCURRENCY=complete    ← strict (default, Swift 6.2)
# SWIFT_CONCURRENCY=targeted    ← balanced
# SWIFT_CONCURRENCY=minimal     ← legacy compatibility

## ── Feature Flags ───────────────────────────────────────────────────────
# Platform targets
ENABLE_WATCHOS=false
ENABLE_MACOS=false
ENABLE_TVOS=false
ENABLE_VISIONOS=false

# App capabilities
ENABLE_CLOUDKIT=false
ENABLE_ICLOUD=false
ENABLE_NOTIFICATIONS=false     # APNs push notifications
ENABLE_WIDGETS=false           # WidgetKit Home Screen widgets
ENABLE_LIVE_ACTIVITIES=false   # Dynamic Island + Lock Screen Live Activities
ENABLE_STOREKIT=false          # In-App Purchases / Subscriptions (StoreKit 2)
ENABLE_REVENUECAT=false        # RevenueCat SDK (requires ENABLE_STOREKIT=true)
ENABLE_SIRI=false              # SiriKit / App Intents
ENABLE_SPOTLIGHT=false         # Core Spotlight indexing

## ── Test Thresholds ──────────────────────────────────────────────────────
MIN_COVERAGE_UNIT=80             # CI threshold — blocks release if not met
MIN_COVERAGE_INTEGRATION=60      # Integration test coverage
LOCAL_COVERAGE_TARGET=60         # Lower threshold for rapid local iteration

## ── Simulator ───────────────────────────────────────────────────────────
SIMULATOR_NAME=iPhone 16 Pro
# SIMULATOR_NAME=iPhone 16
# SIMULATOR_NAME=iPad Pro 13-inch (M4)

## ── Working Style ────────────────────────────────────────────────────────
# Uncomment ONE:
# Claude should ask me before each phase transition (cautious mode)
# Claude should run fully autonomously and only pause at MANUAL_GATE tasks (full-auto mode — default)

## ── Phase Skip (for existing projects) ──────────────────────────────────
# SKIP_PHASE_3=true    ← foundation already built
# SKIP_PHASE_4=true    ← features already done
# START_FROM_PHASE=6   ← jump directly to polish
# SKIP_PHASES=9        ← skip build, go straight to docs

## ── Documentation Tier ──────────────────────────────────────────────────
# DOCS_TIER=STANDARD      ← LITE (8 files) / STANDARD (17 files) / ENTERPRISE (23 files)

## ── MCP Servers ─────────────────────────────────────────────────────────
# THESE FLAGS NO LONGER EXIST (v26.2, P1-6). They never worked: nothing in the
# framework ever read MCP_FIGMA / MCP_NOTION / MCP_LINEAR / MCP_GITHUB /
# MCP_SUPABASE. Claude Code starts every entry in `.mcp.json`'s `mcpServers`
# map, full stop — so all seven servers ran on every session regardless of what
# was set here, and setting nothing changed nothing.
#
# `.mcp.json` now ships with `filesystem` only. To turn one on, copy its block
# out of `.claude/templates/mcp-servers.optional.json` into `.mcp.json`:
#
#     figma · github · notion · linear · supabase · slack
#
# Presence in `mcpServers` IS the enable flag. Then put the server's secrets
# (FIGMA_ACCESS_TOKEN, GITHUB_TOKEN, …) in this file, which is what this file
# is actually for.
# USE_FIGMA_MCP=true    ← /init-prd reads Figma designs directly (read by /init-prd)

## ── Xcode Scheme Override ────────────────────────────────────────────────
# XCODE_SCHEME=MyApp-Dev
# XCODE_SCHEME=MyApp-Staging

## ── API Keys (NEVER put real keys here — use shell profile or ~/.config) ─
# OPENAI_API_KEY=sk-...            ← for AI-assisted review agents
# ANTHROPIC_API_KEY=sk-ant-...     ← for sub-agent tasks

## ── Architecture Override Notes ─────────────────────────────────────────
# e.g., "Use TCA for all features except Settings (use MVVM for simplicity)"
# ARCHITECTURE_NOTES=

## ── Team Notes (things Claude should know but aren't in the PRD) ─────────
# - Backend is GraphQL, not REST — use Apollo client pattern
# - Designer uses Figma, MCP server configured: [URL]
# - App is HIPAA-compliant — extra security scrutiny required
# - We use Stripe for payments (not RevenueCat)
# - API keys are in ~/.config/myapp/.env — Claude reads from env vars

## ── Custom Instructions ──────────────────────────────────────────────────
# Any project-specific rules Claude should always follow:
# CUSTOM_RULE=Always add MARK: comments for each section in ViewModels
