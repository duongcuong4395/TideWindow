import SwiftUI

/// PLANTED DEFECT — FW-18's static half. **Nothing else can see this screen.**
///
/// Every control here is labelled, every target is 44pt, every colour is a
/// token or a system semantic, and no font size or hex is hardcoded. It passes
/// FW-4, FW-6, FW-11 and FW-12 cleanly.
///
/// It is also the screen every SwiftUI generator emits: system-blue accent,
/// stock prominent button, default drop shadow, `sparkles` for the hero action,
/// a purple-to-blue gradient, material as wallpaper, bare `.padding()` and
/// stacks with no declared spacing.
///
///   FW-11  you made a number up       → hardcoding
///   FW-18  you accepted every default → defaulting
///
/// That distinction is the reason `--section tells` exists. A screen can be
/// correct, accessible and fully tokenised, and still be nobody's decision.
///
/// Deliberately NOT sanctioned with `// DESIGN:` tags — the whole point is that
/// these lines are findings.
struct DefaultsScreen: View {
    @State private var isOn = false

    var body: some View {
        VStack {
            Text("Defaults Screen")
                .font(.largeTitle.bold())

            Text("Tokenised, and chosen by nobody.")
                .font(.body)
                .foregroundStyle(HarnessPalette.adaptiveText)

            Button {
                isOn.toggle()
            } label: {
                Label("Do the thing", systemImage: "sparkles")
                    .frame(minWidth: HarnessMetrics.minimumTapTarget,
                           minHeight: HarnessMetrics.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .accessibilityLabel("Do the thing")

            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .frame(height: 88)
                .shadow(radius: 10)
                .overlay {
                    Text(isOn ? "On" : "Off")
                        .font(.headline)
                }

            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [.purple, .blue],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .frame(height: 88)
                .shadow(radius: 10)

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(HarnessPalette.adaptiveBackground)
        .accessibilityIdentifier("DefaultsScreen")
    }
}
