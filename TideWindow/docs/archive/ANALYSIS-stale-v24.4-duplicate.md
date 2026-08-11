
> **Archived 2026-07-06 (v24.9).** This is a stale, incomplete duplicate of
> the real `ANALYSIS.md` (which lives at the repo root and is the current
> source of truth) — it stops at the v24.4 expert-audit entry and is missing
> every entry from v24.5 onward. Found sitting unreferenced in `docs/meta/`
> during a v24.9 follow-up review; nothing in the repo pointed to it except
> a stale line in `STRUCTURE.md` (also fixed in v24.9). Kept here only in
> case anything external links to it. Do not treat this as current — read
> the root `ANALYSIS.md` instead.

# Framework Analysis — Team1 vs Team2 vs Team3 → v14.1-FINAL

> Decision log explaining what was taken from each team and why.
> Generated: 2026-05-01 for v13.0-ULTIMATE

---

## Executive Summary

Three teams submitted `ios-framework-v10` packages built from the same base. All teams share the same 68 skills, 9 rules, 8 commands, 5 agents, and 8 scripts. Differences are confined to **configuration files and documentation only** — no Swift skill content differs across teams.

**v13.0-ULTIMATE takes the best from every team with zero trade-offs.**

---

## Team Comparison Matrix

| Metric | Team1 | Team2 | Team3 | v13.0-ULTIMATE |
|---|---|---|---|---|
| Permissions (allow) | **53** | 50 | 50 | **53** ✅ |
| Permission ordering | Read/Write last | **Read/Write FIRST** | Read/Write last | **Logical (Team2)** ✅ |
| zip/unzip/python3 | **✅** | ❌ | ❌ | **✅ Added** |
| Deny rules | **✅** | ✅ | ✅ | **✅ Keep** |
| CHANGELOG.md | ❌ | **✅** | ❌ | **✅ Keep + Updated** |
| Vietnamese guide | ❌ | **✅** | ❌ | **✅ Keep + Updated** |
| README quality | 13.5KB | **13.9KB** | 5.6KB | **13.9KB (Team2 base)** |
| ANALYSIS.md | 4.3KB | **4.9KB** | 3.5KB | **This file** |
| __MACOSX metadata | ❌ | ❌ | **Present (macOS export)** | ❌ Excluded |
| Skills count | 68 | **68** | 68 | **68** |
| Full skill references | **✅** | **✅** | ✅ | **✅** |
| Version labels | v10.0-ULTIMATE | **v10.0** | v10.0-PRODUCTION | **v13.0-ULTIMATE** |

---

## File-by-File Decisions

### `.claude/settings.json`

| Aspect | Team1 | Team2 | Team3 | v13.0 Decision |
|---|---|---|---|---|
| Permissions count | **53** | 50 | 50 | **53** (Team1 extras) |
| Read/Write/Edit position | Last | **First** ✅ | Last | **First** (Team2 logical order) |
| `zip *` / `unzip *` | ✅ | ❌ | ❌ | **✅ Added** |
| `python3 *` | ✅ | ❌ | ❌ | **✅ Added** |
| `pbcopy` / `tee *` | ✅ | ✅ | ✅ | ✅ Keep |
| `head/tail/sed/awk/sort/uniq` | ✅ | ✅ | ✅ | ✅ Keep |
| `ci-checks.sh --strict` | ✅ | ✅ | ✅ | ✅ Keep |
| `doc-discovery.sh` | ✅ | ✅ | ✅ | ✅ Keep |
| Deny rules | ✅ | ✅ | ✅ | ✅ Keep all 4 |

**Decision: Team2 logical ordering + Team1 extra permissions (zip/unzip/python3) = 53 allow + 4 deny**

---

### `README.md`

| Aspect | Team1 | Team2 | Team3 | v13.0 |
|---|---|---|---|---|
| Size | 13.5KB | **13.9KB** | 5.6KB | **Team2 base** |
| Architecture tree | ✅ | ✅ | ❌ | ✅ |
| Quality gates table | ✅ | ✅ | ❌ | ✅ |
| Command reference | ✅ | ✅ | ❌ | ✅ |
| Quick start guide | ✅ | ✅ | ❌ | ✅ |
| What's New table | ✅ | ✅ | ❌ | ✅ Updated for v11 |

**Decision: Team2 base → updated to v13.0**

---

### `.gitignore`

| Entry | Team1 | Team2 | Team3 | v13.0 |
|---|---|---|---|---|
| `CLAUDE.local.md` | ✅ | ✅ | ✅ | ✅ |
| `*.pbxuser` / `*.perspectivev3` | ✅ | ✅ | ✅ | ✅ |
| `*.xccheckout` | ✅ | ✅ | ✅ | ✅ |
| Secrets (.env, .pem, .p12) | ✅ | ✅ | ✅ | ✅ |
| `.claude_session` | ✅ | ✅ | ✅ | ✅ |

**Decision: All equivalent — Team2 kept**

---

