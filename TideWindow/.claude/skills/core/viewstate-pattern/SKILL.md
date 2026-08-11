---
name: viewstate-pattern
description: >
  Generic ViewState<T> pattern for all async content screens. Use when building
  any screen that loads data asynchronously. Covers: skeleton loading, empty states,
  error states, retry logic, and optimistic updates. Activates whenever a screen
  needs to display data fetched from network, database, or any async source.
---

# ViewState<T> Pattern — iOS v4.3

## The Pattern

```swift
// Core/State/ViewState.swift
enum ViewState<T: Equatable>: Equatable {
    case idle       // Not started
    case loading    // Fetching
    case loaded(T)  // Success with data
    case empty      // Success but no data
    case error(AppError) // Failed
}
```

## ViewModel Template

```swift
@Observable @MainActor
final class [Feature]ViewModel {
    var state: ViewState<[DataModel]> = .idle
    private let repository: any [Feature]Repository
    private var loadTask: Task<Void, Never>?

    init(repository: any [Feature]Repository) {
        self.repository = repository
    }

    /// forceRefresh: true for pull-to-refresh (bypass loaded guard)
    func load(forceRefresh: Bool = false) async {
        // Guard covers: initial load, post-error retry, AND pull-to-refresh correctly
        guard forceRefresh || state == .idle || state == .empty else { return }
        state = .loading
        do {
            let items = try await repository.fetchAll()
            state = items.isEmpty ? .empty : .loaded(items)
        } catch {
            state = .error(AppError(from: error))
        }
    }

    func refresh() async { await load(forceRefresh: true) }
    func retry() async { state = .idle; await load() }

    // Optimistic update (instant UI, rollback on failure)
    func optimisticallyAdd(_ item: [DataModel]) {
        guard case .loaded(var items) = state else { return }
        items.insert(item, at: 0)
        state = .loaded(items)
    }
}
```

## View Template — Switch on ViewState

```swift
struct [Feature]View: View {
    // ✅ Use @Environment — never AppDependencies.shared in a View
    @Environment(AppDependencies.self) private var deps
    @State private var viewModel: [Feature]ViewModel?
    @State private var loadTask: Task<Void, Never>?

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel: viewModel)
            } else {
                [Feature]SkeletonView()
            }
        }
        .task {
            viewModel = [Feature]ViewModel(repository: deps.[feature]Repository)
            await viewModel?.load()
        }
        .navigationTitle(String(localized: "[feature].title"))
    }

    @ViewBuilder
    private func content(viewModel: [Feature]ViewModel) -> some View {
        switch viewModel.state {
        case .idle:
            Color.clear

        case .loading:
            [Feature]SkeletonView() // Shape matches real content layout

        case .loaded(let items):
            [Feature]ContentView(items: items, viewModel: viewModel)
                .transition(.opacity.animation(AppMotion.screenEnter))
                .refreshable { await viewModel.refresh() }

        case .empty:
            EmptyStateView(
                symbol: "tray",
                headline: String(localized: "[feature].empty.headline"),
                body: String(localized: "[feature].empty.body"),
                ctaTitle: String(localized: "[feature].empty.cta"),
                ctaAction: { /* navigate to create */ }
            )

        case .error(let error):
            ErrorStateView(error: error, retryAction: {
                loadTask?.cancel()
                loadTask = Task { await viewModel.retry() }
            })
        }
    }
}
```

## Skeleton Layout (must match real content)

```swift
// Bad: generic spinner
case .loading: ProgressView() // ❌

// Good: skeleton matching real layout
struct [Feature]SkeletonView: View {
    var body: some View {
        LazyVStack(spacing: 12) {
            ForEach(0..<6, id: \.self) { _ in
                HStack(spacing: 12) {
                    SkeletonView(cornerRadius: 20).frame(width: 40, height: 40) // Avatar
                    VStack(alignment: .leading, spacing: 6) {
                        SkeletonView().frame(width: 120, height: 14) // Name
                        SkeletonView().frame(width: 200, height: 12) // Subtitle
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
```

## ErrorStateView

```swift
struct ErrorStateView: View {
    let error: AppError
    let retryAction: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 48)).foregroundStyle(.secondary)
            Text(error.errorDescription ?? "Something went wrong")
                .font(.title3.bold()).multilineTextAlignment(.center)
            if let recovery = error.recoverySuggestion {
                Text(recovery).font(.body).foregroundStyle(.secondary)
            }
            if error.isRetryable {
                Button("Try Again", action: retryAction)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 40)
            }
        }
        .padding(32)
    }
}
```

## Testing Pattern

```swift
@Test("loads items successfully")
func testLoadSuccess() async throws {
    let mock = MockItemRepository()
    mock.stubbedItems = [Item.fixture()]
    let vm = ItemViewModel(repository: mock)
    
    await vm.load()
    
    guard case .loaded(let items) = vm.state else {
        Issue.record("Expected .loaded state"); return
    }
    #expect(items.count == 1)
}

@Test("shows empty when no items")
func testLoadEmpty() async throws {
    let mock = MockItemRepository()
    mock.stubbedItems = []
    let vm = ItemViewModel(repository: mock)
    
    await vm.load()
    #expect(vm.state == .empty)
}

@Test("shows error on network failure")
func testLoadError() async throws {
    let mock = MockItemRepository()
    mock.stubbedError = .networkUnavailable
    let vm = ItemViewModel(repository: mock)
    
    await vm.load()
    #expect(vm.state == .error(.networkUnavailable))
}
```

## Quick Reference

| State | UI | Trigger |
|-------|-----|---------|
| `.idle` | Clear (triggers load via onAppear) | Initial |
| `.loading` | SkeletonView (shimmer) | fetch started |
| `.loaded(data)` | Content with stagger animation | fetch success + data |
| `.empty` | EmptyStateView (illustration + CTA) | fetch success + empty |
| `.error(err)` | ErrorStateView (message + retry) | fetch threw AppError |

## Gotchas (v24.14)

- Collapsing `.empty` into `.loaded([])` instead of keeping them as distinct
  cases — the `architecture.md` Post-Feature checklist explicitly checks for
  a real empty state (SF symbol + headline + CTA), and `.loaded([])` silently
  renders nothing instead of that, so it passes compilation but fails the
  actual UX gate.
- Forgetting the `.error` case needs a retry action wired to the *same* load
  call the `.idle`→`.loading` transition uses — a common mistake is writing a
  new, slightly different retry function instead of reusing it, which then
  drifts out of sync when the original load logic changes.
- `@Environment(\.accessibilityReduceMotion)` is checked in the Post-Feature
  checklist for every stagger/skeleton animation this pattern produces —
  easy to forget since the happy-path animation looks fine without it; the
  gate exists because it doesn't look fine for the people it's for.
