---
name: signature-effects
description: >
  Build the one bespoke visual moment an app is allowed to have — Metal shader
  effects (colorEffect, layerEffect, distortionEffect via ShaderLibrary),
  PhaseAnimator and KeyframeAnimator multi-step choreography, custom Layout
  containers, TextRenderer and MeshGradient. Use when implementing the
  Signature Moment named in .claude/context/design-direction.md, when a screen
  has passed every gate and still looks like a settings form, or when FW-18
  returns "generic". Also use when a token ban (FW-11) needs a justified
  exception for that one moment.
---

# Signature Effects — the one screen allowed to be bespoke

Every other skill in this framework pushes toward consistency: tokens, presets,
system components. That is correct for 95% of an app and it is also why apps
built to spec arrive looking like each other. This skill covers the deliberate
exception — the single moment `design-direction.md` nominates — and the APIs
that make it possible without hand-rolling UIKit.

**Precondition.** Read `.claude/context/design-direction.md` §Signature Moment
first. If it names no moment, stop: FW-15 has not been satisfied and there is
nothing to build. If it names more than one, that is an FW-15 failure too —
four signature moments is zero signature moments.

---

## The FW-11 exception, and how to claim it

FW-11 (`ci-checks.sh --section tokens`) bans hardcoded font sizes, colours and
animation values. A shader takes float constants; a bespoke type ramp takes a
size the token scale does not have. Tag the line:

```swift
.font(.system(size: 34, weight: .semibold, design: .rounded))
    // DESIGN: signature — week-close numeral, the one bespoke type ramp (design-direction.md §Signature Moment)
```

Rules the checker actually enforces (v26.1, F-12):

| | Result |
|---|---|
| no tag | counted as a violation |
| `// anything else` | counted — a trailing comment is **not** an exemption |
| `// DESIGN: x` | counted — the reason must be ≥12 characters |
| `// DESIGN: signature — …` **and** design-direction.md declares a Signature Moment | exempt |
| `// DESIGN: signature — …` with no Signature Moment declared | counted, with that diagnosis printed |

Before v26.1 every one of those rows was exempt, because the scan filtered any
line containing `//`. Do not rely on habits formed against the old behaviour.

Keep the exception to the signature screen. If `// DESIGN: signature` appears
in five files, the moment is not a moment.

---

## Choosing the technique

| Want | Use | iOS |
|---|---|---|
| Recolour per pixel | `.colorEffect` | 17 |
| Warp / ripple geometry | `.distortionEffect` | 17 |
| Read neighbouring pixels (blur, glow, shatter) | `.layerEffect` | 17 |
| Position/scale relative to geometry, no shader | `.visualEffect` | 17 |
| Discrete multi-step states (idle → fire → settle) | `.phaseAnimator` / `PhaseAnimator` | 17 |
| One property, many timed segments with overshoot | `.keyframeAnimator` | 17 |
| Per-glyph text animation | `TextRenderer` | 18 |
| Organic multi-point gradient | `MeshGradient` | 18 |
| Arrangement no stack can express | `Layout` | 16 |

Reach for the lowest row that works. A custom `Layout` that arranges six chips
on an arc is cheaper, more accessible and more debuggable than a shader that
fakes the same thing.

---

## PhaseAnimator — discrete states

Use when the moment has *named steps*. Each phase re-renders the closure and
the `animation:` closure picks the curve for the transition **into** that phase.

```swift
enum CelebratePhase: CaseIterable { case idle, lift, settle }

Text(total.formatted(.currency(code: "USD")))
    .phaseAnimator(CelebratePhase.allCases, trigger: weekClosed) { view, phase in
        view
            .scaleEffect(phase == .lift ? 1.18 : 1.0)
            .opacity(phase == .idle ? 0.0 : 1.0)
    } animation: { phase in
        switch phase {
        case .idle:   .easeOut(duration: 0.01)
        case .lift:   AppMotion.successBounce
        case .settle: AppSpring.card
        }
    }
```

`trigger:` is what replays it. Without a trigger it loops forever, which is
almost never what a signature moment wants.

**H-04.** Wrap the whole thing:

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
// ...
if reduceMotion {
    Text(total.formatted(.currency(code: "USD")))   // final state, no choreography
} else {
    celebratingTotal
}
```

Reading `UIAccessibility.isReduceMotionEnabled` instead is the v26.1 H-04 bug:
it is a UIKit global SwiftUI does not observe, so the View never re-renders
when the user changes the setting and the affordance silently does nothing.

## KeyframeAnimator — one property, a timeline

Use when a single value needs a shaped path (anticipation, overshoot, decay)
that a spring cannot express.

```swift
struct Wobble: Equatable { var scale = 1.0; var yOffset = 0.0; var degrees = 0.0 }