### `CLAUDE.md`

| Aspect | Team1 | Team2 | Team3 | v13.0 |
|---|---|---|---|---|
| Content | Same | Same | Same | Same |
| Version label | v10.0-ULTIMATE | v10.0 | v10.0-PRODUCTION | **v13.0-ULTIMATE** |

**Decision: Team2 base → version updated to v13.0-ULTIMATE**

---

### `CLAUDE.local.md.example`

| Aspect | Team1 | Team2 | Team3 | v13.0 |
|---|---|---|---|---|
| `TEAM_ID` | ✅ | ✅ | ✅ | ✅ |
| `SWIFT_VERSION` | ✅ | ✅ | ✅ | ✅ |
| `ENABLE_WATCHOS/TVOS/MACOS` | ✅ | ✅ | ✅ | ✅ |
| MCP servers section | ✅ | ✅ | ✅ | ✅ |

**Decision: Team2 kept (slightly more organized)**

---

### Unique to Team2

| File | Purpose | v13.0 Decision |
|---|---|---|
| `CHANGELOG.md` | Version history | ✅ **Keep + add v11 entry** |
| `HUONG-DAN-SU-DUNG-IOS-FRAMEWORK-v10.md` | Vietnamese step-by-step guide | ✅ **Keep + rename to v11** |

---

### Unique to Team3

| Characteristic | Detail | v13.0 Decision |
|---|---|---|
| `__MACOSX/` metadata | macOS Finder-generated hidden files | ❌ **Excluded** (not needed, adds noise) |

---

## Skills Comparison

All three teams have **exactly the same 68 skills** on disk:

| Category | Count | Key Skills |
|---|---|---|
| `core/` | 15 | SwiftUI, Architecture (MVVM/VIPER/TCA), Concurrency, Testing, SwiftData, Core Data |
| `ui/` | 9 | Design Principles, Liquid Glass, Emotion Design, Writing, 5-Steps, Performance Audit |
| `quality/` | 14 | 3× Accessibility Auditors, iOS Simulator, Bug Hunt Swarm, Review Swarm, Debugger |
| `advanced/` | 4 | Security Expert, Figma-to-SwiftUI, macOS MenuBar, SPM Packaging |
| `release/` | 24 | Full App Store Connect pipeline (signing, screenshots, ASO, TestFlight, pricing…) |
| `docs/` | 2 | generate-docs v5.0 (60KB), generate-project-docs |

**No differences in skill content across any team.**

---

## What None of the Teams Had (Added in v13.0)

| Addition | Why Added |
|---|---|
| `zip *` / `unzip *` permission | Framework archiving, extracting project templates |
| `python3 *` permission | iOS Simulator Python scripts, data processing |
| Updated version labels consistently | v13.0 across all files for coherence |

---

## v13.0 Net Summary

| Metric | Team1 | Team2 | Team3 | v13.0-ULTIMATE |
|---|---|---|---|---|
| Permissions (allow) | 53 | 50 | 50 | **53** |
| Deny rules | 4 | 4 | 4 | **4** |
| README size | 13.5KB | 13.9KB | 5.6KB | **13.9KB** |
| Skills | 68 | 68 | 68 | **68** |
| Vietnamese guide | ❌ | ✅ | ❌ | **✅** |
| CHANGELOG | ❌ | ✅ | ❌ | **✅ updated** |
| __MACOSX noise | ❌ | ❌ | ✅ | **❌ clean** |
| Version consistency | Partial | Good | Partial | **✅ Fully consistent** |

---

*iOS Claude Code Framework v13.0-ULTIMATE — Analysis document*

---

## v21.0-ULTIMATE — 2026-06-05

### 🔧 EXPERT AUDIT — Configuration Gaps Closed

#### Why v21.0?

v20.0-ULTIMATE was a strong framework — 77 skills, 10 rules (including ux-hig-enforcement), 14 quality gates. However, an expert configuration audit revealed that v20.0 suffered from a critical split between what the CLAUDE.md *declared* and what `settings.json` actually *configured*. All 4 bugs were silent: Claude Code would start, load, and run — but with degraded behavior because key configuration was missing or mismatched.

#### Root Cause Analysis

The framework evolved through many team iterations (v10 → v21), and configuration files (`settings.json`) were not always updated alongside documentation (`CLAUDE.md`). Specifically:
- `settings.json` was last updated at v16.0 but CLAUDE.md had advanced to v20.0
- New rules added in v19 (ux-hig-enforcement) were never added to `settings.json`'s `auto_load` array
- New skills added in v19-v20 were listed in CLAUDE.md's skills table but never registered in `settings.json`

#### Lesson for Future Versions

Every version bump MUST include a checklist:
1. `settings.json` → `version` field updated
2. All new rules → added to `rules.auto_load`
3. All new skills → added to `skills.registered`
4. All new hooks → wired in `hooks` section
5. Version strings consistent across: `settings.json`, `CLAUDE.md`, `README.md`, `CHANGELOG.md`

