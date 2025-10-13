import CoreData
import Foundation
import SwiftUI

/// Service responsible for managing athlete skill assignments and statistics
@MainActor
class AthleteSkillAssignmentService: ObservableObject {
    @Published var athleteSkillAssignments: [UUID: [SkillAssignment]] = [:]
    
    private var team: Team?
    
    func setTeam(_ team: Team) {
        self.team = team
        loadAthleteSkillAssignments()
    }
    
    func loadAthleteSkillAssignments() {
        guard let team = team else { return }
        
        Task {
            do {
                let assignments = try await BackgroundContextPool.shared.performWithBackgroundContext { context in
                    let teamInContext = context.object(with: team.objectID) as? Team
                    guard let athletes = teamInContext?.athletes?.allObjects as? [Athlete] else { return [:] }
                    
                    var assignments: [UUID: [SkillAssignment]] = [:]
                    
                    for athlete in athletes {
                        guard let athleteId = athlete.id else { continue }
                        let athleteSkills = athlete.skills?.allObjects as? [Skill] ?? []
                        
                        let skillAssignments = athleteSkills.compactMap { skill -> SkillAssignment? in
                            guard let skillId = skill.id,
                                  let skillName = skill.name,
                                  let sectionName = skill.sectionName else { return nil }
                            
                            return SkillAssignment(
                                skillId: skillId,
                                skillName: skillName,
                                sectionName: sectionName,
                                sectionOrder: skill.sectionOrder,
                                difficulty: skill.difficulty ?? "Unknown",
                                isSequence: skill.isSequence
                            )
                        }.sorted { $0.sectionOrder < $1.sectionOrder }
                        
                        assignments[athleteId] = skillAssignments
                    }
                    
                    return assignments
                }
                
                await MainActor.run {
                    self.athleteSkillAssignments = assignments as! [UUID : [SkillAssignment]]
                }
            } catch {
                print("Error loading athlete skill assignments: \(error)")
            }
        }
    }
    
    func getSkillAssignments(for athlete: Athlete) -> [SkillAssignment] {
        guard let athleteId = athlete.id else { return [] }
        return athleteSkillAssignments[athleteId] ?? []
    }
    
    func getSkillAssignmentStats(for athlete: Athlete) -> AthleteSkillStats {
        let assignments = getSkillAssignments(for: athlete)
        let sections = Set(assignments.map { $0.sectionName }).sorted()
        let totalSkills = assignments.count
        let sequenceSkills = assignments.filter { $0.isSequence }.count
        
        return AthleteSkillStats(
            totalSkills: totalSkills,
            sections: sections,
            sequenceSkills: sequenceSkills
        )
    }
    
    func getSkillsForCategory(_ category: NSManagedObject, for athlete: Athlete) -> [Skill] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category?.objectID == category.objectID
        }
    }
    
    func getCategoriesForAthlete(_ athlete: Athlete) -> [NSManagedObject] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [] }
        let categories = skills.compactMap { $0.category }
        let uniqueCategories = Array(Set(categories.map { $0.objectID }))
            .compactMap { objectID in
                categories.first { $0.objectID == objectID }
            }
        return uniqueCategories
    }
    
    func getSkillCountByCategory(for athlete: Athlete) -> [String: Int] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [:] }
        
        var categoryCounts: [String: Int] = [:]
        for skill in skills {
            if let category = skill.category,
               let categoryName = category.value(forKey: "name") as? String {
                categoryCounts[categoryName, default: 0] += 1
            }
        }
        return categoryCounts
    }
    
    func getAllCategories() -> [NSManagedObject] {
        return CategoryService.shared.getAllCategories()
    }
    
    func getWorkloadIntensity(for athlete: Athlete) -> Double {
        let assignments = getSkillAssignments(for: athlete)
        let maxReasonableSkills = 15.0
        return min(Double(assignments.count) / maxReasonableSkills, 1.0)
    }
    
    // MARK: - Private Helpers
    
    private func performCoreDataOperation<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let context = PersistenceController.shared.container.viewContext
        return try operation(context)
    }
}

// MARK: - Supporting Data Structures


struct AthleteSkillStats {
    let totalSkills: Int
    let sections: [String]
    let sequenceSkills: Int
    
    var hasSkills: Bool {
        totalSkills > 0
    }
    
    var sectionCount: Int {
        sections.count
    }
    
    static let empty = AthleteSkillStats(
        totalSkills: 0,
        sections: [],
        sequenceSkills: 0
    )
}

/// Quick stats summary for an athlete
struct AthleteQuickStats {
    let totalAttempts: Int
    let hitRate: Double
    let averageDeduction: Double
    let recentForm: String
    
    var hitRatePercentage: String {
        "\(Int(hitRate * 100))%"
    }
    
    var formattedDeduction: String {
        String(format: "%.2f", averageDeduction)
    }
    
    static let empty = AthleteQuickStats(
        totalAttempts: 0,
        hitRate: 0.0,
        averageDeduction: 0.0,
        recentForm: "No Data"
    )
}

/// Top skill performance data
struct TopSkillPerformance: Identifiable {
    let id = UUID()
    let skillName: String
    let attempts: Int
    let hits: Int
    let hitRate: Double
    
    var hitRatePercentage: String {
        "\(Int(hitRate * 100))%"
    }
}
