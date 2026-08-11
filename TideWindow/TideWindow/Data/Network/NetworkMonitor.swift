//
//  NetworkMonitor.swift
//  TideWindow
//
//  Backs ERR-NET-001 and the offline banner. §20.5 calls offline "read-only full
//  function": every scored window derived from cache stays visible and
//  interactive, and arming works offline. Only fresh data needs the network, so
//  this observes connectivity — it never gates the UI.
//

import Foundation
import Network
import Observation

@Observable
@MainActor
final class NetworkMonitor {
    private(set) var isConnected: Bool = true
    private(set) var isExpensive: Bool = false
    private(set) var isConstrained: Bool = false

    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private let queue = DispatchQueue(label: "com.CuongDD.TideWindow.network-monitor")
    @ObservationIgnored private var isStarted = false

    init() {}

    func start() {
        guard isStarted == false else { return }
        isStarted = true

        monitor.pathUpdateHandler = { [weak self] path in
            let connected = path.status == .satisfied
            let expensive = path.isExpensive
            let constrained = path.isConstrained

            Task { @MainActor [weak self] in
                self?.apply(connected: connected, expensive: expensive, constrained: constrained)
            }
        }
        monitor.start(queue: queue)
    }

    func stop() {
        guard isStarted else { return }
        isStarted = false
        monitor.cancel()
    }

    private func apply(connected: Bool, expensive: Bool, constrained: Bool) {
        if isConnected != connected {
            AppLogger.network.info("Connectivity changed to \(connected ? "online" : "offline", privacy: .public)")
        }
        isConnected = connected
        isExpensive = expensive
        isConstrained = constrained
    }

    deinit {
        // `cancel()` is safe off the main actor and must run here: an
        // un-cancelled NWPathMonitor keeps its queue alive.
        monitor.cancel()
    }
}
