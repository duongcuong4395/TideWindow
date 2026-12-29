//
//  URLSession+Cancellation.swift
//  TideWindow
//

import Foundation

extension URLSession {
    /// `data(for:)`, except that a cancelled request throws `CancellationError`.
    ///
    /// `URLSession` reports cancellation as `URLError.cancelled`, so a
    /// repository's `catch is CancellationError` never matched it. The request
    /// was reported as an outage, and the caller then saved tide-only scores
    /// over full ones for a refresh that had merely been cut short.
    func cancellableData(for request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        }
    }
}
