---
name: widgetkit-live-activities
description: >
  WidgetKit and Live Activities development for iOS 16+/17+. Use when building
  Home Screen widgets, Lock Screen widgets, Live Activities, Dynamic Island 
  interactions, or StandBy mode widgets. Covers AppIntents integration, 
  Timeline providers, widget configuration, and ActivityKit.
---

# WidgetKit & Live Activities — iOS 17+ Expert Guide

## Widget Types — Decision Matrix

| Use case | Widget type | API |
|---|---|---|
| Static data (quote, tip) | StaticConfiguration | TimelineProvider |
| User-configured widget | AppIntentConfiguration | AppIntent |
| Real-time updating | Live Activity | ActivityKit + AppIntent |
| Dynamic Island compact | Live Activity | `.compactLeading/.compactTrailing` |
| Lock Screen | Accessory family | `.accessoryCircular/.accessoryRectangular` |
| StandBy mode | `.systemSmall` + tinted | `.widgetAccentable()` |

## Core Architecture

### TimelineProvider (Static)
```swift
struct [Name]Provider: TimelineProvider {
    func placeholder(in context: Context) -> [Name]Entry {
        [Name]Entry(date: .now, data: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping ([Name]Entry) -> Void) {
        // Return fast — shown immediately in gallery
        completion([Name]Entry(date: .now, data: .preview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<[Name]Entry>) -> Void) {
        // Fetch real data
        Task {
            let data = await fetchData()
            let entry = [Name]Entry(date: .now, data: data)
            // Refresh every hour: .atEnd reloads after last entry
            let timeline = Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(3600)))
            completion(timeline)
        }
    }
}
```

### AppIntentConfiguration (User-Configurable)
```swift
struct [Name]Widget: Widget {
    let kind: String = "[Name]Widget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: [Name]ConfigIntent.self,
            provider: [Name]IntentProvider()
        ) { entry in
            [Name]WidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Widget Name")
        .description("What this widget shows.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular])
    }
}
```

### Live Activity (Real-Time)
```swift
// 1. Define Attributes
struct DeliveryAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
        var eta: Date
        var driverName: String
    }
    var orderId: String  // Static — set on start, never changes
}

// 2. Start Activity
func startDeliveryTracking(orderId: String) async throws {
    let attributes = DeliveryAttributes(orderId: orderId)
    let state = DeliveryAttributes.ContentState(
        status: "Preparing",
        eta: .now.addingTimeInterval(1800),
        driverName: "Unknown"
    )
    let content = ActivityContent(state: state, staleDate: .now.addingTimeInterval(3600))
    let activity = try Activity.request(
        attributes: attributes,
        content: content,
        pushType: .token  // For server-side updates
    )
    print("Started activity: \(activity.id)")
}

// 3. Update Activity
func updateDelivery(_ activity: Activity<DeliveryAttributes>, newStatus: String) async {
    let newState = DeliveryAttributes.ContentState(
        status: newStatus,
        eta: .now.addingTimeInterval(900),
        driverName: "Alex"
    )
    await activity.update(ActivityContent(state: newState, staleDate: nil))
}

// 4. End Activity
func endDelivery(_ activity: Activity<DeliveryAttributes>) async {
    await activity.end(nil, dismissalPolicy: .after(.now.addingTimeInterval(300)))
}
```

## Dynamic Island Layout
```swift
// In Live Activity widget:
.dynamicIsland { context in
    DynamicIsland {
        // Expanded (tapped)
        DynamicIslandExpandedRegion(.leading) { Text(context.state.status) }
        DynamicIslandExpandedRegion(.trailing) { Text(context.state.driverName) }
        DynamicIslandExpandedRegion(.bottom) {
            ProgressView(timerInterval: .now...context.state.eta)
        }
    } compactLeading: {
        Image(systemName: "car.fill")
    } compactTrailing: {
        Text(context.state.eta, style: .timer)
    } minimal: {
        Image(systemName: "car.fill")
    }
}
```

## Widget Entry View Best Practices
```swift
struct [Name]WidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        switch family {
        case .systemSmall:   SmallView(entry: entry)
        case .systemMedium:  MediumView(entry: entry)
        case .systemLarge:   LargeView(entry: entry)
        case .accessoryCircular: AccessoryCircularView(entry: entry)
        default: SmallView(entry: entry)
        }
    }
}
```

## Forbidden Patterns in Widgets
```swift
// ❌ No async loading in View body — data must be in Entry
// ❌ No UserDefaults.standard — use App Groups
// ❌ No URLSession in getSnapshot — must return immediately
// ❌ No @State — widgets are stateless views
// ❌ No NavigationStack — use Link(destination:) for deep links

// ✅ Shared data via App Groups
let defaults = UserDefaults(suiteName: "group.com.company.app")!

// ✅ Deep links from widget
Link(destination: URL(string: "myapp://detail/\(entry.id)")!) {
    ContentView()
}
```

## Info.plist Requirements
```xml
<!-- Main app target -->
<key>NSSupportsLiveActivities</key><true/>
<key>NSSupportsLiveActivitiesFrequentUpdates</key><true/>

<!-- Widget Extension target -->
<!-- Ensure App Group entitlement matches main app -->
```

## Testing Checklist
```
□ Widget previews work in all supported families
□ Placeholder renders without real data
□ Timeline refreshes at correct intervals (check battery impact)
□ Live Activity appears on Lock Screen + Dynamic Island + StandBy
□ App Group data sharing works between app and widget extension
□ Deep links from widget open correct app screen
□ Widget gracefully handles empty/error data states
□ Accessibility: widget content readable by VoiceOver
□ Dark mode + tinted mode correct in all families
```
