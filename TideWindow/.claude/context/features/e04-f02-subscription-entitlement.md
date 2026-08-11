# Feature: Subscription & Entitlement (E04-F02)
> Slice of PROJECT_CONTEXT.md | Priority: P1 | Milestone: M2
> Source: PRD §11 Functional Requirements, verbatim. Domain rules: R-4.1.1, R-4.1.2, R-4.1.3
> The Acceptance Criteria below are the ONLY evidence /go and /review use to confirm this feature was implemented correctly.

#### Feature [E04-F02] — Subscription & Entitlement

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a user who relies on this weekly, I want to pay for the version that holds all my spots and my own rules, without losing anything if I stop. | 🟡 P1 | M |
| Context | StoreKit 2, one subscription group, monthly $4.99 / annual $39.99, 7-day free trial. Entitlement cached in Keychain and re-verified at most daily. |
| Domain Rule Ref | R-4.1.1, R-4.1.2, R-4.1.3 → `EntitlementService.current()` / `AppError.entitlementRequired(feature:)`, `AppError.purchaseFailed(underlying:)` |
| API Contract | StoreKit 2 (`Product.products(for:)`, `Transaction.currentEntitlements`). No receipt-validation server in V1 — on-device verification only. |
| Acceptance Criteria | AC1 [UT-F402-01] P1 — the paywall always names the feature that triggered it at the top ("Custom rules are part of TideWindow Pro."). AC2 [UT-F402-02] P1 OFFLINE — StoreKit unreachable → the last cached entitlement is honoured; if none was ever cached, `.free`; the paywall shows "Can't reach the App Store" with Retry rather than a blank product list. AC3 [UT-F402-03] P1 — "Restore Purchases" is present on the paywall and in Settings. AC4 [UT-F402-04] P1 DOWNGRADE — on expiry, R-4.1.3 archives all but the 3 most recent spots and no user data is deleted; a unit test asserts row counts before and after are equal. AC5 [UT-F402-05] P1 — subscription terms, price, period, and a link to the privacy policy and terms are visible on the paywall without scrolling, per App Store Guideline 3.1.2. AC6 [UT-F402-06] P1 CONCURRENT — double-tapping "Start free trial" issues exactly one purchase request; the button is disabled from the first tap. |
| UI Spec | [Plan toggle] / `SegmentedPlanPicker` / monthly/annual / `AppSpring.button` / `impact(.light)` — [CTA] / `PrimaryButtonStyle` / `colorAccent` fill, the only accent element on screen / `AppMotion.buttonPress` / `impact(.medium)` on success — [Feature table] / `ComparisonTable` / scroll-revealed / `AppMotion.listItemAppear` / none |
| Figma | None — spec-driven |
| Dependencies | App Store Connect subscription configuration → Section 24.2 |

