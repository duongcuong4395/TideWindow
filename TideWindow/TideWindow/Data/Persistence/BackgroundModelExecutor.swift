//
//  BackgroundModelExecutor.swift
//  TideWindow
//

import Foundation
import SwiftData

/// Keeps a model actor's work off the main thread.
///
/// SwiftData's own executor runs each job on the thread that called it, so a
/// store called from a view model did its fetches and saves on the main thread:
/// 54 ms for one refresh of one spot. This one has a queue of its own. The
/// context is only ever used there.
final class BackgroundModelExecutor: SerialModelExecutor, @unchecked Sendable {
    let modelContext: ModelContext
    private let queue = DispatchQueue(label: "TideWindow.ModelExecutor", qos: .userInitiated)

    init(_ container: ModelContainer) {
        modelContext = ModelContext(container)
    }

    func enqueue(_ job: consuming ExecutorJob) {
        let job = UnownedJob(job)
        let executor = asUnownedSerialExecutor()
        queue.async { job.runSynchronously(on: executor) }
    }
}
