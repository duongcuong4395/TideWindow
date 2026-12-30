//
//  MockWindowRepository.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockWindowRepository: WindowRepository {
    private(set) var windows: [UUID: TideWindow] = [:]
    var errorToThrow: AppError?

    init(windows: [TideWindow] = []) {
        self.windows = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func setError(_ error: AppError?) {
        errorToThrow = error
    }

    @discardableResult
    func upsert(_ incoming: [TideWindow], forSpot spotId: UUID) async throws -> [TideWindow] {
        if let errorToThrow { throw errorToThrow }

        var result: [TideWindow] = []
        for window in incoming {
            let match = windows.values.first {
                $0.spotId == spotId
                    && Int($0.startAt.timeIntervalSince1970.rounded())
                        == Int(window.startAt.timeIntervalSince1970.rounded())
                    && Int($0.endAt.timeIntervalSince1970.rounded())
                        == Int(window.endAt.timeIntervalSince1970.rounded())
            }
            if let match {
                var merged = window
                // Same preservation contract as the real repository: the stored
                // id and status survive a re-derivation.
                merged.status = match.status
                let stored = TideWindow(
                    id: match.id, spotId: spotId,
                    startAt: merged.startAt, endAt: merged.endAt,
                    midHeightMeters: merged.midHeightMeters, score: merged.score,
                    verdict: merged.verdict, confidence: merged.confidence,
                    status: match.status,
                    tideFactor: merged.tideFactor, windFactor: merged.windFactor,
                    conditionFactor: merged.conditionFactor,
                    rationale: merged.rationale, scoredAt: merged.scoredAt,
                    scoreAtArm: match.scoreAtArm
                )
                windows[match.id] = stored
                result.append(stored)
            } else {
                windows[window.id] = window
                result.append(window)
            }
        }
        return result
    }

    func window(id: UUID) async throws -> TideWindow? {
        if let errorToThrow { throw errorToThrow }
        return windows[id]
    }

    func windows(forSpot spotId: UUID) async throws -> [TideWindow] {
        if let errorToThrow { throw errorToThrow }
        return windows.values
            .filter { $0.spotId == spotId }
            .sorted { $0.startAt < $1.startAt }
    }

    func armedWindow() async throws -> TideWindow? {
        if let errorToThrow { throw errorToThrow }
        return windows.values.first { $0.status == .armed || $0.status == .running }
    }

    func lastCompletedWindow() async throws -> TideWindow? {
        if let errorToThrow { throw errorToThrow }
        return windows.values.filter { $0.status == .completed }.max { $0.endAt < $1.endAt }
    }

    func setStatus(_ status: WindowStatus, forWindow windowId: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        guard var window = windows[windowId] else { return }
        if status == .armed { window.scoreAtArm = window.score }
        window.status = status
        windows[windowId] = window
    }

    func purgeTerminal(olderThan cutoff: Date) async throws {
        if let errorToThrow { throw errorToThrow }
        for (id, window) in windows
        where window.endAt < cutoff && window.status.isTerminal {
            windows[id] = nil
        }
    }
}
