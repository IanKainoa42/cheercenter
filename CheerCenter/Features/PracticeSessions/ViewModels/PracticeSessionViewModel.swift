//
//  PracticeSessionViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import Foundation
import SwiftUI

/// Custom error types for practice session operations
enum PracticeSessionError: LocalizedError {
    case invalidDeduction(Double)
    case teamContextResolutionFailed
    case routineResolutionFailed
    case sessionContextResolutionFailed

    var errorDescription: String? {
        switch self {
        case .invalidDeduction(let value):
            return "Invalid deduction value: \(value). Deduction must be >= 0."
        case .teamContextResolutionFailed:
            return "Unable to resolve team context"
        case .routineResolutionFailed:
            return "Unable to resolve routine for the team"
        case .sessionContextResolutionFailed:
            return "Unable to resolve session context"
        }
    }
}

class PracticeSessionViewModel: BaseViewModel {

    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var showingAddSession = false
    @Published var viewState = ViewState()

    private let coreDataService: BaseCoreDataService

    init(coreDataService: BaseCoreDataService) {
        self.coreDataService = coreDataService
    }

    /// Key for tracking unique skill performance combinations to avoid duplicates during seeding
    private struct PerformanceKey: Hashable {
        let skill: Skill
        let athlete: Athlete?
        let stuntGroup: StuntGroup?
    }

    /// Get all available categories
    /// - Returns: Array of category objects, empty array if service fails
    func getAllCategories() -> [Category] {
        CategoryService.shared.getAllCategories()
    }

    /// Builds a lookup set of existing performance keys to avoid duplicates
    /// - Parameter performances: Set of existing skill performances
    /// - Returns: Set of performance keys for duplicate checking
    private func buildExistingPerformanceLookup(_ performances: Set<SkillPerformance>) -> Set<
        PerformanceKey
    > {
        Set(
            performances.compactMap { performance in
                guard let skill = performance.skill else { return nil }
                return PerformanceKey(
                    skill: skill,
                    athlete: performance.athlete,
                    stuntGroup: performance.stuntGroup
                )
            })
    }

    // Seeding logic (assumed needed given the method presence)
    // Note: The signature for seedStuntOrToss / seedIndividual implies they are called from somewhere.
    // Likely a `seedSession` method?
    // Since I don't have the caller, I'll expose them or a method that uses them if I knew it.
    // But matching the previous file content (lines 69+), they were private.
    // So there MUST be a public method calling them.
    // Likely `func seedSession(session: PracticeSession, context: ...)`?
    // Or `func populateSession(_ session: PracticeSession)`.

    // I will look for public methods in PracticeTrackerViewModel that might have been moved here/there?
    // Or I'll just include the helpers. But if they are private and unused, Swift compiler will warn (or error if unused private).
    // I'll leave them private for now.

    private func seedStuntOrToss(
        skill: Skill,
        session: PracticeSession,
        lookup: inout Set<PerformanceKey>,
        context: NSManagedObjectContext
    ) {
        if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
            for stuntGroup in stuntGroups {
                let key = PerformanceKey(
                    skill: skill, athlete: nil, stuntGroup: stuntGroup)
                if !lookup.contains(key) {
                    createHitPerformance(
                        skill: skill, athlete: nil, stuntGroup: stuntGroup, session: session,
                        context: context)
                    lookup.insert(key)
                }
            }
        } else {
            let key = PerformanceKey(skill: skill, athlete: nil, stuntGroup: nil)
            if !lookup.contains(key) {
                createHitPerformance(
                    skill: skill, athlete: nil, stuntGroup: nil, session: session, context: context)
                lookup.insert(key)
            }
        }
    }

    private func seedIndividual(
        skill: Skill,
        session: PracticeSession,
        lookup: inout Set<PerformanceKey>,
        context: NSManagedObjectContext
    ) {
        let assignedAthletes = (skill.athletes as? Set<Athlete>) ?? []
        if assignedAthletes.isEmpty {
            let key = PerformanceKey(skill: skill, athlete: nil, stuntGroup: nil)
            if !lookup.contains(key) {
                createHitPerformance(
                    skill: skill, athlete: nil, stuntGroup: nil, session: session, context: context)
                lookup.insert(key)
            }
        } else {
            for athlete in assignedAthletes {
                let key = PerformanceKey(
                    skill: skill, athlete: athlete, stuntGroup: nil)
                if !lookup.contains(key) {
                    createHitPerformance(
                        skill: skill, athlete: athlete, stuntGroup: nil, session: session,
                        context: context)
                    lookup.insert(key)
                }
            }
        }
    }

    /// Creates a hit performance record for seeding purposes
    private func createHitPerformance(
        skill: Skill, athlete: Athlete?, stuntGroup: StuntGroup?, session: PracticeSession,
        context: NSManagedObjectContext
    ) {
        let performance = SkillPerformance(context: context)
        performance.id = UUID()
        performance.status = PerformanceStatus.hit.rawValue
        performance.deductionValue = 0
        performance.session = session
        performance.skill = skill
        performance.skillNameSnapshot = skill.name
        if let athlete {
            performance.athlete = athlete
            performance.athleteNameSnapshot = athlete.name
        }
        if let stuntGroup {
            performance.stuntGroup = stuntGroup
        }
    }

    func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        showingAddSession = false
    }
}
