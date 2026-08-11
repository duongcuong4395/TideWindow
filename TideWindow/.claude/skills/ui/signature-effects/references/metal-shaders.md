# Metal shader effects in SwiftUI — the three signatures

Loaded on demand by the `signature-effects` skill. Everything here is iOS 17+.

## Where the code lives

A `.metal` file in the app target (Xcode compiles it into a default library;
`ShaderLibrary` finds it with no registration). Every entry point needs
`[[ stitchable ]]` and the SwiftUI Metal header.

```metal
// SignatureShaders.metal
#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;
```

If `ShaderLibrary.myShader` compiles but does nothing, the usual causes are: the
`.metal` file is not in the target's Compile Sources, the `[[stitchable]]`
attribute is missing, or the Swift-side name does not match the C++ symbol.
Shader errors surface at **runtime**, not at build time — `ShaderLibrary` is
resolved dynamically, so a typo in the name is a silent no-op, not a compile error.

## 1. colorEffect — recolour a pixel

```metal
[[ stitchable ]] half4 weekCloseSheen(float2 pos, half4 color, float phase) {
    float band = fract(pos.x * 0.0025 - phase);
    float glow = smoothstep(0.46, 0.5, band) * smoothstep(0.54, 0.5, band);
    return half4(color.rgb + half3(glow * 0.35), color.a);
}
```

```swift
.colorEffect(ShaderLibrary.weekCloseSheen(.float(phase)))
```

The first two parameters are supplied by SwiftUI; extra ones come from the Swift
call in order. `pos` is in **user-space points of the view**, not UV [0,1] — if a
shader looks right on one device and wrong on another, this is usually why.
Normalise against a size you pass in (`.float2(size)`) when you need 0–1.

`color` is premultiplied. Multiply RGB *and* A when fading, or you get fringing.

## 2. distortionEffect — move the sample point

```metal
[[ stitchable ]] float2 ripple(float2 pos, float time, float2 center) {
    float2 d = pos - center;
    float r = length(d);
    float wave = sin(r * 0.08 - time * 6.0) * 6.0 * exp(-r * 0.006);
    return pos + normalize(d + 1e-6) * wave;
}
```

```swift
.distortionEffect(ShaderLibrary.ripple(.float(time), .float2(center)),
                  maxSampleOffset: CGSize(width: 12, height: 12))
```

Returns the position to sample **from**. `maxSampleOffset` must cover the largest
displacement the function can produce (here 6pt, declared 12 for headroom) —
under-declaring clips silently at the edges. `normalize` of a zero vector is NaN;
the `1e-6` is not decoration.

## 3. layerEffect — read the whole layer

The only one that can sample neighbours, so the only one that can blur, glow,
smear or shatter.

```metal
[[ stitchable ]] half4 bloom(float2 pos, SwiftUI::Layer layer, float amount) {
    half4 acc = layer.sample(pos);
    for (int i = 1; i <= 6; ++i) {
        float o = float(i) * amount;
        acc += layer.sample(pos + float2( o, 0)) * 0.5h;
        acc += layer.sample(pos + float2(-o, 0)) * 0.5h;
        acc += layer.sample(pos + float2(0,  o)) * 0.5h;
        acc += layer.sample(pos + float2(0, -o)) * 0.5h;
    }
    return acc / 13.0h;
}
```

```swift
.layerEffect(ShaderLibrary.bloom(.float(4)), maxSampleOffset: CGSize(width: 24, height: 24))
```

Cost is samples × pixels. 24 samples over a full screen at 120Hz is a real
budget; over a 44pt badge it is free. Scope the effect to the smallest view that
carries the moment.

## Driving animation

Shaders are pure functions of their inputs. Nothing moves unless an input moves.

```swift
TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: reduceMotion)) { ctx in
    Rectangle()
        .colorEffect(ShaderLibrary.weekCloseSheen(
            .float(ctx.date.timeIntervalSince1970.truncatingRemainder(dividingBy: 3))))
}
```

`paused:` on `TimelineView` is the cleanest H-04 compliance for a continuous
shader — one parameter, and the effect freezes on a valid frame rather than
disappearing. For a one-shot, drive the parameter from a `keyframeAnimator`
track instead and skip `TimelineView` entirely.

## Enabling conditionally

All three take `isEnabled:`, which is better than an `if` in the view body —
it keeps view identity stable, so no transition is triggered when it flips.

```swift
.colorEffect(ShaderLibrary.weekCloseSheen(.float(phase)),
             isEnabled: !reduceMotion && !reduceTransparency)
```

## Argument types

`.float`, `.float2`, `.float3`, `.float4`, `.color`, `.image`, `.boundingRect`,
`.floatArray`, `.data`. `.color` arrives as `half4` premultiplied in the shader's
working colour space; `.boundingRect` as `float4` and takes no Swift argument.

## Checklist before calling it done

- [ ] Renders on a booted simulator, not just in Preview (Previews often blank)
- [ ] `maxSampleOffset` ≥ the true maximum displacement
- [ ] `isEnabled:` wired to `accessibilityReduceMotion` / `ReduceTransparency`
- [ ] Effect layer is `.accessibilityHidden(true)`; content underneath still reads
- [ ] Constants tagged `// DESIGN: signature — <reason>` for FW-11
- [ ] Instruments shows no dropped frames if it renders during scroll
