//
//  ShakeOnError.swift
//  TideWindow
//
//  E04-F01 AC2, and UX-4's "Error action: notification(.error) + errorShake".
//
//  `AppMotion.errorShake` is the CURVE (PRD: ±8pt / 0.40s). Nothing in the
//  project actually displaced anything by it — the token existed and no view
//  moved. This is the displacement.
//

import SwiftUI

private struct ShakeEffect: GeometryEffect {
    /// PRD §14: ±8pt.
    static let amplitude: CGFloat = 8
    static let shakes: CGFloat = 3

    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(
                translationX: Self.amplitude * sin(animatableData * .pi * Self.shakes),
                y: 0
            )
        )
    }
}

extension View {
    /// - Parameter token: increment to fire. A `Bool` cannot express "shake
    ///   again for the same failure", and a user who presses Save twice on the
    ///   same invalid field must see it react both times — otherwise the second
    ///   press looks like the app accepted it.
    func shakeOnError(token: Int, reduceMotion: Bool) -> some View {
        modifier(ShakeOnErrorModifier(token: token, reduceMotion: reduceMotion))
    }
}

private struct ShakeOnErrorModifier: ViewModifier {
    let token: Int
    let reduceMotion: Bool
    @State private var progress: CGFloat = 0

    func body(content: Content) -> some View {
        content
            // H-04. Reduce Motion means no displacement AT ALL, not a smaller
            // one: the error is already announced by copy and a haptic, so the
            // motion is the redundant channel and is the one to drop.
            .modifier(ShakeEffect(animatableData: reduceMotion ? 0 : progress))
            .onChange(of: token) { _, _ in
                guard reduceMotion == false else { return }
                progress = 0
                withAnimation(AppMotion.errorShake) { progress = 1 }
            }
    }
}
