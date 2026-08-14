//
//  AdaptiveDetents.swift
//  TideWindow
//
//  UX-6 [ACCESSIBILITY_XXL], applied to sheets.
//
//  A `.medium` sheet is sized for default type. At AX5 the same detent shows a
//  title and about one and a half rows, with nothing on screen to say the rest
//  is a drag away — the content is present, reachable, and invisible.
//
//  Found by reading the AX5 render of the factor breakdown, not by inspection:
//  the code declared `[.medium, .large]` in the sheet's own body and looked
//  correct, while the PRESENTER (`RootView` + the `AppRoute` table) applied its
//  own detent from the outside and won. Two of the three sheets in the app had
//  the same shape.
//

import SwiftUI

extension View {
    /// Applies `base`, except at accessibility type sizes where it collapses to
    /// `.large` alone — so the sheet opens at the only size its content fits in.
    ///
    /// The first version only upgraded sets that ALREADY offered `.large`,
    /// which excluded the single case that needed it most: `.factorBreakdown`
    /// is declared `.sheet(detent: .medium)` in the route table, so its set is
    /// `[.medium]` and the guard skipped it. The AX5 render was byte-identical
    /// across three attempted fixes, which is what said the fix wasn't landing.
    func adaptiveDetents(
        _ base: Set<PresentationDetent>,
        dynamicTypeSize: DynamicTypeSize
    ) -> some View {
        presentationDetents(AdaptiveDetents.resolved(base, dynamicTypeSize: dynamicTypeSize))
    }
}

enum AdaptiveDetents {
    /// The set choice, lifted out of the modifier so it can be tested. The
    /// modifier itself returns an opaque View and its detent set is not
    /// observable from a test — which is why the original guard survived three
    /// rounds of "fixed and recaptured" before a render showed it hadn't.
    static func resolved(
        _ base: Set<PresentationDetent>,
        dynamicTypeSize: DynamicTypeSize
    ) -> Set<PresentationDetent> {
        dynamicTypeSize.isAccessibilitySize ? [.large] : base
    }
}
