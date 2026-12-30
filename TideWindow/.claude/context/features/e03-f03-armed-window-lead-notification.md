# Feature: Armed Window Lead Notification (E03-F03)
> Slice of PROJECT_CONTEXT.md | Priority: P2 | Milestone: M3
> Source: PRD §11 Functional Requirements, verbatim. Domain rules: R-3.2.1
> The Acceptance Criteria below are the ONLY evidence /go and /review use to confirm this feature was implemented correctly.

#### Feature [E03-F03] — Armed Window Lead Notification

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want one alert before the window I armed, so I can leave on time without watching the clock. | 🟠 P2 | S |
| Context | The **only** notification in the app (R-3.2.1, AP-06). Scheduled at arm time, cancelled on disarm. |
| Domain Rule Ref | R-3.2.1 → `NotificationScheduler.scheduleLeadOnly(for:)` / `AppError.liveActivityUnavailable(reason:)` is unrelated — a notification failure never blocks arming |
| API Contract | None — local `UNTimeIntervalNotificationTrigger`. |
| Acceptance Criteria | AC1 [UT-F303-01] P2 — exactly one pending request exists at any time; a unit test asserts `getPendingNotificationRequests().count <= 1`. AC2 [UT-F303-02] P2 — disarming cancels the request within the same transaction. AC3 [UT-F303-03] P2 — title "Opens in [N] min · [Spot name]", body "Score [S] · [tide stage], gust [G] kt [direction]" — final copy, no placeholders. AC4 [UT-F303-04] P2 — tapping routes to `.spotDetail(spotId:focusWindow:)`. AC5 [UT-F303-05] P2 — the notification contains no marketing, upsell, or re-engagement copy of any kind (AP-06). |
| UI Spec | N/A — system notification presentation |
| Figma | None — spec-driven |
| Dependencies | E03-F01 |

