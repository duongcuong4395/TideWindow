---
name: visionos-spatial
description: >
  visionOS and Apple Vision Pro development. Use when building spatial computing
  apps, 3D content, immersive experiences, or adapting existing iOS apps to 
  visionOS. Covers RealityKit, RealityView, WindowGroup, ImmersiveSpace,
  spatial audio, hand tracking, and eye input.
---

# visionOS Spatial Computing — Expert Guide

## App Style Decision Matrix

| Experience | visionOS style | API |
|---|---|---|
| Productivity/content | Windowed (default) | WindowGroup |
| AR overlay on passthrough | Mixed immersion | ImmersiveSpace(.mixed) |
| Full 3D environment | Full immersion | ImmersiveSpace(.full) |
| Spatial media player | Progressive immersion | ImmersiveSpace + PhaseAnimator |
| Existing iPad app | Compatible mode | Zero changes needed (automatic) |

## Core Spatial App Structure

```swift
@main
struct MySpatialApp: App {
    @State private var immersionStyle: ImmersionStyle = .mixed

    var body: some Scene {
        // Main window — always present
        WindowGroup {
            ContentView()
        }
        .windowStyle(.plain)             // or .volumetric for 3D window
        .windowResizability(.contentSize)
        .defaultSize(width: 800, height: 600)

        // Immersive space — user opens voluntarily
        ImmersiveSpace(id: "MainSpace") {
            ImmersiveContentView()
        }
        .immersionStyle(selection: $immersionStyle, in: .mixed, .progressive, .full)
    }
}

struct ContentView: View {
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace

    var body: some View {
        Button("Enter 3D World") {
            Task { await openImmersiveSpace(id: "MainSpace") }
        }
    }
}
```

## RealityView (3D Content)
```swift
import RealityKit
import SwiftUI

struct SpatialObjectView: View {
    @State private var rootEntity = Entity()

    var body: some View {
        RealityView { content, attachments in
            // Load 3D model
            if let model = try? await ModelEntity(named: "MyModel", in: .main) {
                model.generateCollisionShapes(recursive: true)
                model.components[InputTargetComponent.self] = InputTargetComponent()
                rootEntity.addChild(model)
                content.add(rootEntity)
            }

            // Add SwiftUI attachment as spatial panel
            if let panel = attachments.entity(for: "info-panel") {
                panel.position = [0, 0.3, -0.5]  // 0.5m in front, 0.3m up
                content.add(panel)
            }
        } attachments: {
            Attachment(id: "info-panel") {
                InfoPanelView()
                    .padding()
                    .glassBackgroundEffect()
            }
        }
        .gesture(
            TapGesture()
                .targetedToAnyEntity()
                .onEnded { value in
                    handleTap(on: value.entity)
                }
        )
    }

    private func handleTap(on entity: Entity) {
        // Animate on tap
        var transform = entity.transform
        transform.scale = [1.1, 1.1, 1.1]
        entity.move(to: transform, relativeTo: entity.parent,
                    duration: 0.2, timingFunction: .easeInOut)
    }
}
```

## Hand Tracking & Gestures
```swift
// Standard gestures work automatically via system
// For custom hand tracking:
import ARKit

struct HandTrackingView: View {
    let session = ARKitSession()
    let handTracking = HandTrackingProvider()

    var body: some View {
        RealityView { content in
            // Setup
        }
        .task {
            guard HandTrackingProvider.isSupported else { return }
            try? await session.run([handTracking])
            for await update in handTracking.anchorUpdates {
                let hand = update.anchor
                // Access joint positions
                if let wrist = hand.skeleton.joint(named: .wrist) {
                    let wristPos = hand.originFromAnchorTransform * wrist.rootTransform
                    // Use wrist position
                }
            }
        }
    }
}

// Spatial tap (eye + hand convergence — standard interaction)
.gesture(
    SpatialTapGesture()
        .targetedToAnyEntity()
        .onEnded { value in
            // value.location3D = tap location in scene
        }
)
```

## Glass Background Effect (visionOS Design Language)
```swift
// Apply to SwiftUI views for visionOS look
View()
    .glassBackgroundEffect()                         // Standard glass
    .glassBackgroundEffect(in: .rect(cornerRadius: 20))  // Shaped glass

// Ornaments — UI attached to window edges
struct ContentView: View {
    var body: some View {
        MainContent()
            .ornament(attachmentAnchor: .scene(.bottom)) {
                ToolbarOrnament()
                    .glassBackgroundEffect()
            }
    }
}
```

## Spatial Audio
```swift
// Add spatial audio to RealityKit entity
let audioSource = SpatialAudioComponent()
entity.components[SpatialAudioComponent.self] = audioSource

// Play from entity's position
let audioResource = try await AudioFileResource(named: "sound.wav", in: .main)
entity.playAudio(audioResource)
```

## visionOS Design Rules
```swift
// ❌ FORBIDDEN in visionOS:
UIScreen.main                     // No screens in spatial computing
UIApplication.shared.windows      // Use SwiftUI scene APIs
Hard-coded frame sizes            // Use containerRelativeFrame()
White backgrounds on panels       // Use .glassBackgroundEffect()
Opaque full-screen covers         // Respect passthrough transparency

// ✅ REQUIRED:
.glassBackgroundEffect()          // On all floating panels
.hoverEffect()                    // On all interactive elements
containerRelativeFrame()          // For responsive sizing
.ornament()                       // For toolbar/controls

// Minimum tap target: 60×60pt (larger than iOS 44pt)
// Font size: minimum 17pt (text at ~2m viewing distance)
```

## iOS → visionOS Compatibility
```swift
// Detect platform in shared code
#if os(visionOS)
    // Spatial-specific code
    .glassBackgroundEffect()
#elseif os(iOS)
    // iOS fallback
    .background(.regularMaterial)
#endif

// SwiftUI views largely work unchanged
// Exceptions: UIKit-specific APIs, camera, GPS (not available on Vision Pro)
```

## visionOS Checklist
```
□ Hover effects on all interactive elements
□ Glass backgrounds on floating panels (no opaque backgrounds)
□ Comfortable viewing distance: content at 1–2m equivalent
□ Eye tracking tested: tap targets ≥ 60pt
□ ImmersiveSpace has clear entry/exit affordances
□ Spatial audio positioned correctly relative to content
□ Works in shared space (beside other apps) without conflicts
□ Compatible mode tested (if targeting iPad app compatibility)
□ Hand tracking falls back gracefully if unavailable
□ Privacy: camera/microphone usage strings clear about spatial use
```
