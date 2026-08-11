---
paths:
  - "**/*Auth*.swift"
  - "**/*Keychain*.swift"
  - "**/*Network*.swift"
  - "**/*API*.swift"
  - "**/Security/**/*.swift"
  - "**/*Repository*.swift"
  - "**/*Service*.swift"
---
# Security Rules

> Apply to every feature. Read `.claude/skills/advanced/swift-security-expert/SKILL.md` for deep implementation details.

---

## Data Storage

| Data Type | Storage | FORBIDDEN |
|-----------|---------|-----------|
| Auth tokens, refresh tokens | Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) | UserDefaults, plist, CoreData |
| API keys | Keychain or environment secrets | Hardcoded in source |
| User PII (email, phone) | Encrypted storage | Plain UserDefaults |
| Session state | Keychain or in-memory | NSUserDefaults |
| Non-sensitive settings | UserDefaults | — |

```swift
// ✅ CORRECT
try KeychainManager.save(token, for: .authToken)

// ❌ FORBIDDEN
UserDefaults.standard.set(token, forKey: "token")
```

---

## Logging — PII Rules

```swift
// ✅ CORRECT — privacy label required for any user data
AppLogger.auth.info("Login attempt: \(userId, privacy: .private)")
AppLogger.network.error("Request failed: \(statusCode, privacy: .public)")

// ❌ FORBIDDEN — PII exposed in logs
print("Token: \(token)")
logger.info("User email: \(email)")   // no privacy label
```

---

## Network Security

```swift
// ✅ CORRECT — ephemeral session for API calls (no persistent cache/cookies)
let session = URLSession(configuration: .ephemeral)

// ✅ CORRECT — certificate pinning via Network.framework or Security framework
// See skills/advanced/swift-security-expert/SKILL.md for SecTrust implementation

// ❌ FORBIDDEN
URLSession.shared   // for authenticated API calls (shares cookies/cache)
```

**ATS (App Transport Security)**  
- No `NSExceptionDomains` in production builds  
- No `NSAllowsArbitraryLoads: true`  
- All API domains must use HTTPS/TLS 1.2+

---

## App Attestation (iOS 14+)

For apps with backend validation, implement App Attest to verify requests come from genuine Apple devices. See `docs/workflow/PHASE_7.md` for implementation steps.

---

## Binary Hardening Checklist (Phase 7.6)

Run `scripts/security-scan.sh` before every release:

- [ ] Bitcode disabled for release (reduces attack surface)
- [ ] `__RESTRICT` segment present to block dyld injection
- [ ] Stack canaries enabled (`-fstack-protector-all`)
- [ ] PIE enabled (Position Independent Executable)
- [ ] No `NSExceptionDomains` in Info.plist
- [ ] Privacy manifest (`PrivacyInfo.xcprivacy`) complete
- [ ] No hardcoded secrets (run `grep -r "sk-\|Bearer \|password"`)

---

## Input Validation

```swift
// Validate ALL user input before processing
// Use typed AppError.validationFailed(field:reason:) for validation errors
// Never expose raw server error messages to UI — always map to AppError
```

---

## Security Audit Phases

| Phase | Task | Skill |
|-------|------|-------|
| 3.6 | Keychain + ATS setup | `skills/advanced/swift-security-expert/SKILL.md` |
| 7.3 | Network security + App Attest | `skills/quality/perf-security-audit/SKILL.md` |
| 7.6 | Binary hardening | `scripts/security-scan.sh` |
