# Rubric — FW-13 UX Psychology (Phase 4/6)

`{"ok": true|false, "reason": "..."}`

Was **manual self-attestation into CHECKPOINT.md** until v26 — the model
asserting it had checked, which is not a check. Now a judgment that can return
false.

Against `.claude/context/ux-behavior.md`, for the View just written:
- Is the primary action unambiguous within one second of looking at the screen?
- Does anything compete with it for attention that should not?
- Does the cognitive load match what ux-behavior.md specifies for this screen?
- Are destructive actions distinguishable from constructive ones by more than
  colour alone?

`ok: false` only when a stated ux-behavior.md requirement is contradicted.
Absent a `ux-behavior.md`, always return `ok: true`.
