# PHASE_7: Performance, Debug & Security v4.4
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_7: Performance, Debug & Security v4.4
**skills_needed (READ BEFORE STARTING PHASE 7):**
- `skills/ui/swiftui-performance-audit/SKILL.md`
- `skills/advanced/swift-security-expert/SKILL.md`
- `skills/quality/perf-security-audit/SKILL.md` ← NEW: read at Phase 7 start

---

### TASK_7.0: review-fanout (NEW v25.2 — run FIRST, replaces the sequential sweep)
**type:** subagent_dispatch
**preset:** `review-fanout` in `.claude/agent-teams/team-config.json`

```
Dispatch these THREE specialists IN PARALLEL as background subagents. They
read the same tree and write nothing, so there are no conflicts and no shared
state — this is the one shape of parallelism this framework's own guidance
endorses without caveat (docs/WORKING-EFFICIENTLY.md §1: "Parallelise reading.
Serialise writing." / "Four agents auditing the same codebase is free").

  @perf-auditor            → TASK_7.1, 7.4, 7.5 findings
  @security-reviewer       → TASK_7.3, 7.6 findings
  @accessibility-auditor   → re-verify Phase 6.3 against the finished tree

Each returns a P0/P1/P2 list with file:line. Nothing else comes back — a 40k
token audit happens in ITS context and returns ~500 tokens to yours. That
context firewall, not the wall-clock speedup, is the main win.

THEN: the MAIN LOOP triages the three lists and applies fixes sequentially.
Writes are serialised through one agent. Single-writer for PROGRESS.md and
CHECKPOINT.md, as always.

WHY THIS IS NEW: the presets, the role validation (gate-selfaudit.sh §6) and
the written guidance all existed. Nothing invoked them. `grep -rn
"review-fanout|@perf-auditor|@security-reviewer"` across go.md and this file
returned zero hits before v25.2 — the entire multi-agent layer was reachable
only by a human typing @name. v25.1 fixed the preset role names; this is the
last mile it left.

FALLBACK: if subagent dispatch is unavailable, run TASK_7.1-7.6 sequentially
as before. The tasks below are unchanged and remain the source of truth for
WHAT to check.
```
**checkpoint_after:** task

---

### TASK_7.1: performance-static-audit
**type:** prompt_execute
**skill:** `skills/ui/swiftui-performance-audit/SKILL.md`
**action:**
```
Read skills/ui/swiftui-performance-audit/SKILL.md

Static code checks:
  □ No heavy computation in View body (move to Task / .task modifier)
  □ All List images: .resizable().scaledToFill().frame(w,h) — fixed size
  □ LazyVStack/LazyHStack for all grids/lists with > 20 items
  □ SwiftData: #Predicate with indexed fields (not post-fetch filter)
  □ URLSession: URLCache configured with memoryCapacity + diskCapacity
  □ All Task objects stored in @State and cancelled onDisappear
  □ @Observable properties: only accessed properties trigger re-render
  □ Equatable on ViewState<T> working correctly

Fix all issues. GATES: FW-2 (SwiftLint), FW-4 (force-unwrap). CHECKPOINT + COMMIT.
```

---

### TASK_7.2: performance-runtime-checklist (NEW)
**type:** prompt_execute
**action:**
```
Provide Instruments checklist for developer to run manually:

1. TIME PROFILER — CPU hotspots:
   Profile Debug build on real device (not Simulator)
   Heavy call stack in body → move to background Task
   Main thread > 50% during scroll → identify and move off-thread

2. ALLOCATIONS — Memory:
   Run Leaks instrument
   Retain cycles in closures → add [weak self]
   Timer not invalidated → fix in deinit
   URLSession task leak → cancel in onDisappear
   Target: high-water mark < 150MB for typical app

3. CORE ANIMATION — Rendering:
   Simulator: Debug → Color Blended Layers
   Red = blended layers → add .drawingGroup() or .compositingGroup()
   Simulator: Debug → Color Off-screen Rendered
   Yellow = expensive shadow → use .shadow with shadowPath

4. ENERGY LOG — Battery:
   Instruments: Energy Log while using app for 5 minutes
   No unexpected background wakeups
   No GPS/Bluetooth active when not needed

Static checks Claude performs:
  □ URLCache has limits set
  □ NSCache has countLimit + totalCostLimit
  □ All Task stored + cancelled
  □ Images downsampled before display

Fix all static issues. Document Instruments checklist in BUILD_ERRORS.md.
```

---

