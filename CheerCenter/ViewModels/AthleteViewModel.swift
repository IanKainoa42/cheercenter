import CoreData
import Foundation
import SwiftUI

@MainActor
class AthleteViewModel: BaseViewModelImpl {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""

    private var team: Team?

    private var trimmedAthleteName: String {
        newAthleteName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmitAthlete: Bool {
        !trimmedAthleteName.isEmpty && team != nil && !isLoading
    }

    func setTeam(_ team: Team) {
        self.team = team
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
            }
        )
    }
    
    func deleteAthlete(_ athlete: Athlete) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let athleteInContext = context.object(with: athlete.objectID)
                context.delete(athleteInContext)
                return ()
            }
        )
    }

    // MARK: - Form Management

    override func resetForm() {
        super.resetForm()
        newAthleteName = ""
        showingAddAthlete = false
    }
}
