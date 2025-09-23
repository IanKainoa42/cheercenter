import CoreData
import Foundation
import SwiftUI

@MainActor
class AthleteViewModel: BaseViewModelImpl {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    @Published var athleteSkillAssignments: [UUID: [SkillAssignment]] = [:]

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
