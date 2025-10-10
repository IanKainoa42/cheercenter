//
//  AthleteAnalyticsRowViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import Foundation
import CoreData
import SwiftUI

/// ViewModel for AthleteAnalyticsRowView to handle heavy computations off the main thread
@MainActor
class AthleteAnalyticsRowViewModel: ObservableObject {
    @Published var quickStats: AthleteQuickStats = AthleteQuickStats.empty
    @Published var primaryRole: String = "Unknown"
    @Published var workloadIntensity: Double = 0.0
    @Published var topSkills: [TopSkillPerformance] = []
    @Published var improvementSkills: [TopSkillPerformance] = []
    @Published var skillStats: AthleteSkillStats = AthleteSkillStats.empty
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
            let calculatedQuickStats = await Task.detached {
                self.athleteViewModel.getPerformanceSummary(for: self.athlete)
            }.value
            
            let calculatedPrimaryRole = await Task.detached {
                self.athleteViewModel.getPrimaryRole(for: self.athlete)
            }.value
            
            let calculatedWorkloadIntensity = await Task.detached {
                self.athleteViewModel.getWorkloadIntensity(for: self.athlete)
            }.value
            
            let calculatedTopSkills = await Task.detached {
                self.athleteViewModel.getTopPerformingSkills(for: self.athlete, limit: 3)
            }.value
            
            let calculatedImprovementSkills = await Task.detached {
                self.athleteViewModel.getSkillsNeedingImprovement(for: self.athlete, limit: 2)
            }.value
            
            let calculatedSkillStats = await Task.detached {
                self.athleteViewModel.getSkillAssignmentStats(for: self.athlete)
            }.value
            
            let calculatedSkillAssignments = await Task.detached {
                self.athleteViewModel.getSkillAssignments(for: self.athlete)
            }.value
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            // Update published properties on main actor
            self.quickStats = calculatedQuickStats
            self.primaryRole = calculatedPrimaryRole
            self.workloadIntensity = calculatedWorkloadIntensity
            self.topSkills = calculatedTopSkills
            self.improvementSkills = calculatedImprovementSkills
            self.skillStats = calculatedSkillStats
            self.skillAssignments = calculatedSkillAssignments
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

extension AthleteQuickStats {
    static let empty = AthleteQuickStats(
        totalAttempts: 0,
        hitRate: 0.0,
        averageDeduction: 0.0,
        recentForm: "N/A"
    )
}

extension AthleteSkillStats {
    static let empty = AthleteSkillStats(
        totalSkills: 0,
        sections: [],
        sequenceSkills: 0
    )
}
