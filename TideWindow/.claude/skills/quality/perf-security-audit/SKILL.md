---
name: perf-security-audit
description: >
  Combined performance, memory, battery, and security audit for iOS apps.
  Use during Phase 7 (all TASK_7.x) and before any App Store submission.
  Covers: memory leaks, retain cycles, bounded caches, task cancellation,
  battery efficiency, background work, Keychain usage, OSLog privacy,
  ATS, network security, and production readiness gate.
---

# Performance + Security Audit — iOS v4.3

## TASK_7.2: Runtime Performance Checklist

### Instruments — Developer runs these manually:

**Time Profiler:**
- Profile Debug build on real device (Simulator != real performance)
- Find: heavy call stack in View body → move to background Task
- Flag: main thread > 50% during scroll → find bottleneck

**Allocations + Leaks:**
- Run Leaks instrument for 5 minutes of typical use
- Find: retain cycles → closure captures, Timer, delegates
- Find: URLSession task leak → not cancelled on view disappear
- Target: memory high-water mark < 150MB

**Core Animation:**
- Simulator Debug menu → Color Blended Layers (red = blended)
- Fix blended: add .drawingGroup() or .compositingGroup()
- Simulator Debug menu → Color Off-screen Rendered (yellow)
- Fix offscreen: use .shadow(radius:) with .drawingGroup(), avoid masksToBounds in lists

### Static Checks (Claude performs):
```
□ No heavy computation in View body
□ All List images: fixed frame + .resizable().scaledToFill()
□ LazyVStack/LazyHStack for > 20 items
□ SwiftData: #Predicate with @Index fields
□ URLCache: memoryCapacity + diskCapacity configured
□ All Task objects: stored + cancelled in onDisappear
□ NSCache: countLimit + totalCostLimit always set
□ Images downsampled to display size before UIImage
□ @Observable: only accessed properties in body (granularity)
```

## TASK_7.3: Security Audit

### Data Storage:
```
□ ALL auth tokens → KeychainManager (kSecAttrAccessibleWhenUnlockedThisDeviceOnly)
□ ALL PII → @Attribute(.allowsCloudEncryption) in SwiftData
□ ZERO sensitive data in UserDefaults
□ ZERO sensitive data in NSCache
□ ZERO hardcoded secrets in source (sk-, apiKey =, "Bearer ")
□ KeychainKey enum used (not raw strings)
□ Keychain.clearAll() called on logout
```

### Network:
```
□ ATS enabled — no NSAllowsArbitraryLoads: true in Info.plist
□ Check NSExceptionDomains too (partial ATS bypass equally dangerous)
□ All endpoints HTTPS — grep URL(string: for "http://"
□ API keys in .xcconfig (not in Swift source, not even in comments)
□ Certificate pinning for payment/health/identity endpoints
□ URLSession usage rules:
  - Standard API calls: URLSession.shared (system cache = better battery)
  - Privacy-critical only (2FA, password reset): URLSession(configuration: .ephemeral)
  ⚠️ NEVER .ephemeral for general requests — disables caching, wastes battery
□ Request timeout: timeoutIntervalForRequest = 30s, timeoutIntervalForResource = 60s
```

### Logging:
```swift
// WRONG — PII exposed
print("User email: \(email)")
logger.info("Token: \(token)")

// RIGHT — privacy-aware logging  
AppLogger.auth.info("Login: \(userId, privacy: .private)")
AppLogger.network.error("Failed: \(error.localizedDescription, privacy: .public)")
// Never log: passwords, tokens, emails, deviceId, payment info
```

### Code Quality:
```
□ Zero force-unwrap on network/Codable data
□ Codable: decoder.unknownKeyDecodingStrategy = .ignore (future API fields)
□ URL schemes validated before openURL
□ Deep link params sanitized before use
□ Biometric: LAContext with correct error handling
```

### Privacy Manifest:
```
□ PrivacyInfo.xcprivacy created
□ NSPrivacyAccessedAPITypes: FileTimestamp, SystemBootTime, DiskSpace (as used)
□ NSPrivacyCollectedDataTypes: accurate disclosure
□ NSPrivacyTracking: false (unless using tracking — justify in SECURITY_NOTES.md)
```