### TASK_7.3: security-audit
**gate:** FW-5 — `bash scripts/gate-run.sh FW-5` (NEW — MANDATORY before any release)
**type:** prompt_execute
**skill:** `skills/advanced/swift-security-expert/SKILL.md`
**action:**
```
Read skills/advanced/swift-security-expert/SKILL.md COMPLETELY first.
Read skills/advanced/swift-security-expert/references/credential-storage-patterns.md
Read skills/advanced/swift-security-expert/references/common-anti-patterns.md

SECURITY AUDIT CHECKLIST:

DATA STORAGE:
  □ ALL auth tokens → KeychainManager (kSecAttrAccessibleWhenUnlockedThisDeviceOnly)
  □ ALL user PII → SwiftData with @Attribute(.allowsCloudEncryption)
  □ ZERO sensitive data in UserDefaults
  □ ZERO sensitive data in NSCache (memory cache can be written to disk under pressure)
  □ ZERO secrets hardcoded in source: grep -rn "sk-\|api_key\|apiKey\s*=\s*\"" --include="*.swift"
  □ Keychain keys defined as enum cases (not raw strings anywhere)
  □ Keychain.clearAll() called on logout + account switch

NETWORK:
  □ ATS enabled — no NSAllowsArbitraryLoads: true in Info.plist
  □ Check NSExceptionDomains too (partial ATS bypass is equally dangerous):
    grep -A5 "NSExceptionDomains" */Info.plist — must be empty or justified
  □ All endpoints HTTPS only — grep URLComponents/URL(string:) for "http://"
  □ API keys from .xcconfig (not in Swift source — not even in Comments)
  □ Certificate pinning for payment / health / identity endpoints
  □ URLSession configuration:
    - Standard requests: URLSession.shared (uses system cache + cookies)
    - Privacy-sensitive (password reset, 2FA): URLSession(configuration: .ephemeral)
    - ⚠️ DO NOT use .ephemeral for general API calls — it disables caching entirely,
         wastes battery re-downloading cached responses, increases server load

INPUT VALIDATION:
  □ All user text inputs validated client-side (length, charset, format)
  □ URL schemes validated before openURL: allowedSchemes = ["https", "mailto"]
  □ Deep link parameters sanitized before routing
  □ Numeric inputs: min/max boundary enforced
  □ File uploads: MIME type + file extension validated (not just extension)

LOGGING:
  □ AppLogger used everywhere (no print() in production)
  □ All PII fields use .private: AppLogger.auth.info("\(email, privacy: .private)")
  □ Zero tokens/passwords/emails/deviceIds in any log output
  □ #if DEBUG guard on all debug-only log calls

CODE QUALITY:
  □ Zero force-unwrap on any network/Codable/external data path
  □ Codable: JSONDecoder uses .convertFromSnakeCase or custom keys — handles unknown fields
  □ Biometric: LAContext with .deviceOwnerAuthentication fallback + correct error handling
  □ SecRandomCopyBytes used for tokens/codes (not UUID() — UUID is not CSPRNG)

APP ATTEST (for payment / health / financial apps):
  □ DCAppAttestService.shared.isSupported checked at startup
  □ Attestation key generated and stored in Keychain on first launch
  □ Server validates attestation object before issuing sensitive API tokens
  □ DeviceCheck (DCDevice) used as fallback for pre-iOS 14 or unsupported devices

PRIVACY MANIFEST:
  □ PrivacyInfo.xcprivacy created in app target
  □ NSPrivacyAccessedAPITypes — every required reason code present:
      - NSPrivacyAccessedAPICategoryFileTimestamp (if using file dates)
      - NSPrivacyAccessedAPICategorySystemBootTime (if using uptime)
      - NSPrivacyAccessedAPICategoryDiskSpace (if checking free space)
      - NSPrivacyAccessedAPICategoryUserDefaults (if using UserDefaults)
  □ NSPrivacyCollectedDataTypes — accurate and minimal disclosure
  □ NSPrivacyTracking: false (unless using IDFA — must justify)
  □ Third-party SDKs: check each SDK's own PrivacyInfo.xcprivacy is present

Fix ALL issues. Document any accepted risk in docs/SECURITY_NOTES.md with justification.
CHECKPOINT + COMMIT after each fix category.
```

---

### TASK_7.4: battery-thermal-audit (NEW)
**type:** prompt_execute
**action:**
```
BATTERY & THERMAL EFFICIENCY CHECKLIST:

BACKGROUND WORK:
  □ Background sync via BGTaskScheduler (not Timer-based polling)
  □ Network requests batched (not N individual calls per data item)
  □ In-flight request deduplication — same URL + params → return existing Task
  □ Location: CLLocationManager.significantLocationChangeMonitoringAvailable
    unless real-time GPS explicitly required by feature

ANIMATIONS — battery killers if not cancelled:
  □ Every withAnimation(.repeatForever()) has corresponding .onDisappear cancel
  □ SkeletonView: phase = 0 in .onDisappear (verified pattern 8 in CLAUDE.md)
  □ All @State loadTask stored and cancelled in .onDisappear
  □ CAAnimation: removeOnCompletion = true on all layer animations

THERMAL MANAGEMENT (ProcessInfo):
  □ Register for thermal state changes in AppState:
    NotificationCenter.default.addObserver(
        forName: ProcessInfo.thermalStateDidChangeNotification,
        object: nil, queue: .main
    ) { _ in
        switch ProcessInfo.processInfo.thermalState {
        case .nominal, .fair: break  // full performance
        case .serious: reduceBackgroundWork()  // pause non-critical syncs
        case .critical: pauseAllNonEssential() // emergency throttle
        @unknown default: break
        }
    }
  □ Video encoding / heavy ML inference checks thermalState before starting

RENDERING:
  □ .drawingGroup() on complex composited card views (reduces GPU overdraw)
  □ Opaque background on all List rows (avoid transparency in scroll paths)
  □ Image formats: HEIF or WebP for photos in Assets.xcassets

NETWORK CACHING (save battery by avoiding redundant downloads):
  □ URLCache configured: memoryCapacity(4MB) + diskCapacity(20MB)
  □ ETag / Last-Modified headers respected for conditional GET requests
  □ URLSession.shared for standard requests (uses system cache)
  □ URLSession(configuration: .ephemeral) ONLY for privacy-critical requests
    (password reset, 2FA verification) — NOT for general API calls

Fix all issues found. Document thermal-heavy operations in BUILD_ERRORS.md.
CHECKPOINT + COMMIT.
```

