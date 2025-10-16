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
class AthleteAnalyticsRowViewModel: ObservableObject {
    @Published var quickStats = AthleteQuickStats.empty
    @Published var primaryRole: String = "Unknown"
    @Published var workloadIntensity: Double = 0.0
    @Published var topSkills: [TopSkillPerformance] = []
    @Published var improvementSkills: [TopSkillPerformance] = []
    @Published var skillStats = AthleteSkillStats.empty
    @Published var skillAssignments: [SkillAssignment] = []
    @Published var isLoading: Bool = false
    
    private let athlete: Athlete
    private let athleteViewModel: AthleteViewModel
    private var calculationTask: Task<Void, Never>?
    
    init(athlete: Athlete, athleteViewModel: AthleteViewModel) {
        self.athlete = athlete
        self.athleteViewModel = athleteViewModel
    }
    
    func loadAnalytics() {
        guard !isLoading else { return }
        isLoading = true
        
        // Cancel any existing task
        calculationTask?.cancel()
        
        calculationTask = Task {
            // Perform heavy computations in background
            // Note: Since Athlete is not Sendable, we need to perform these operations on the main actor
            // but we can still use async let for parallel execution
            async let calculatedQuickStats = Task { @MainActor in
                athleteViewModel.analyticsService.getPerformanceSummary(for: athlete)
            }.value
            
            async let calculatedPrimaryRole = Task { @MainActor in
                athleteViewModel.getPrimaryRole(for: athlete)
            }.value
            
            async let calculatedWorkloadIntensity = Task { @MainActor in
                athleteViewModel.skillAssignmentService.getWorkloadIntensity(for: athlete)
            }.value
            
            async let calculatedTopSkills = Task { @MainActor in
                athleteViewModel.analyticsService.getTopPerformingSkills(for: athlete, limit: 3)
            }.value
            
            async let calculatedImprovementSkills = Task { @MainActor in
                athleteViewModel.analyticsService.getSkillsNeedingImprovement(for: athlete, limit: 2)
            }.value
            
            async let calculatedSkillStats = Task { @MainActor in
                athleteViewModel.skillAssignmentService.getSkillAssignmentStats(for: athlete)
            }.value
            
            async let calculatedSkillAssignments = Task { @MainActor in
                athleteViewModel.skillAssignmentService.getSkillAssignments(for: athlete)
            }.value
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            // Update published properties on main actor
            (
                self.quickStats,
                self.primaryRole,
                self.workloadIntensity,
                self.topSkills,
                self.improvementSkills,
                self.skillStats,
                self.skillAssignments
            ) = await (
                calculatedQuickStats,
                calculatedPrimaryRole,
                calculatedWorkloadIntensity,
                calculatedTopSkills,
                calculatedImprovementSkills,
                calculatedSkillStats,
                calculatedSkillAssignments
            )
            
            self.isLoading = false
        }
    }
    
    func cancelLoading() {
        calculationTask?.cancel()
        isLoading = false
    }
    
    deinit {
        calculationTask?.cancel()
    }
}

// MARK: - Supporting Extensions
// (Empty definitions moved to AthleteSkillAssignmentService.swift to avoid duplication)
