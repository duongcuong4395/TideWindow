//
//  AdaptiveDetentsTests.swift
//  TideWindowTests
//
//  UX-6 [ACCESSIBILITY_XXL] for sheets.
//

import SwiftUI
import Testing
@testable import TideWindow

@Suite("Adaptive sheet detents — UX-6")
struct AdaptiveDetentsTests {

    /// The regression that actually shipped: `.factorBreakdown` is declared
    /// `.sheet(detent: .medium)` in the route table, so its base set is
    /// `[.medium]` with no `.large` in it. The first guard only upgraded sets
    /// that ALREADY offered `.large`, so this exact case — the one whose AX5
    /// render showed a title and one and a half rows — was skipped.
    @Test("A medium-only sheet still opens large at accessibility sizes")
    func mediumOnlySheetIsUpgraded() {
        let resolved = AdaptiveDetents.resolved([.medium], dynamicTypeSize: .accessibility5)
        #expect(resolved == [.large])
    }

    @Test("Every accessibility size resolves to large")
    func allAccessibilitySizesUpgrade() {
        for size in DynamicTypeSize.allCases where size.isAccessibilitySize {
            #expect(
                AdaptiveDetents.resolved([.medium, .large], dynamicTypeSize: size) == [.large],
                "\(size) is an accessibility size"
            )
        }
    }

    /// The upgrade must not reach default sizes — a medium sheet that always
    /// opened full-height would cover the screen it was explaining.
    @Test("Non-accessibility sizes keep the sheet's own detents")
    func standardSizesAreUntouched() {
        for size in DynamicTypeSize.allCases where !size.isAccessibilitySize {
            #expect(AdaptiveDetents.resolved([.medium], dynamicTypeSize: size) == [.medium])
            #expect(
                AdaptiveDetents.resolved([.medium, .large], dynamicTypeSize: size)
                    == [.medium, .large]
            )
        }
    }
}
