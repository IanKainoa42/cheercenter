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
        
        calculationTask = Task {
            // Perform heavy computations in background
            // Capture athlete objectID to avoid Sendable issues
            let athleteObjectID = athlete.objectID
            
            // Use Task.detached for background computation
            let results: (AthleteQuickStats, String, Double, [TopSkillPerformance], [TopSkillPerformance], AthleteSkillStats, [SkillAssignment]) = await Task.detached(priority: .userInitiated) {
                // Create a background context for safe access
                let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
                
                guard let athleteInContext = try? backgroundContext.existingObject(with: athleteObjectID) as? Athlete else {
                    return (AthleteQuickStats.empty, NSLocalizedString("Unknown", comment: "Default role when athlete role is unknown"), 0.0, [], [], AthleteSkillStats.empty, [])
                }
                
                // Perform all calculations in background
                let quickStats = await self.athleteViewModel.analyticsService.getPerformanceSummary(for: athleteInContext)
                let primaryRole = await self.athleteViewModel.getPrimaryRole(for: athleteInContext)
                let workloadIntensity = await self.athleteViewModel.skillAssignmentService.getWorkloadIntensity(for: athleteInContext)
                let topSkills = await self.athleteViewModel.analyticsService.getTopPerformingSkills(for: athleteInContext, limit: 3)
                let improvementSkills = await self.athleteViewModel.analyticsService.getSkillsNeedingImprovement(for: athleteInContext, limit: 2)
                let skillStats = await self.athleteViewModel.skillAssignmentService.getSkillAssignmentStats(for: athleteInContext)
                let skillAssignments = await self.athleteViewModel.skillAssignmentService.getSkillAssignments(for: athleteInContext)
                
                return (quickStats, primaryRole, workloadIntensity, topSkills, improvementSkills, skillStats, skillAssignments)
            }.value
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            // Update published properties on main actor
            await MainActor.run {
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
