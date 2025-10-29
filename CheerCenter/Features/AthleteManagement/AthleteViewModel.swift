import CoreData
import Foundation
import SwiftUI

@MainActor
final class AthleteViewModel: BaseViewModelImpl {
    @Published var showingAddAthlete = false
    @Published var errorMessage: String?

    private var team: Team?

    lazy var skillAssignmentService: AthleteSkillAssignmentService = {
        AthleteSkillAssignmentService(context: coreDataService.context)
    }()

    func setTeam(_ team: Team) {
        self.team = team
    }

    func prepareForAddAthlete() {
        // Logic to prepare for adding an athlete, if any.
    }

    // MARK: - Data Mutation

    func deleteAthlete(_ athlete: Athlete) async {
        await performBackgroundTask { [weak self] context in
            guard self != nil else { return }
            let athleteInContext = try context.existingObject(with: athlete.objectID)
            context.delete(athleteInContext)
        }
    }

    private func performBackgroundTask(_ operation: @escaping (NSManagedObjectContext) throws -> Void) async {
        let backgroundContext = coreDataService.context.newBackgroundContext()

        await backgroundContext.perform {
            do {
                try operation(backgroundContext)
                if backgroundContext.hasChanges {
                    try backgroundContext.save()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save athlete changes: \(error.localizedDescription)"
                }
            }
        }
    }
}

struct AthleteSkillStats {
    let totalSkills: Int
    let sectionCount: Int
    let sequenceSkills: Int
    var hasSkills: Bool { totalSkills > 0 }
}

struct SkillAssignment {
    let skillName: String
    let difficulty: String
    let sectionName: String
    let sectionOrder: Int16
    let isSequence: Bool
}