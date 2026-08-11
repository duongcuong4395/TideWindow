# Rubric — FW-14 Interaction Choreography (Phase 4/6)

`{"ok": true|false, "reason": "..."}`

Was manual self-attestation until v26.

⚠️ FW-14 is NOT PRD-G-14. Different gates, different documents, colliding
numbers — a known hazard recorded in `.claude/gates/registry.json`.

For the View just written:
- Does every state change (load → content, empty → filled, tap → response)
  animate with an `AppMotion` token rather than appearing instantly or with a
  raw `.easeInOut`?
- Do simultaneous animations share a timing origin, or do they visibly race?
- Is there a motion on this screen that exists only because motion was
  available? Decoration is a `false`; the vocabulary's motion section decides
  which interaction classes get motion at all.

`ok: false` only for a contradiction of `design-vocabulary.md`'s Motion section
or an un-tokenised animation. Absent the vocabulary, check tokenisation only.
