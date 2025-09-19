import CoreData
import Foundation
import SwiftUI

@MainActor
class TeamDataService: BaseCoreDataService {
    @Published var athletes: [Athlete] = []
    @Published var practiceSessions: [PracticeSession] = []
    @Published var skills: [Skill] = []
    
    private var currentTeam: Team?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval = 30 // 30 seconds
    
    func loadDataForTeam(_ team: Team) {
        // Check if we need to refresh data
        guard currentTeam?.id != team.id || shouldRefreshCache() else {
            return
        }
        
        currentTeam = team
        setLoading(true)
        
        Task {
            do {
                // Fetch athletes
                let fetchedAthletes = try await fetchForTeamInBackground(
                    entityName: "Athlete",
                    team: team,
                    sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
                ) as [Athlete]
                
                // Fetch practice sessions
                let fetchedSessions = try await fetchForTeamInBackground(
                    entityName: "PracticeSession",
                    team: team,
                    sortDescriptors: [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)]
                ) as [PracticeSession]
                
                // Fetch skills from routine
                var fetchedSkills: [Skill] = []
                if let routine = team.routine {
                    fetchedSkills = try await fetchForRoutine(
                        entityName: "Skill",
                        routine: routine,
                        sortDescriptors: [
                            NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                            NSSortDescriptor(keyPath: \Skill.name, ascending: true)
                        ]
                    ) as [Skill]
                }
                
                await MainActor.run {
                    self.athletes = fetchedAthletes
                    self.practiceSessions = fetchedSessions
                    self.skills = fetchedSkills
                    self.setLoading(false)
                    self.cacheTimestamp = Date()
                }
            } catch {
                await MainActor.run {
                    self.setError("Failed to load team data: \(error.localizedDescription)")
                }
            }
        }
    }
    
    func refreshData() {
        guard let team = currentTeam else { return }
        loadDataForTeam(team)
    }
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    // MARK: - Computed Properties for UI
    
    var athleteCount: Int {
        athletes.count
    }
    
    var sessionCount: Int {
        practiceSessions.count
    }
    
    var skillCount: Int {
        skills.count
    }
    
    var uniqueSections: Int {
        Set(skills.compactMap { $0.sectionName }).count
    }
    
    var routineStatusColor: Color {
        if skills.isEmpty {
            return .gray
        } else if skills.count >= 20 {
            return .green
        } else if skills.count >= 10 {
            return .orange
        } else {
            return .red
        }
    }
    
    // MARK: - Error Handling
    // Error handling is now provided by BaseCoreDataService
}
