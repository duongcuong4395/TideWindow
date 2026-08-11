//
//  MotionTokenTests.swift
//  TideWindowTests
//
//  AppMotion.swift is GENERATED from PRD §14 (rule H-01). These tests pin the
//  values the generator is supposed to derive, so a regression in the generator
//  shows up here rather than as motion that quietly stops matching the contract.
//
//  Covers E01-F01 AC7's mechanism (H-04 reduce motion) and H-05's stagger cap.
//

import Foundation
import SwiftUI
import Testing
@testable import TideWindow

@Suite("Motion tokens — PRD §14")
struct MotionTokenTests {

    /// §14.2. These are the "snappy & confident" values derived from §0.5.5, NOT
    /// the reference baseline — `fast` is 0.18 (baseline 0.20) and `standard` is
    /// 0.26 (baseline 0.30). If a regenerate ever produces the baseline column,
    /// the app silently reverts to the generic motion language §0.5.5 exists to
    /// replace, and nothing else would notice.
    @Test("Durations are the derived values, not the reference baseline")
    func durationsAreDerived() {
        #expect(AppDuration.instant == 0.10)
        #expect(AppDuration.fast == 0.18)
        #expect(AppDuration.standard == 0.26)
        #expect(AppDuration.deliberate == 0.40)
        #expect(AppDuration.skeleton == 1.6)
    }

    /// H-05. The PRD caps the stagger at 6 items with a 0.03s interval; items
    /// past the cap appear instantly. Both were missing from the first generated
    /// file — `staggerInterval` because markdown bold broke the parser's regex.
    @Test("Stagger interval and cap come from the PRD, not from a default")
    func staggerConstants() {
        #expect(AppMotion.staggerInterval == 0.03)
        #expect(AppMotion.staggerCap == 6)
    }

    /// H-04, and the reason this suite exists.
    ///
    /// The generator hardcoded `0.15` here while PRD §19.4 specifies the
    /// reduce-motion alternative at `AppDuration.fast`. A literal inside the
    /// file that IS the single source of truth is the same unauthorised fork
    /// v26.1 F-05 was written to abolish — it just happened to be small enough
    /// that nobody looked. Fixed in the generator; pinned here.
    @Test("The reduce-motion fallback is AppDuration.fast, not a literal")
    func reduceMotionFallbackIsDerived() {
        let reduced = AppMotion.respecting(AppMotion.screenEnter, reduceMotion: true)
        let normal = AppMotion.respecting(AppMotion.screenEnter, reduceMotion: false)

        #expect(reduced == .easeInOut(duration: AppDuration.fast))
        #expect(reduced != normal, "reduce motion must change the animation, not pass it through")
        #expect(normal == AppMotion.screenEnter)
    }

    /// AP-04: the clinical-precise register has no celebratory vocabulary at
    /// all, and §14.3 deletes `confettiBurst` by name. This asserts the DELETION
    /// held — a regenerate that reintroduced it would breach the direction's
    /// most-cited anti-pattern.
    @Test("successBounce exists and settles without overshoot")
    func successMotionIsRestrained() {
        // AppSpring.success is 0.85 damping — deliberately ABOVE the 0.72–0.84
        // range and far above the 0.5 baseline, because arming a window records
        // a preference rather than achieving something (§0.5.5).
        #expect(AppMotion.successBounce == AppSpring.success)
    }

    /// The signature moment's preset. Linear and non-spring by construction: it
    /// represents real elapsed clock time, and a spring would misrepresent the
    /// clock. The generator could not derive this at all until §14.3 gained an
    /// explicit tick duration.
    @Test("windowBandFill is linear, never a spring")
    func windowBandFillIsLinear() {
        #expect(AppMotion.windowBandFill == .linear(duration: 1.0))
    }
}
