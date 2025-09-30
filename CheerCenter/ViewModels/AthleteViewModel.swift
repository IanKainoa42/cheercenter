import CoreData
import Foundation
import SwiftUI

@MainActor
class AthleteViewModel: BaseViewModelImpl {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    @Published var athleteSkillAssignments: [UUID: [SkillAssignment]] = [:]
    @Published var showingAnalytics = false
    @Published var selectedAthleteForAnalytics: Athlete?
    
    // Analytics engine
    @Published private var analyticsEngine = AthleteAnalyticsService()

    private var team: Team?

    private var trimmedAthleteName: String {
        newAthleteName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmitAthlete: Bool {
        !trimmedAthleteName.isEmpty && team != nil && !isLoading
    }

    func setTeam(_ team: Team) {
        self.team = team
        loadAthleteSkillAssignments()
    }

    func prepareForAddAthlete() {
        newAthleteName = ""
        resetForm()
    }

    func addAthlete() async {
        guard let team = team else {
            setError("No team selected")
            return
        }

        let name = trimmedAthleteName

        if let validationError = validateNotEmpty(name, fieldName: "Athlete name") {
            setError(validationError)
            return
        }

        await performCoreDataOperationAndSave(
            operation: { context in
                let athlete = Athlete(context: context)
                athlete.id = UUID()
                athlete.name = name
                athlete.team = context.object(with: team.objectID) as? Team
                return athlete
            },
            onSuccess: { _ in
                self.resetForm()
                self.notifyAthleteDataChanged()
            }
        )
    }
    
    func deleteAthlete(_ athlete: Athlete) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let athleteInContext = context.object(with: athlete.objectID)
                context.delete(athleteInContext)
                return ()
            },
            onSuccess: { _ in
                self.notifyAthleteDataChanged()
            }
        )
    }

    // MARK: - Form Management

    override func resetForm() {
        super.resetForm()
        newAthleteName = ""
        showingAddAthlete = false
    }
    
    // MARK: - Notifications
    
    /// Posts a notification when athlete data changes
    private func notifyAthleteDataChanged() {
        NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
    }
    
    // MARK: - Skill Assignment Management
    
    func loadAthleteSkillAssignments() {
        guard let team = team else { return }
        
        Task {
            await performCoreDataOperation(
                operation: { context in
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
                },
                onSuccess: { assignments in
                    self.athleteSkillAssignments = assignments
                }
            )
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
    
    // MARK: - Analytics Methods
    
    /// Show comprehensive analytics for an athlete
    func showAnalytics(for athlete: Athlete) {
        selectedAthleteForAnalytics = athlete
        showingAnalytics = true
    }
    
    /// Get quick performance summary for an athlete
    func getPerformanceSummary(for athlete: Athlete) -> AthleteQuickStats {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return AthleteQuickStats(totalAttempts: 0, hitRate: 0, averageDeduction: 0, recentForm: "No Data")
        }
        
        let totalAttempts = performances.count
        let hits = performances.filter { $0.statusValue.isHit }.count
        let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
        let totalDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
        let averageDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0
        
        // Determine recent form based on last 5 sessions
        let recentPerformances = performances.sorted { 
            ($0.session?.date ?? Date.distantPast) > ($1.session?.date ?? Date.distantPast)
        }.prefix(min(10, performances.count))
        
        let recentHits = recentPerformances.filter { $0.statusValue.isHit }.count
        let recentHitRate = recentPerformances.count > 0 ? Double(recentHits) / Double(recentPerformances.count) : 0
        
        let recentForm: String
        switch recentHitRate {
        case 0.9...: recentForm = "Excellent"
        case 0.75..<0.9: recentForm = "Good"
        case 0.6..<0.75: recentForm = "Average"
        case 0.4..<0.6: recentForm = "Declining"
        default: recentForm = "Struggling"
        }
        
        return AthleteQuickStats(
            totalAttempts: totalAttempts,
            hitRate: hitRate,
            averageDeduction: averageDeduction,
            recentForm: recentForm
        )
    }
    
    /// Get athlete's primary role based on skill assignments
    func getPrimaryRole(for athlete: Athlete) -> String {
        let assignments = getSkillAssignments(for: athlete)
        
        var stuntCount = 0
        var tumblingCount = 0
        var jumpCount = 0
        
        for assignment in assignments {
            let skillName = assignment.skillName.uppercased()
            if skillName.contains("STUNT") || skillName.contains("CUPIE") || skillName.contains("LIBERTY") {
                stuntCount += 1
            } else if skillName.contains("TUMBLING") || skillName.contains("HANDSPRING") || skillName.contains("FLIP") {
                tumblingCount += 1
            } else if skillName.contains("JUMP") || skillName.contains("TOE TOUCH") {
                jumpCount += 1
            }
        }
        
        if stuntCount > max(tumblingCount, jumpCount) && stuntCount > 0 {
            // Check stunt group positions to determine specific role
            // Use safe relationship access to prevent Core Data crashes
            if CoreDataSafetyUtils.isValidObject(athlete) {
                do {
                    if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsFlyer) > 0 { return "Flyer" }
                    if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsMainBase) > 0 { return "Main Base" }
                    if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsSideBase) > 0 { return "Side Base" }
                    if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsSpotter) > 0 { return "Spotter" }
                } catch {
                    print("Error accessing athlete relationships in AthleteViewModel: \(error)")
                }
            }
            return "Stunt Specialist"
        } else if tumblingCount > max(stuntCount, jumpCount) && tumblingCount > 0 {
            return "Tumbling Specialist"
        } else if jumpCount > max(stuntCount, tumblingCount) && jumpCount > 0 {
            return "Jump Specialist"
        } else {
            return "All-Around"
        }
    }
    
    // MARK: - Category Management
    
    /// Get skills for an athlete by category
    func getSkillsForCategory(_ category: NSManagedObject, for athlete: Athlete) -> [Skill] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category?.objectID == category.objectID
        }
    }
    
    /// Get all categories that an athlete has skills in
    func getCategoriesForAthlete(_ athlete: Athlete) -> [NSManagedObject] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [] }
        let categories = skills.compactMap { $0.category }
        let uniqueCategories = Array(Set(categories.map { $0.objectID }))
            .compactMap { objectID in
                categories.first { $0.objectID == objectID }
            }
        return uniqueCategories
    }
    
    /// Get skill count by category for an athlete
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
    
    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] {
        return CategoryService.shared.getAllCategories()
    }
    
    /// Calculate workload intensity for an athlete (0-1 scale)
    func getWorkloadIntensity(for athlete: Athlete) -> Double {
        let assignments = getSkillAssignments(for: athlete)
        let maxReasonableSkills = 15.0
        return min(Double(assignments.count) / maxReasonableSkills, 1.0)
    }
    
    /// Get athlete's top skills by performance
    func getTopPerformingSkills(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return [] }
        
        // Group by skill name
        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }
        
        return groupedPerformances.compactMap { skillName, skillPerformances in
            let attempts = skillPerformances.count
            guard attempts >= 2 else { return nil } // Only include skills with multiple attempts
            
            let hits = skillPerformances.filter { $0.statusValue.isHit }.count
            let hitRate = Double(hits) / Double(attempts)
            
            return TopSkillPerformance(
                skillName: skillName,
                attempts: attempts,
                hits: hits,
                hitRate: hitRate
            )
        }
        .sorted { $0.hitRate > $1.hitRate }
        .prefix(limit)
        .map { $0 }
    }
    
    /// Get skills that need improvement
    func getSkillsNeedingImprovement(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return [] }
        
        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }
        
        return groupedPerformances.compactMap { skillName, skillPerformances in
            let attempts = skillPerformances.count
            guard attempts >= 3 else { return nil } // Only include skills with multiple attempts
            
            let hits = skillPerformances.filter { $0.statusValue.isHit }.count
            let hitRate = Double(hits) / Double(attempts)
            
            // Only return skills with concerning hit rates
            guard hitRate < 0.7 else { return nil }
            
            return TopSkillPerformance(
                skillName: skillName,
                attempts: attempts,
                hits: hits,
                hitRate: hitRate
            )
        }
        .sorted { $0.hitRate < $1.hitRate } // Worst first
        .prefix(limit)
        .map { $0 }
    }
    
    /// Clear analytics selection
    func clearAnalyticsSelection() {
        selectedAthleteForAnalytics = nil
        showingAnalytics = false
    }
}

// MARK: - Supporting Data Structures

struct SkillAssignment: Identifiable, Hashable {
    let id = UUID()
    let skillId: UUID
    let skillName: String
    let sectionName: String
    let sectionOrder: Int16
    let difficulty: String
    let isSequence: Bool
}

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
