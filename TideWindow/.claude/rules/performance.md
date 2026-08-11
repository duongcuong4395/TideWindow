---
paths:
  - "**/Views/**/*.swift"
  - "**/*View.swift"
  - "**/*Screen.swift"
  - "**/ViewModels/**/*.swift"
  - "**/*ViewModel.swift"
---
# Performance Rules

> Apply during development (Phase 4) and audit (Phase 7). Read `.claude/skills/quality/perf-security-audit/SKILL.md` for full audit protocol.

---

## View Body Rules

```swift
// ✅ Body must be < 150 lines
// ✅ No heavy computation inside body — extract to ViewModel or computed property with caching
// ✅ Extract named subviews aggressively

// ❌ FORBIDDEN
var body: some View {
    let result = items.filter { /* expensive */ }.sorted { /* expensive */ }
    // ...
}

// ✅ CORRECT
var body: some View {
    content  // extracted to named subview
}
private var content: some View { /* ... */ }
```

---

## Memory Management

```swift
// ✅ Weak self in ALL async closures inside classes
Task { [weak self] in
    guard let self else { return }
    await self.load()
}

// ✅ Bounded NSCache — ALWAYS set both limits
let imageCache: NSCache<NSString, UIImage> = {
    let c = NSCache<NSString, UIImage>()
    c.countLimit = 100
    c.totalCostLimit = 50 * 1024 * 1024  // 50MB
    return c
}()

// ✅ Image downsampling before display
func downsample(at url: URL, to size: CGSize) -> UIImage? {
    let opts: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceShouldCacheImmediately: true,
        kCGImageSourceThumbnailMaxPixelSize: max(size.width, size.height) * UIScreen.main.scale
    ]
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
    else { return nil }
    return UIImage(cgImage: img)
}
```

---

## Task Lifecycle

```swift
// ✅ MANDATORY — cancel tasks when view disappears
@State private var loadTask: Task<Void, Never>?

.onAppear  { loadTask = Task { await viewModel.load() } }
.onDisappear { loadTask?.cancel() }

// ✅ MANDATORY — cancel SkeletonView animation on disappear
.onDisappear { isAnimating = false; phase = 0 }
```

---

## Battery & Background

```swift
// ✅ BGTaskScheduler for background work — never always-on polling
// ✅ Cancel on background entry
NotificationCenter.default.addObserver(
    forName: UIApplication.didEnterBackgroundNotification,
    object: nil, queue: .main) { _ in
        loadTask?.cancel()
        animationTask?.cancel()
}

// ✅ Thermal state — throttle work on high thermal state
if ProcessInfo.processInfo.thermalState == .critical {
    // suspend non-essential operations
}

// ✅ Memory warning — purge caches
NotificationCenter.default.addObserver(
    forName: UIApplication.didReceiveMemoryWarningNotification,
    object: nil, queue: .main) { _ in
        imageCache.removeAllObjects()
}
```

---

## Network

```swift
// ✅ Batch requests — deduplicate in-flight requests
// ✅ URLSession.ephemeral for authenticated endpoints
// ✅ Cache policy: .returnCacheDataElseLoad for non-sensitive public data
// ❌ No URLSession.shared for API calls
```

---

## Performance Audit (Phase 7.1)

Run Instruments before marking Phase 7 complete:

| Instrument | Target |
|-----------|--------|
| Time Profiler | < 16ms main thread | 
| Allocations | No steady growth (leak) |
| Leaks | 0 leaks |
| Energy Log | No excessive wakeups |
| Core Animation | 60fps scrolling |

See `.claude/skills/ui/swiftui-performance-audit/SKILL.md` for full Instruments workflow.
