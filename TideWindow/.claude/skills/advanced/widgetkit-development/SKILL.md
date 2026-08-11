---
name: widgetkit-development
description: >
  WidgetKit and Live Activities expert for iOS. Use when building Home Screen widgets,
  Lock Screen widgets, StandBy widgets, or Dynamic Island Live Activities. Covers
  widget families (small/medium/large/extraLarge/accessory*), TimelineProvider,
  AppIntent for interactive widgets (iOS 17+), Live Activities with ActivityKit,
  and widget data refresh strategies.
---

# WidgetKit Development — iOS 17+ / Swift 6.2

## Core Architecture

```swift
// Widget Entry Point
@main
struct MyWidget: Widget {
    let kind = "MyWidget"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: MyWidgetIntent.self,
            provider: MyTimelineProvider()
        ) { entry in
            MyWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("My Widget")
        .description("Shows your latest data.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                           .accessoryCircular, .accessoryRectangular])
    }
}
```

## TimelineProvider — Correct Pattern

```swift
struct MyTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> MyEntry {
        MyEntry(date: .now, data: .placeholder)
    }

    func snapshot(for config: MyWidgetIntent, in context: Context) async -> MyEntry {
        // Fast — return cached or sample data
        let data = await DataService.shared.fetchLatest()
        return MyEntry(date: .now, data: data ?? .placeholder)
    }

    func timeline(for config: MyWidgetIntent, in context: Context) async -> Timeline<MyEntry> {
        let data = await DataService.shared.fetchAll()
        let entries = data.map { MyEntry(date: $0.date, data: $0) }
        // Refresh policy: atEnd = after last entry, after(.now + 1h) = fixed interval
        return Timeline(entries: entries, policy: .atEnd)
    }
}
```

## Interactive Widgets (iOS 17+) — AppIntent

```swift
struct ToggleItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Item"
    
    @Parameter(title: "Item ID") var itemID: String
    
    func perform() async throws -> some IntentResult {
        await DataStore.shared.toggle(id: itemID)
        return .result()
    }
}

// In widget view:
Button(intent: ToggleItemIntent(itemID: item.id)) {
    Image(systemName: item.isComplete ? "checkmark.circle.fill" : "circle")
}
```

## Live Activities — ActivityKit

```swift
// 1. Define Attributes
struct DeliveryAttributes: ActivityAttributes {
    public typealias ContentState = DeliveryStatus
    var orderID: String  // Static data
    
    struct DeliveryStatus: Codable, Hashable {
        var status: String      // Dynamic data
        var eta: Date
        var driverName: String
    }
}

// 2. Start Activity
let attributes = DeliveryAttributes(orderID: "ORD-123")
let state = DeliveryAttributes.DeliveryStatus(
    status: "Out for delivery",
    eta: .now.addingTimeInterval(1800),
    driverName: "Alex"
)
let activity = try Activity.request(
    attributes: attributes,
    content: .init(state: state, staleDate: .now.addingTimeInterval(3600))
)

// 3. Update
await activity.update(.init(state: newState, staleDate: nil))

// 4. End
await activity.end(.init(state: finalState), dismissalPolicy: .after(.now.addingTimeInterval(300)))
```

## Dynamic Island — Compact + Expanded + Minimal

```swift
.supplementalActivityFamilies([.small])  // Lock Screen
// In ActivityConfiguration:
dynamicIsland: { context in
    DynamicIsland {
        // Expanded region
        DynamicIslandExpandedRegion(.leading) { LeadingView(context: context) }
        DynamicIslandExpandedRegion(.trailing) { TrailingView(context: context) }
        DynamicIslandExpandedRegion(.bottom) { BottomView(context: context) }
    } compactLeading: {
        Image(systemName: "car.fill").foregroundStyle(.blue)
    } compactTrailing: {
        Text(context.state.eta, style: .timer).frame(width: 40)
    } minimal: {
        Image(systemName: "car.fill")
    }
}
```

## Forbidden Patterns

```swift
// ❌ NEVER in widget views:
URLSession.shared.dataTask(...)  // Widgets can't do async network in views
UserDefaults.standard            // Use App Group container
@State var count = 0             // Widgets are stateless — use TimelineEntry

// ✅ CORRECT:
UserDefaults(suiteName: "group.com.company.app")  // App Group
AppStorage("key", store: UserDefaults(suiteName: "group.com.company.app"))
```

## Data Sharing between App & Widget

```swift
// App Group container — MANDATORY for sharing
let groupDefaults = UserDefaults(suiteName: "group.com.company.appname")!
groupDefaults.set(data, forKey: "widgetData")

// Widget reads same container
// Force widget refresh from main app:
WidgetCenter.shared.reloadTimelines(ofKind: "MyWidget")
WidgetCenter.shared.reloadAllTimelines()  // Use sparingly — battery impact
```

## Widget Checklist
```
□ All widget families render correctly (test each in simulator)
□ Placeholder is instantaneous (no async calls)
□ Snapshot is fast (< 200ms — system requires it)
□ Deep link set on widget tap: .widgetURL(URL(string: "myapp://widget")!)
□ Timeline refresh policy is appropriate (not too frequent — battery)
□ App Group entitlement added to both App and Widget Extension targets
□ Privacy sensitive data hidden in locked screen state
□ containerBackground used (required iOS 17+)
□ Interactive widgets tested with AppIntent (iOS 17+)
□ Live Activity: staleDate set (system auto-ends stale activities)
```
