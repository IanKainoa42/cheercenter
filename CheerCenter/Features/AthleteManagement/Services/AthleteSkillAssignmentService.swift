import CoreData
import Foundation
import SwiftUI

/// Service responsible for managing athlete skill assignments and statistics
@MainActor
class AthleteSkillAssignmentService: ObservableObject {
    @Published var athleteSkillAssignments: [UUID: [SkillAssignment]] = [:]
    
    private var team: Team?
    private let context: NSManagedObjectContext
    
    nonisolated init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    nonisolated     convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError("AthleteSkillAssignmentService convenience initializer should not be used during tests. Use init(context:) instead.")
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }
    
    func setTeam(_ team: Team) {
        self.team = team
        loadAthleteSkillAssignments()
    }
    
    /// Safely retrieves the persistent store coordinator from the main actor context
    private func getCoordinator() async -> NSPersistentStoreCoordinator? {
        await MainActor.run { context.persistentStoreCoordinator }
    }
    
    func loadAthleteSkillAssignments() {
        guard let team = team else { return }
        
        Task {
            // Create background context from same coordinator as service's context for test isolation
            guard let coordinator = await getCoordinator() else {
                return
            }
            
            let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            backgroundContext.persistentStoreCoordinator = coordinator
            backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            
            let teamObjectID = team.objectID
            
            let assignments = await withCheckedContinuation { (continuation: CheckedContinuation<[UUID: [SkillAssignment]], Never>) in
                backgroundContext.perform {
                    let teamInContext = backgroundContext.object(with: teamObjectID) as? Team
                    guard let athletes = teamInContext?.athletes?.allObjects as? [Athlete] else {
                        continuation.resume(returning: [:])
                        return
                    }
                    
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
                    
                    continuation.resume(returning: assignments)
                }
            }
            
            await MainActor.run {
                self.athleteSkillAssignments = assignments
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
        CategoryService.shared.getAllCategories()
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
        // Use the context from the service instead of accessing PersistenceController directly
        // This prevents Core Data model conflicts during tests
        return try operation(context)
    }
}
