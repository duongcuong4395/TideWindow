---
name: protocol-first
description: >
  Protocol-Oriented Programming (POP) architecture patterns for iOS. Use when
  designing services, repositories, use cases, or any injectable dependency.
  Activates for: creating new service layers, setting up dependency injection,
  writing testable ViewModels, designing reusable components with generics,
  or any task that involves protocols, enums for type-safety, or generic Swift.
---

# Protocol-First Architecture — iOS v4.3

## Core Principle
Define the contract (protocol) before the implementation.
Every dependency injected via protocol → testable, swappable, extensible.

## Layer Rules

### Domain Layer — Protocols ONLY
```swift
// ✅ Domain/Repositories/UserRepository.swift
// Only protocols here — zero framework imports
protocol UserRepository {
    func fetchUser(id: UUID) async throws -> User
    func saveUser(_ user: User) async throws
    func deleteUser(id: UUID) async throws
    func fetchAll() async throws -> [User]
}
```

### Data Layer — Implementations + Mocks (always together)
```swift
// ✅ Data/Repositories/UserRepositoryImpl.swift
final class UserRepositoryImpl: UserRepository {
    private let modelContext: ModelContext
    init(modelContext: ModelContext) { self.modelContext = modelContext }
    
    func fetchUser(id: UUID) async throws -> User {
        let descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.id == id })
        guard let user = try modelContext.fetch(descriptor).first
        else { throw AppError.notFound }
        return user
    }
    func saveUser(_ user: User) async throws { modelContext.insert(user) }
    func deleteUser(id: UUID) async throws {
        let user = try await fetchUser(id: id)
        modelContext.delete(user)
    }
    func fetchAll() async throws -> [User] {
        try modelContext.fetch(FetchDescriptor<User>())
    }
}

// ✅ Data/Repositories/MockUserRepository.swift — ALWAYS alongside impl
final class MockUserRepository: UserRepository {
    var stubbedUsers: [User] = []
    var stubbedError: AppError?
    var saveCallCount = 0
    var deleteCallCount = 0
    
    func fetchUser(id: UUID) async throws -> User {
        if let error = stubbedError { throw error }
        guard let user = stubbedUsers.first(where: { $0.id == id })
        else { throw AppError.notFound }
        return user
    }
    func saveUser(_ user: User) async throws {
        if let error = stubbedError { throw error }
        saveCallCount += 1
    }
    func deleteUser(id: UUID) async throws {
        if let error = stubbedError { throw error }
        deleteCallCount += 1
    }
    func fetchAll() async throws -> [User] {
        if let error = stubbedError { throw error }
        return stubbedUsers
    }
}
```

### Dependency Injection
```swift
// ✅ App/AppDependencies.swift
@Observable @MainActor
final class AppDependencies {
    static let shared = AppDependencies()
    
    private let modelContext: ModelContext
    
    // Repositories — injected as protocols
    lazy var userRepository: any UserRepository = UserRepositoryImpl(modelContext: modelContext)
    lazy var postRepository: any PostRepository = PostRepositoryImpl(modelContext: modelContext)
    
    // Override in tests:
    // AppDependencies.shared.userRepository = MockUserRepository()
    
    private init() {
        let container = try! ModelContainer(for: User.self, Post.self)
        modelContext = container.mainContext
    }
}
```

## Generic ViewState<T>

```swift
// ✅ Core/State/ViewState.swift
enum ViewState<T: Equatable>: Equatable {
    case idle
    case loading
    case loaded(T)
    case empty
    case error(AppError)
}

// Usage — covers EVERY async content screen:
@Observable @MainActor
final class UserListViewModel {
    var state: ViewState<[User]> = .idle
    private let repository: any UserRepository
    
    init(repository: any UserRepository = AppDependencies.shared.userRepository) {
        self.repository = repository
    }
    
    func load() async {
        state = .loading
        do {
            let users = try await repository.fetchAll()
            state = users.isEmpty ? .empty : .loaded(users)
        } catch {
            state = .error(AppError(from: error))
        }
    }
    
    func refresh() async { await load() }
}
```

## Typed Navigation — AppRoute

