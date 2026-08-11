---
name: networking-layer
description: >
  Generate a production-ready URLSession + async/await networking layer for
  iOS apps: typed endpoint definitions, a generic API client, retry/backoff,
  and Codable error mapping. Use when the user asks to add API calls,
  networking, a REST client, or "connect this app to a backend".
  Added 2026-07 (v24.7) based on comparative audit vs.
  rshankras/claude-code-apple-skills (generators/networking-layer) — this
  framework had no networking-layer generator despite 6/6 portfolio apps
  needing one (even offline-first apps like CoinTrack need it for price
  feeds; SkyGlow needs it for weather data).
---

# Networking Layer Generator (URLSession + async/await)

## When to use this
Any app that talks to a remote API and doesn't already have a networking
layer. For apps that are fully offline (pure local SwiftData, no network at
all), skip this entirely — don't add unused infrastructure.

## Core architecture

```swift
// Data/Networking/Endpoint.swift
protocol Endpoint {
    var path: String { get }
    var method: HTTPMethod { get }
    var headers: [String: String] { get }
    var queryItems: [URLQueryItem]? { get }
    var body: Data? { get }
}

enum HTTPMethod: String {
    case get = "GET", post = "POST", put = "PUT", delete = "DELETE"
}

extension Endpoint {
    var headers: [String: String] { [:] }
    var queryItems: [URLQueryItem]? { nil }
    var body: Data? { nil }
}
```

```swift
// Data/Networking/APIClient.swift
protocol APIClientProtocol: Sendable {
    func request<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T
}

actor APIClient: APIClientProtocol {
    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let maxRetries: Int

    init(baseURL: URL, session: URLSession = .shared, maxRetries: Int = 2) {
        self.baseURL = baseURL
        self.session = session
        self.maxRetries = maxRetries
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func request<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        var attempt = 0
        while true {
            do {
                return try await performRequest(endpoint, as: type)
            } catch let error as APIError where error.isRetryable && attempt < maxRetries {
                attempt += 1
                // Exponential backoff: 0.5s, 1s, 2s...
                try await Task.sleep(nanoseconds: UInt64(pow(2.0, Double(attempt)) * 0.25 * 1_000_000_000))
            }
        }
    }

    private func performRequest<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        var components = URLComponents(url: baseURL.appendingPathComponent(endpoint.path), resolvingAgainstBaseURL: true)
        components?.queryItems = endpoint.queryItems
        guard let url = components?.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = endpoint.body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        endpoint.headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { throw APIError.invalidResponse }

        switch httpResponse.statusCode {
        case 200...299:
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw APIError.decodingFailed(error)
            }
        case 401: throw APIError.unauthorized
        case 429, 500...599: throw APIError.serverError(httpResponse.statusCode) // retryable
        default: throw APIError.httpError(httpResponse.statusCode)
        }
    }
}
```

```swift
// Data/Networking/APIError.swift
enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case serverError(Int)
    case httpError(Int)
    case decodingFailed(Error)
    case noInternetConnection

    var isRetryable: Bool {
        switch self {
        case .serverError, .noInternetConnection: return true
        default: return false
        }
    }

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid request URL."
        case .invalidResponse: return "Received an invalid response from the server."
        case .unauthorized: return "Session expired. Please sign in again."
        case .serverError: return "The server is temporarily unavailable. Retrying..."
        case .httpError(let code): return "Request failed (HTTP \(code))."
        case .decodingFailed: return "Failed to parse the server response."
        case .noInternetConnection: return "No internet connection."
        }
    }
}
```

## Usage example

```swift
struct WeatherEndpoint: Endpoint {
    let city: String
    var path: String { "/weather" }
    var method: HTTPMethod { .get }
    var queryItems: [URLQueryItem]? { [URLQueryItem(name: "city", value: city)] }
}

let client = APIClient(baseURL: URL(string: "https://api.example.com")!)
let weather = try await client.request(WeatherEndpoint(city: "Ho Chi Minh City"), as: WeatherResponse.self)
```

## Network reachability (offline-first apps)
For apps like CoinTrack that must work offline and sync when connectivity
returns, don't block the UI on network calls — fetch in the background, fall
back to cached SwiftData, and surface staleness rather than an error:
```swift
import Network

@Observable @MainActor
final class NetworkMonitor {
    private(set) var isConnected = true
    private let monitor = NWPathMonitor()

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in self?.isConnected = path.status == .satisfied }
        }
        monitor.start(queue: DispatchQueue(label: "NetworkMonitor"))
    }
}
```

## Testing
Inject a mock conforming to `APIClientProtocol` — never hit real network in
unit tests. Pair with `swift-testing-expert` for `#expect`/`#require` patterns
on the async throwing `request(_:as:)` call.

## Checklist
- [ ] `APIClient` is an `actor` (thread-safe by construction, no manual locking)
- [ ] Retryable errors (429/5xx/no-connection) distinguished from terminal ones (401/4xx)
- [ ] `keyDecodingStrategy = .convertFromSnakeCase` set once, not per-call
- [ ] Timeout configured on the `URLSessionConfiguration`, not left at the 60s default, for anything user-facing
- [ ] No force-unwraps on `URL(string:)` for anything built from user/API input
- [ ] Errors mapped to user-facing `LocalizedError` strings, never raw `URLError` shown in UI
