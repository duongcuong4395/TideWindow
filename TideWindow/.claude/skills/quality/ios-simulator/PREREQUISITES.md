# ios-simulator Skill — Prerequisites

## Required Tools

| Tool | Install | Purpose |
|---|---|---|
| `idb` (Meta iOS Debug Bridge) | `brew install facebook/fb/idb-companion` | UI automation, accessibility audit, gesture simulation |
| `python3` | Built-in macOS 12+ | Simulator scripts |
| `xcrun` | Xcode CLI tools | simctl commands |

## Quick Setup

```bash
# Check if idb is installed
idb --version 2>/dev/null || echo "idb NOT installed"

# Install idb
brew tap facebook/fb
brew install idb-companion

# Verify
idb list-targets
```

## Fallback (if idb unavailable)
Skills that require idb: accessibility_audit.py, gesture.py
Skills that work WITHOUT idb: sim_list.py, simctl_*.py, build_and_test.py, log_monitor.py, visual_diff.py

> **v26.3 (F-25).** `visual_diff.py` was listed as needing idb and separately
> required Pillow. It needs neither: it compares two PNG files on disk and
> decodes them through the stdlib-only `scripts/pngio.py`. There is nothing to
> install. If it cannot read a file it exits **78 INCONCLUSIVE** and says why,
> rather than failing or being silently skipped by its caller — which is what
> happened for three releases.

## Check before running

```bash
bash scripts/check-prerequisites.sh
```
