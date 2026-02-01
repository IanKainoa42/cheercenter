//
//  AthleteAnalyticsRowViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation
import SwiftUI

/// ViewModel for AthleteAnalyticsRowView to handle heavy computations off the main thread
@MainActor
class AthleteAnalyticsRowViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()
    @Published var quickStats = AthleteQuickStats.empty
    @Published var primaryRole: String = NSLocalizedString("Unknown", comment: "Default role when athlete role is unknown")
    @Published var workloadIntensity: Double = 0.0
    @Published var topSkills: [TopSkillPerformance] = []
    @Published var improvementSkills: [TopSkillPerformance] = []
    @Published var skillStats = AthleteSkillStats.empty
    @Published var skillAssignments: [SkillAssignment] = []

    /// Convenience accessor for loading state
    var isLoading: Bool {
        viewState.isLoading
    }
    
    private let athlete: Athlete
    private let athleteViewModel: AthleteViewModel
    private var calculationTask: Task<Void, Never>?
    
    init(athlete: Athlete, athleteViewModel: AthleteViewModel) {
        self.athlete = athlete
        self.athleteViewModel = athleteViewModel
    }
    
    func loadAnalytics() {
        guard !viewState.isLoading else { return }
        viewState.setLoading(true)
        
        // Cancel any existing task
        calculationTask?.cancel()
        
        calculationTask = Task { [weak self] in
            guard let self else { return }
            // Perform heavy computations in background
            // Capture athlete objectID to avoid Sendable issues
            let athleteObjectID = athlete.objectID
            
            // Capture athleteViewModel reference before detached task
            let athleteViewModel = self.athleteViewModel
            
            // Use Task.detached for background computation
            let results: (AthleteQuickStats, String, Double, [TopSkillPerformance], [TopSkillPerformance], AthleteSkillStats, [SkillAssignment]) = await Task.detached(priority: .userInitiated) {
                // Create a background context for safe access
                let backgroundContext = PersistenceController.shared.container.newBackgroundContext()

                // 1. Get Athlete ID safely on background context
                var athleteId: UUID?
                backgroundContext.performAndWait {
                    if let athlete = try? backgroundContext.existingObject(with: athleteObjectID) as? Athlete {
                        athleteId = athlete.id
                    }
                }

                guard let id = athleteId else {
                    return (AthleteQuickStats.empty, NSLocalizedString("Unknown", comment: "Default role when athlete role is unknown"), 0.0, [], [], AthleteSkillStats.empty, [])
                }

                // 2. Fetch assignments from Main Actor (thread hop) using UUID
                let skillAssignments = await athleteViewModel.skillAssignmentService.getSkillAssignments(for: id)

                // 3. Perform heavy calculations on Background Context safely
                return backgroundContext.performAndWait {
                    guard let athleteInContext = try? backgroundContext.existingObject(with: athleteObjectID) as? Athlete else {
                        return (AthleteQuickStats.empty, NSLocalizedString("Unknown", comment: "Default role when athlete role is unknown"), 0.0, [], [], AthleteSkillStats.empty, [])
                    }

                    let quickStats = AthleteAnalyticsCalculator.getPerformanceSummary(for: athleteInContext)
                    let primaryRole = AthleteAnalyticsCalculator.getPrimaryRole(for: athleteInContext, skillAssignments: skillAssignments)
                    let workloadIntensity = AthleteAnalyticsCalculator.getWorkloadIntensity(assignments: skillAssignments)
                    let topSkills = AthleteAnalyticsCalculator.getTopPerformingSkills(for: athleteInContext, limit: 3)
                    let improvementSkills = AthleteAnalyticsCalculator.getSkillsNeedingImprovement(for: athleteInContext, limit: 2)
                    let skillStats = AthleteAnalyticsCalculator.getSkillAssignmentStats(assignments: skillAssignments)

                    return (quickStats, primaryRole, workloadIntensity, topSkills, improvementSkills, skillStats, skillAssignments)
                }
            }.value
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            // Update published properties on main actor
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.quickStats = results.0
                self.primaryRole = results.1
                self.workloadIntensity = results.2
                self.topSkills = results.3
                self.improvementSkills = results.4
                self.skillStats = results.5
                self.skillAssignments = results.6
                self.viewState.setLoading(false)
            }
        }
    }
    
    func cancelLoading() {
        calculationTask?.cancel()
        viewState.setLoading(false)
    }
    
    deinit {
        calculationTask?.cancel()
    }
}

// MARK: - Supporting Extensions
// (Empty definitions moved to AthleteSkillAssignmentService.swift to avoid duplication)
