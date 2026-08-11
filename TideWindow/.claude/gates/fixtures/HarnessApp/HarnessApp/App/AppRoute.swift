import Foundation

/// Every screen this fixture can be addressed at from outside the process.
///
/// The raw values are the contract `scripts/ui-visual-capture.sh` passes to
/// `xcrun simctl launch <udid> <bundle-id> -screen <rawValue>`. They are also
/// the names the UI test target uses, so a screen renamed here breaks both
/// callers at compile time rather than silently at capture time.
enum AppRoute: String, CaseIterable {
    /// Passes every audit type. The control.
    case clean = "CleanScreen"
    /// Icon-only control with no accessible description.
    case unlabelledIcon = "UnlabelledIconScreen"
    /// Text/background pair at roughly 3.9:1 — below WCAG AA 4.5:1.
    case lowContrast = "LowContrastScreen"
    /// 30pt interactive target — below the 44pt minimum.
    case smallTarget = "SmallTargetScreen"
    /// Hardcoded point size that cannot scale with Dynamic Type.
    case fixedFont = "FixedFontScreen"
    /// Passes every other gate and is still the screen every generator emits.
    case defaults = "DefaultsScreen"
}

#if DEBUG
extension AppRoute {
    /// Set by `scripts/ui-visual-capture.sh` so a gate can address one screen
    /// from outside the process. Release builds ignore it entirely.
    ///
    /// Returns `.none` when no `-screen` argument was passed at all, and
    /// `.some(nil)` when one was passed but did not name a known route — the
    /// caller must distinguish those, because falling through to the default
    /// screen on a bad route is indistinguishable from success to every gate
    /// downstream (PHASE_3 TASK_3.3).
    static func launchArgument() -> (requested: String, route: AppRoute?)? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "-screen"), index + 1 < args.count else {
            return nil
        }
        let requested = args[index + 1]
        return (requested, AppRoute(rawValue: requested))
    }
}
#endif
