//
//  MockRuleRepository.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockRuleRepository: RuleRepository {
    private var rules: [UUID: WindowRule]
    var errorToThrow: AppError?
    private(set) var saveCallCount = 0

    init(rules: [UUID: WindowRule] = [:]) {
        self.rules = rules
    }

    func setError(_ error: AppError?) {
        errorToThrow = error
    }

    func rule(forSpot spotId: UUID) async throws -> WindowRule? {
        if let errorToThrow { throw errorToThrow }
        return rules[spotId]
    }

    func allRules() async throws -> [UUID: WindowRule] {
        if let errorToThrow { throw errorToThrow }
        return rules
    }

    func save(_ rule: WindowRule, forSpot spotId: UUID) async throws {
        saveCallCount += 1
        if let errorToThrow { throw errorToThrow }
        rules[spotId] = rule
    }

    func delete(forSpot spotId: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        rules[spotId] = nil
    }
}
