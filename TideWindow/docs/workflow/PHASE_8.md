# PHASE_8: Release Prep (UPGRADED v4.3)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_8: Release Prep (UPGRADED v4.3)

### TASK_8.0: final-quality-gate (MANDATORY before app icon)
**type:** prompt_execute
**action:**
```
PRODUCTION READINESS GATE — ALL must pass before TASK_8.1:

CODE QUALITY:
  □ 0 compiler warnings: SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
  □ 0 force-unwrap in non-test code:
    grep -rn '[^!=!]![^=]' --include="*.swift" | grep -v "//\|Test\|Spec\|Mock"
  □ 0 print() in production:
    grep -rn 'print(' --include="*.swift" | grep -v '#if DEBUG\|//'
  □ 0 DispatchQueue.main in production:
    grep -rn 'DispatchQueue.main' --include="*.swift" | grep -v '//'
  □ 0 hardcoded secrets:
    grep -rn 'sk-\|api_key\s*=\|"Bearer \|password\s*=\s*"' --include="*.swift"
  □ 0 NSLocalizedString() — must use String(localized:) with .xcstrings:
    grep -rn 'NSLocalizedString' --include="*.swift"
  □ 0 TODO/FIXME in feature code (allowed in comments only):
    grep -rn 'TODO\|FIXME\|HACK\|XXX' --include="*.swift" | grep -v '//'

UI / EMOTION QUALITY:
  □ Every list screen tested: shows SkeletonView (not ProgressView) during load
  □ Every list screen tested: shows EmptyStateView with SF symbol + CTA
  □ Every error state shows: message + retry button + .error haptic fires
  □ Every primary button: spring scale press animation verified
  □ App tested: iPhone SE (375pt) + iPhone 16 Pro Max (430pt)
  □ App tested: Dynamic Type Accessibility XXL — no truncation, no overlap
  □ App tested: Dark Mode — all colors adaptive
  □ Contrast ratio: ≥ 4.5:1 body text, ≥ 3:1 large text
  □ VoiceOver: logical navigation order on all screens

PERFORMANCE:
  □ App launch < 400ms to first meaningful content (measure with Instruments)
  □ 60fps scroll on iPhone 12 (no dropped frames in Core Animation)
  □ Memory < 150MB typical use (Allocations instrument)
  □ No Leaks instrument warnings

SECURITY & BINARY:
  □ All TASK_7.3 checklist ✅
  □ All TASK_7.6 binary hardening ✅
  □ PrivacyInfo.xcprivacy present and accurate
  □ strings binary scan clean (no secrets in binary)
  □ PIE enabled in Release binary

STRING CATALOG:
  □ All Localizable.xcstrings keys present (zero missing translations for primary locale)
    xcodebuild -scheme [AppName] -showBuildSettings | grep PRODUCT_BUNDLE
    → Xcode will show ⚠️ for missing keys — must be 0 warnings

Log all failures to docs/RELEASE_BLOCKERS.md
DO NOT proceed to TASK_8.1 if any P0 blocker exists.
```

### TASK_8.1: app-icon — MANUAL_GATE (same as v4.2)

### TASK_8.2: privacy-manifest (UPGRADED)
**action:**
```
Review PROJECT_CONTEXT.md for privacy-sensitive APIs used.
Create PrivacyInfo.xcprivacy with:
  NSPrivacyAccessedAPITypes: all required reasons
  NSPrivacyCollectedDataTypes: accurate data collection disclosure
  NSPrivacyTracking: false (unless using tracking — must justify)
Cross-reference with TASK_7.3 security audit findings.
```

### TASK_8.3: version-bump (same as v4.2)

---