---

### TASK_7.5: memory-audit (NEW)
**type:** prompt_execute
**action:**
```
MEMORY AUDIT CHECKLIST:

RETAIN CYCLES:
  □ All @escaping closures use [weak self]
  □ All Task blocks use [weak self] or explicit captures
  □ Timer invalidated in deinit
  □ Combine: AnyCancellable stored in Set<AnyCancellable>

IMAGE MEMORY:
  □ All images downsampled to display size before UIImage creation
  □ NSCache: countLimit = 100, totalCostLimit = 50MB
  □ AsyncImage: .transaction used for fade, phase handling correct

LARGE DATA:
  □ SwiftData: fetchLimit on all queries (no "load all")
  □ Filtering via #Predicate (not in-memory filter)
  □ Large media (video/audio) streamed, not fully loaded

MEMORY PRESSURE:
  □ NotificationCenter.didReceiveMemoryWarningNotification handled
  □ Handler clears: imageCache + non-essential in-memory state

Fix ALL. CHECKPOINT + COMMIT after each fix.
```

---

### TASK_7.6: binary-hardening-audit (NEW — MANDATORY for ALL apps)
**type:** prompt_execute
**skill:** `skills/advanced/swift-security-expert/SKILL.md`
**action:**
```
Read skills/advanced/swift-security-expert/references/common-anti-patterns.md
Read skills/advanced/swift-security-expert/references/credential-storage-patterns.md

BINARY HARDENING CHECKLIST:

BUILD SETTINGS (verify in Release configuration):
  □ STRIP_SWIFT_SYMBOLS = YES
  □ DEAD_CODE_STRIPPING = YES
  □ GCC_OPTIMIZATION_LEVEL = s (optimize for size — harder to reverse)
  □ ENABLE_TESTABILITY = NO (for Release)
  □ DEBUG_INFORMATION_FORMAT = dwarf-with-dsym (symbols in dSYM, NOT in binary)
  □ OTHER_SWIFT_FLAGS must NOT contain -Onone in Release
  □ GCC_SYMBOLS_PRIVATE_EXTERN = YES (marks symbols as private extern)

BINARY SCANNING (run on built product — catch what source review misses):
  □ String literals audit:
    strings $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep -iE "api|key|secret|token|password|bearer|sk-|pk-|aws"
    → Any match = BLOCKER (fix by moving to .xcconfig + Keychain)

  □ Symbol audit (sensitive class names exposed):
    nm -arch arm64 $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep -v " U " | grep -iE "password|credential|payment|auth"
    → Review all matches — internal symbols should not expose sensitive domain names

  □ PIE (Position Independent Executable) enabled:
    otool -hv $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) | grep PIE
    → Must show "PIE" flag

  □ Stack protection:
    otool -Iv $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep "stack_chk"
    → Must show ___stack_chk_guard

LINKED LIBRARIES:
  □ No debug/test frameworks linked in Release:
    otool -L $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep -iE "XCTest|test|debug"
    → Must return empty

  □ Verify no unexpected dynamic libraries injected (supply chain):
    otool -L ... | grep -v "/usr/lib\|/System\|@rpath\|@executable_path"

SPM DEPENDENCY AUDIT:
  □ Package.resolved committed and pinned to exact versions (not ranges)
  □ Review all dependencies for known CVEs:
    swift package show-dependencies --format json | python3 -c "
    import json,sys; deps=json.load(sys.stdin)
    print('\n'.join(f'{d[\"identity\"]} {d[\"version\"]}' for d in deps.get('dependencies',[])))"
  □ Minimize dependency count — each SPM package is an attack surface

OBJECTIVE-C RUNTIME EXPOSURE:
  □ @objc and @objcMembers annotations: audit all usages
    grep -rn "@objc\|@objcMembers\|NSObject" --include="*.swift" | grep -v "//\|Test"
    → Minimize: every @objc symbol is class-dump visible
  □ Swift classes that DON'T need ObjC interop: use `final` to prevent subclassing
  □ Sensitive model types: prefer pure Swift (not NSObject subclasses)

Fix ALL critical findings. Document accepted risks in docs/SECURITY_NOTES.md.
CHECKPOINT + COMMIT.
```

---

### TASK_7.7: build-release-verify
**type:** build_check
```bash
xcodebuild build \
  -scheme [AppName] \
  -configuration Release \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES \
  | xcpretty
```
**goal:** 0 warnings in Release build (warnings as errors)

---
