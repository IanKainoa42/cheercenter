import Foundation
import CoreData

// MARK: - Team Data Service Helper Functions

extension TeamDataService {
    
    func refreshTeamCountsAsync(for team: Team) async {
        print("🔄 TeamDataService: Task started, setting up defer block")
        // Always clear loading at the end of this task, regardless of success/failure/cancellation
        defer {
            print("🔄 TeamDataService: Defer block executing, clearing loading state")
            Task { @MainActor in
                self.setLoading(false)
                print("✅ TeamDataService: Loading state cleared")
            }
        }
        
        do {
            // Use timeout and fallback mechanisms for each count operation
            print("🔄 TeamDataService: Starting athlete count for team \(team.name ?? "Unknown")")
            let fetchedAthleteCount = try await withTimeout(seconds: 5) {
                try await self.countForTeam(entityName: "Athlete", team: team)
            }
            print("✅ TeamDataService: Athlete count completed: \(fetchedAthleteCount)")
            
            print("🔄 TeamDataService: Starting session count for team \(team.name ?? "Unknown")")
            let fetchedSessionCount = try await withTimeout(seconds: 5) {
                try await self.countForTeam(entityName: "PracticeSession", team: team)
            }
            print("✅ TeamDataService: Session count completed: \(fetchedSessionCount)")
            
            var fetchedSkillCount = 0
            if let routine = team.routine {
                print("🔄 TeamDataService: Starting skill count for routine")
                fetchedSkillCount = try await withTimeout(seconds: 5) {
                    try await self.countForRoutine(entityName: "Skill", routine: routine)
                }
                print("✅ TeamDataService: Skill count completed: \(fetchedSkillCount)")
            } else {
                print("ℹ️ TeamDataService: No routine found for team, skill count = 0")
            }

            await MainActor.run {
                self.athleteCount = fetchedAthleteCount
                self.sessionCount = fetchedSessionCount
                self.skillCount = fetchedSkillCount
                self.cacheTimestamp = Date()
            }
        } catch {
            // Fallback to direct relationship counting if Core Data queries fail
            await MainActor.run {
                print("⚠️ Core Data count operations failed, using fallback method: \(error)")
            }
            
            do {
                print("🔄 TeamDataService: Using fallback counting method")
                let fallbackAthleteCount = team.athletes?.count ?? 0
                let fallbackSessionCount = team.practiceSessions?.count ?? 0
                let fallbackSkillCount = team.routine?.skills?.count ?? 0
                
                await MainActor.run {
                    self.athleteCount = fallbackAthleteCount
                    self.sessionCount = fallbackSessionCount
                    self.skillCount = fallbackSkillCount
                    self.cacheTimestamp = Date()
                }
                print("✅ TeamDataService: Fallback counting completed")
            } catch {
                await MainActor.run {
                    print("❌ TeamDataService: Both primary and fallback counting failed: \(error)")
                }
            }
        }
    }
}