```swift
// ✅ App/AppRouter.swift
enum AppRoute: Hashable {
    case home
    case userDetail(userId: UUID)
    case createUser
    case settings
    case onboarding(step: OnboardingStep)
    // Add ALL destinations — no string navigation anywhere
}

@Observable @MainActor
final class AppRouter {
    var path: [AppRoute] = []
    
    func push(_ route: AppRoute) { path.append(route) }
    func pop() { _ = path.popLast() }
    func popToRoot() { path.removeAll() }
    func replace(with route: AppRoute) { path = [route] }
}

// In root view:
NavigationStack(path: $router.path) {
    HomeView()
        .navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .home: HomeView()
            case .userDetail(let id): UserDetailView(userId: id)
            case .createUser: CreateUserView()
            case .settings: SettingsView()
            case .onboarding(let step): OnboardingView(step: step)
            }
        }
}
```

## Typed Errors — AppError

```swift
// ✅ Core/Error/AppError.swift
enum AppError: LocalizedError, Equatable {
    // Network
    case networkUnavailable
    case requestTimeout
    case serverError(statusCode: Int)
    // Domain
    case notFound
    case unauthorized
    case validationFailed(field: String, reason: String)
    case unknown(String)
    
    var errorDescription: String? {
        switch self {
        case .networkUnavailable: return String(localized: "error.network.unavailable")
        case .requestTimeout: return String(localized: "error.request.timeout")
        case .serverError: return String(localized: "error.server")
        case .notFound: return String(localized: "error.not_found")
        case .unauthorized: return String(localized: "error.unauthorized")
        case .validationFailed(_, let reason): return reason
        case .unknown: return String(localized: "error.unknown")
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .networkUnavailable: return String(localized: "error.recovery.check_connection")
        case .unauthorized: return String(localized: "error.recovery.login_again")
        default: return String(localized: "error.recovery.try_again")
        }
    }
    
    var isRetryable: Bool {
        switch self {
        case .networkUnavailable, .requestTimeout, .serverError: return true
        case .notFound, .unauthorized, .validationFailed, .unknown: return false
        }
    }
    
    init(from error: Error) {
        if let appError = error as? AppError { self = appError; return }
        let nsError = error as NSError
        if nsError.code == NSURLErrorNotConnectedToInternet { self = .networkUnavailable }
        else if nsError.code == NSURLErrorTimedOut { self = .requestTimeout }
        else { self = .unknown(error.localizedDescription) }
    }
}
```

## Reusable Component Pattern

```swift
// Protocol for any component that can be in loading state
protocol LoadableComponent: View {
    associatedtype DataType: Equatable
    var state: ViewState<DataType> { get }
}

// Generic card that works with any Equatable data
struct DataCard<T: Identifiable & Equatable>: View {
    enum Variant { case primary, compact, hero }
    let item: T
    let variant: Variant
    let content: (T) -> AnyView
    
    var body: some View {
        switch variant {
        case .primary: /* full card layout */
        case .compact: /* condensed layout */
        case .hero: /* full-bleed layout */
        }
    }
}
```

## UseCase Layer (Business Logic — NOT in ViewModel, NOT in Repository)

```swift
// Domain/UseCases/PlaceOrderUseCase.swift
// Pure business logic — no UI, no persistence concern, fully testable
protocol PlaceOrderUseCase {
    func execute(cart: Cart, address: Address) async throws -> Order
}

final class PlaceOrderUseCaseImpl: PlaceOrderUseCase {
    private let cartRepository: any CartRepository
    private let orderRepository: any OrderRepository
    private let paymentService: any PaymentService

    init(cartRepository: any CartRepository,
         orderRepository: any OrderRepository,
         paymentService: any PaymentService) {
        self.cartRepository = cartRepository
        self.orderRepository = orderRepository
        self.paymentService = paymentService
    }

    func execute(cart: Cart, address: Address) async throws -> Order {
        // Business rules live HERE, not in ViewModel:
        guard !cart.items.isEmpty else { throw AppError.validationFailed(field: "cart", reason: "Cart is empty") }
        guard cart.totalAmount > 0 else { throw AppError.validationFailed(field: "amount", reason: "Invalid total") }
        let paymentResult = try await paymentService.charge(amount: cart.totalAmount)
        let order = Order(cart: cart, address: address, paymentId: paymentResult.id)
        try await orderRepository.save(order)
        try await cartRepository.clear()
        return order
    }
}

final class MockPlaceOrderUseCase: PlaceOrderUseCase {
    var stubbedOrder: Order?
    var stubbedError: AppError?
    var executeCallCount = 0
    func execute(cart: Cart, address: Address) async throws -> Order {
        executeCallCount += 1
        if let error = stubbedError { throw error }
        return stubbedOrder ?? Order.fixture()
    }
}
```