## TASK_7.4: Battery/Thermal Audit

```
BACKGROUND WORK:
□ BGTaskScheduler for sync (not Timer-based polling)
□ Network requests batched — not N individual calls per data item
□ In-flight request deduplication implemented
□ Location: CLLocationManager significant-change API unless real-time

ANIMATIONS:
□ withAnimation(.repeatForever) always cancelled in onDisappear
□ loadTask?.cancel() in every view's onDisappear
□ CAAnimation: removeOnCompletion = true

RENDERING:
□ .drawingGroup() on complex composited views (reduces GPU overdraw)
□ Prefer opaque views in scrolling lists
□ Image assets: HEIF/WebP for photos, PDF for icons

NETWORK:
□ URLCache configured (prevents re-downloading)
□ ETag/Last-Modified headers respected
□ No concurrent duplicate requests
```

## TASK_7.5: Memory Audit

```
RETAIN CYCLES:
□ All @escaping closures: [weak self]
□ All Task blocks: Task { [weak self] in guard let self else { return } }
□ Timer: invalidate() in deinit
□ Combine: Set<AnyCancellable> stored, not leaked

IMAGE MEMORY:
□ NSCache countLimit = 100, totalCostLimit = 50*1024*1024
□ All remote images downsampled to display size
□ AsyncImage with .transaction for fade (avoid memory build-up)

LARGE DATA:
□ SwiftData fetchLimit on all queries
□ Never load entire table into memory for filtering
□ Video/audio: streamed via AVAsset, not Data

MEMORY PRESSURE:
□ Handler for UIApplication.didReceiveMemoryWarningNotification
□ Handler clears: imageCache, non-essential in-memory collections
```

## TASK_8.0: Production Readiness Gate

```bash
# Run these commands — ALL must pass before App Icon:

# 1. Zero warnings in Release
xcodebuild build -scheme [App] -configuration Release \
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES | xcpretty

# 2. Zero force-unwrap in production code
grep -rn '[^!=]![^=]' --include="*.swift" | grep -v '//' | grep -v '#if DEBUG'

# 3. Zero print() in production
grep -rn 'print(' --include="*.swift" | grep -v '#if DEBUG' | grep -v '//'

# 4. Zero hardcoded secrets
grep -rn 'sk-\|apikey\|api_key\|"Bearer \|secret' --include="*.swift" | grep -v '//'

# 5. Check Info.plist for ATS
grep -n 'NSAllowsArbitraryLoads' [App]/Info.plist
# Should return nothing (or false)
```

UI checklist:
```
□ iPhone SE (375pt) + iPhone 16 Pro Max (430pt) tested
□ Dynamic Type Accessibility XXL tested
□ Dark Mode tested
□ VoiceOver navigation logical
□ Contrast: 4.5:1 body text, 3:1 large text
□ App launch < 400ms to first meaningful content
□ 60fps scroll on iPhone 12
□ Memory < 150MB typical use
```

## TASK_7.6: Binary Hardening Checklist

```bash
# Run after building Release configuration:
bash scripts/security-scan.sh path/to/App.app

# The script checks:
# ✅ PIE enabled (ASLR)
# ✅ Stack protection (canary)
# ✅ No debug frameworks linked
# ✅ No secrets in binary strings
# ✅ Symbol table stripped
# ✅ No unexpected linked libraries

# Manual: Build settings to verify in Release:
# STRIP_SWIFT_SYMBOLS = YES
# DEAD_CODE_STRIPPING = YES
# GCC_OPTIMIZATION_LEVEL = s
# ENABLE_TESTABILITY = NO
```

## TASK_8.0 CI Quick Commands

```bash
# Run all CI checks before committing:
bash scripts/ci-checks.sh

# Strict mode (warnings = failure, for CI pipelines):
bash scripts/ci-checks.sh --strict

# Binary scan (after Release build):
bash scripts/security-scan.sh $(find ~/Library/Developer/Xcode/DerivedData -name "*.app" | head -1)
```