.keyframeAnimator(initialValue: Wobble(), trigger: milestoneReached) { view, w in
    view.scaleEffect(w.scale)
        .offset(y: w.yOffset)
        .rotationEffect(.degrees(w.degrees))
} keyframes: { _ in
    KeyframeTrack(\.yOffset) {
        SpringKeyframe(-38, duration: 0.28, spring: .bouncy)
        SpringKeyframe(0,    duration: 0.42, spring: .bouncy)
    }
    KeyframeTrack(\.scale) {
        LinearKeyframe(1.10, duration: 0.10)
        CubicKeyframe(0.94,  duration: 0.18)
        SpringKeyframe(1.00, duration: 0.42, spring: .snappy)
    }
    KeyframeTrack(\.degrees) {
        CubicKeyframe(-4, duration: 0.20)
        CubicKeyframe(4,  duration: 0.20)
        CubicKeyframe(0,  duration: 0.30)
    }
}
```

Tracks run in parallel and each has its own independent duration budget — they
do not have to sum to the same total. The keyframed value must be `Equatable`.

## Metal shader effects

Full recipes, the `[[stitchable]]` boilerplate and the three function
signatures: **`references/metal-shaders.md`**. Load it when you are actually
writing `.metal`; the summary here is enough to choose.

```swift
Rectangle()
    .colorEffect(ShaderLibrary.weekCloseSheen(.float(phase)))
```

Three things bite everyone once:

1. Shaders **do not animate by themselves.** Drive them with a changing
   parameter — a `TimelineView` date, or a keyframed `phase` — or nothing moves.
2. They are frequently **blank in Xcode Previews**. Verify on a real simulator
   before concluding the shader is wrong; FW-16 renders are the check that counts.
3. `.layerEffect` needs an honest `maxSampleOffset:`. Too small silently clips
   the effect at the edges; far too large costs fill rate for nothing.

## Custom Layout

```swift
struct ArcLayout: Layout {
    var radius: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews,
                      cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? radius * 2, height: radius + 44)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        guard subviews.count > 1 else {
            subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY),
                                  anchor: .center, proposal: .unspecified)
            return
        }
        let step = .pi / Double(subviews.count - 1)
        for (i, sub) in subviews.enumerated() {
            let a = .pi + step * Double(i)
            sub.place(
                at: CGPoint(x: bounds.midX + cos(a) * radius,
                            y: bounds.maxY + sin(a) * radius),
                anchor: .center, proposal: .unspecified)
        }
    }
}
```

`Layout` is fully accessible — VoiceOver reads real subviews in order — which
is why it beats a shader whenever it can do the job. Guard the degenerate
`subviews.count <= 1` case: `step` divides by `count - 1`.

---

## Non-negotiables

- **One moment.** FW-15 enforces exactly one. Adding a second dilutes the first.
- **H-04 reduce-motion path,** via `@Environment(\.accessibilityReduceMotion)`.
  Not a slower animation — the *end state*, immediately.
- **Reduce Transparency** (`\.accessibilityReduceTransparency`) if the effect
  relies on blur, glass or translucency.
- **VoiceOver is unaffected.** A shader is decoration: `.accessibilityHidden(true)`
  on the effect layer, and the semantic content stays readable underneath.
- **Budget it.** Effects on a scrolling row are a frame-rate bug, not a
  signature. Profile in Instruments if it renders during scroll (`@perf-auditor`).
- **Survive Phase 6.** TASK_6.1's "extract repeated UI to a Component" sweep
  will genericise this unless the GATE 8 exception recorded by
  `/design-direction` names the component. Check that it does before Phase 6.

## Verifying it worked

```bash
bash scripts/gate-run.sh FW-11                                   # exception honoured?
SCHEME=<App> SCREEN=<SignatureScreen> bash scripts/gate-run.sh FW-16   # 4 renders
bash scripts/gate-run.sh FW-18                                   # aesthetic verdict
```

FW-18 is the only gate a screen can fail for being generic, and it is the one
this skill exists to answer. If FW-18 still returns "generic" after a shader
has been added, the problem is the direction, not the effect — go back to
`design-direction.md` rather than adding a second effect.