## @Environment Dependency Injection (MANDATORY for SwiftUI — NOT Singleton)

```swift
// App/AppDependencies.swift — single source of truth for DI
@Observable @MainActor
final class AppDependencies {
    // Repositories — lazy, protocol-typed
    private let modelContext: ModelContext
    lazy var userRepository: any UserRepository = UserRepositoryImpl(modelContext: modelContext)
    lazy var cartRepository: any CartRepository = CartRepositoryImpl(modelContext: modelContext)
    lazy var orderRepository: any OrderRepository = OrderRepositoryImpl(modelContext: modelContext)

    // Use Cases — composed from repositories
    lazy var placeOrderUseCase: any PlaceOrderUseCase = PlaceOrderUseCaseImpl(
        cartRepository: cartRepository,
        orderRepository: orderRepository,
        paymentService: StripePaymentService()
    )

    init(modelContext: ModelContext) { self.modelContext = modelContext }
}

// MyApp.swift — inject at root, flows down via @Environment
@main struct MyApp: App {
    let container = try! ModelContainer(for: User.self, Order.self, Cart.self)
    @State private var deps: AppDependencies

    init() {
        let ctx = ModelContainer.mainContext  // simplified
        _deps = State(initialValue: AppDependencies(modelContext: ctx))
    }

    var body: some Scene {
        WindowGroup { RootView().environment(deps) }
    }
}

// In any View — access via @Environment (NEVER AppDependencies.shared):
struct CheckoutView: View {
    @Environment(AppDependencies.self) private var deps
    @State private var viewModel: CheckoutViewModel?

    var body: some View {
        content
            .task {
                viewModel = CheckoutViewModel(placeOrderUseCase: deps.placeOrderUseCase)
            }
    }
}

// In Tests — inject mock, zero global state:
@Test func testCheckoutSuccess() async throws {
    let mockUseCase = MockPlaceOrderUseCase()
    mockUseCase.stubbedOrder = .fixture()
    let vm = CheckoutViewModel(placeOrderUseCase: mockUseCase)
    await vm.placeOrder()
    #expect(mockUseCase.executeCallCount == 1)
}
```

## Quality Gates

Before committing any service/repository/usecase code:
- [ ] Protocol defined in Domain/ (zero concrete types, zero framework imports)
- [ ] Impl in Data/ alongside Mock (same PR, never separate)
- [ ] UseCase exists for any multi-step business logic (not in ViewModel)
- [ ] @Environment used in Views — never AppDependencies.shared
- [ ] All @Test functions inject mocks (zero real SwiftData / network in unit tests)
- [ ] No concrete type leaking to ViewModel or View layers
- [ ] AppError exhaustively covers all throws from this layer

## Gotchas (v24.14 — real mistakes seen in this framework, not hypothetical)

- `AppDependencies.shared` inside a View, instead of `@Environment(AppDependencies.self)`
  — the single most common architecture violation `.claude/rules/swift-forbidden.md`
  exists to catch. Easy to slip into when copying an older View as a starting point.
- ViewModel reaching into `SwiftData`/`Core Data` directly instead of going through
  the Repository protocol — usually shows up when a screen "just needs one more
  field" and it feels faster to skip the Repository round-trip. It isn't faster;
  it's the exact coupling this pattern exists to prevent.
- Business logic (more than one sequential step, or anything with a business rule
  attached) written straight into the ViewModel instead of extracted to a UseCase
  — tempting for "simple" screens, but the Post-Feature checklist in
  `.claude/rules/architecture.md` checks for this, and it compounds: the second
  ViewModel that copies the pattern makes it a convention instead of a one-off.
- Mock implementation written in a separate commit/PR from the protocol + real
  implementation — breaks the "same PR, never separate" rule above and is how a
  protocol ends up temporarily untestable.
