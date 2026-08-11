---
name: auth-flow
description: >
  Generate a production-ready authentication flow: Sign in with Apple,
  session/token persistence in Keychain, auto-login, and sign-out. Use when
  the user asks to add login, sign up, authentication, or "let users sign in".
  Added 2026-07 based on comparative audit vs. rshankras/claude-code-apple-skills
  (generators/auth-flow) — this framework had Keychain guidance
  (swift-security-expert) but no ready-to-drop auth flow implementation.
---

# Auth Flow Generator (Sign in with Apple)

## When to use this vs. `swift-security-expert`
- `swift-security-expert` (`.claude/skills/advanced/`) → Keychain API details,
  biometric gating, general credential storage rules.
- **This skill** → the full flow wired together: button → credential → session
  → persisted login state → sign out.

## Core architecture

```swift
// Domain/Entities/AuthSession.swift
struct AuthSession: Codable, Sendable {
    let userID: String
    let email: String?
    let fullName: PersonNameComponents?
    let identityToken: Data
}

// Core/Security/KeychainSessionStore.swift
import Security

final class KeychainSessionStore {
    private let service = "com.yourapp.auth"
    private let account = "current-session"

    func save(_ session: AuthSession) throws {
        let data = try JSONEncoder().encode(session)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary) // replace if exists
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.saveFailed(status) }
    }

    func load() -> AuthSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(AuthSession.self, from: data)
    }

    func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum KeychainError: LocalizedError {
    case saveFailed(OSStatus)
    var errorDescription: String? { "Could not securely save session." }
}
```

```swift
// UI: Sign in with Apple button
import AuthenticationServices

struct SignInWithAppleButton: View {
    let onCompletion: (Result<ASAuthorization, Error>) -> Void

    var body: some View {
        SignInWithAppleButtonRepresentable(onCompletion: onCompletion)
            .frame(height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// ViewModel handling the result
@Observable
final class AuthViewModel {
    private let keychain = KeychainSessionStore()
    private(set) var session: AuthSession?

    init() { session = keychain.load() }

    func handle(_ result: Result<ASAuthorization, Error>) {
        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken else { return }

        let newSession = AuthSession(
            userID: credential.user,
            email: credential.email,
            fullName: credential.fullName,
            identityToken: tokenData
        )
        try? keychain.save(newSession)
        session = newSession
    }

    func signOut() {
        keychain.clear()
        session = nil
    }
}
```

## Checklist

```
□ identityToken sent to YOUR backend for verification — never trust client-side alone
□ credential.email/fullName only populated on FIRST sign-in — persist immediately
□ ASAuthorizationAppleIDProvider().getCredentialState(forUserID:) checked on launch
  to detect revoked Apple ID sign-in (user revoked in Settings)
□ kSecAttrAccessibleAfterFirstUnlock, not WhenUnlocked, if you need background refresh
□ Sign-out actually clears Keychain, not just in-memory state
```

## Notes
- If the app also needs email/password or third-party OAuth, keep this
  `AuthSession` model as the common contract and add other providers behind it —
  don't fork the session/persistence layer per provider.
- Apple requires Sign in with Apple to be offered if you support other 3rd-party
  logins (App Store Review Guideline 4.8) — check `asc-submission-health`
  before release if adding Google/Facebook login later.
