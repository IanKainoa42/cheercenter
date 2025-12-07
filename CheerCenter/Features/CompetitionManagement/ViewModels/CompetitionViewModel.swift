import Combine
import CoreData
import Foundation

@MainActor
final class CompetitionViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()

    // MARK: - Published Properties
    @Published var showingAddCompetition = false
    @Published var showingCompetitionDetail = false
    @Published var selectedCompetition: Competition?
    @Published var competitionPendingDeletion: Competition?
    @Published var showingDeleteAlert = false

    // MARK: - Form Properties
    @Published var competitionName = ""
    @Published var competitionDate = Date()
    @Published var competitionLocation = ""
    @Published var eventType: EventType = .competition
    @Published var placement: Int16?
    @Published var notes = ""
    @Published var scoreSheets: [ScoreSheetFormData] = []

    // MARK: - Dependencies
    private let coreDataService: BaseCoreDataService
    private(set) var team: Team?
    private var context: NSManagedObjectContext { coreDataService.context }

    // MARK: - Validation Constants
    static let maxNameLength = 100
    static let maxLocationLength = 200
    static let maxNotesLength = 500

    // MARK: - Initialization

    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
    }

    func setTeam(_ team: Team) {
        self.team = team
    }

    // MARK: - Form Management

    func prepareForNewCompetition() {
        resetForm()
        showingAddCompetition = true
    }

    func prepareForEdit(_ competition: Competition) {
        competitionName = competition.name ?? ""
        competitionDate = competition.date ?? Date()
        competitionLocation = competition.location ?? ""
        eventType = competition.eventTypeEnum
        placement = competition.placement > 0 ? competition.placement : nil
        notes = competition.notes ?? ""
        scoreSheets = competition.scoreSheetsArray.map { ScoreSheetFormData(from: $0) }
        selectedCompetition = competition
        showingAddCompetition = true
    }

    func resetForm() {
        competitionName = ""
        competitionDate = Date()
        competitionLocation = ""
        eventType = .competition
        placement = nil
        notes = ""
        scoreSheets = []
        selectedCompetition = nil
        showingAddCompetition = false
    }

    // MARK: - Validation

    var isFormValid: Bool {
        validateForm().isEmpty
    }

    func validateForm() -> [String] {
        var errors: [String] = []

        if competitionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("Competition name is required")
        }

        if competitionName.count > Self.maxNameLength {
            errors.append("Name cannot exceed \(Self.maxNameLength) characters")
        }

        if competitionLocation.count > Self.maxLocationLength {
            errors.append("Location cannot exceed \(Self.maxLocationLength) characters")
        }

        if notes.count > Self.maxNotesLength {
            errors.append("Notes cannot exceed \(Self.maxNotesLength) characters")
        }

        return errors
    }

    // MARK: - Score Sheet Management

    func addScoreSheet() {
        scoreSheets.append(ScoreSheetFormData())
    }

    func removeScoreSheet(at index: Int) {
        guard scoreSheets.indices.contains(index) else { return }
        scoreSheets.remove(at: index)
    }

    // MARK: - CRUD Operations

    func saveCompetition() async {
        guard let team = team else { return }

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave {
                    [weak self] backgroundContext in
                    guard let self = self else { return }

                    let teamInBackground = backgroundContext.object(with: team.objectID) as! Team

                    let competition: Competition
                    if let existing = self.selectedCompetition {
                        competition =
                            backgroundContext.object(with: existing.objectID) as! Competition
                        // Clear existing score sheets
                        if let existingSheets = competition.scoreSheets as? Set<ScoreSheet> {
                            for sheet in existingSheets {
                                backgroundContext.delete(sheet)
                            }
                        }
                    } else {
                        competition = Competition(context: backgroundContext)
                        competition.id = UUID()
                        competition.team = teamInBackground
                    }

                    competition.name = self.competitionName.trimmingCharacters(
                        in: .whitespacesAndNewlines)
                    competition.date = self.competitionDate
                    competition.location = self.competitionLocation.trimmingCharacters(
                        in: .whitespacesAndNewlines)
                    competition.eventType = self.eventType.rawValue
                    competition.placement = self.placement ?? 0
                    competition.notes = self.notes.trimmingCharacters(in: .whitespacesAndNewlines)

                    // Create score sheets
                    for sheetData in self.scoreSheets {
                        let sheet = ScoreSheet(context: backgroundContext)
                        sheet.id = UUID()
                        sheet.categoryName = sheetData.category.rawValue
                        sheet.rawScore = sheetData.rawScore
                        sheet.deductions = sheetData.deductions
                        sheet.finalScore = sheetData.rawScore - sheetData.deductions
                        sheet.maxScore = sheetData.maxScore
                        sheet.judgeNotes = sheetData.judgeNotes
                        sheet.competition = competition
                    }
                }
            },
            onSuccess: {
                self.resetForm()
            })
    }

    func deleteCompetition(_ competition: Competition) async throws {
        try await coreDataService.performInBackgroundAndSave { backgroundContext in
            let competitionToDelete = backgroundContext.object(with: competition.objectID)
            backgroundContext.delete(competitionToDelete)
        }
    }
}

// MARK: - Score Sheet Form Data

struct ScoreSheetFormData: Identifiable {
    let id = UUID()
    var category: ScoreCategory = .stunts
    var rawScore: Double = 0.0
    var deductions: Double = 0.0
    var maxScore: Double = 10.0
    var judgeNotes: String = ""

    var finalScore: Double {
        rawScore - deductions
    }

    init() {}

    init(from scoreSheet: ScoreSheet) {
        category = scoreSheet.categoryEnum
        rawScore = scoreSheet.rawScore
        deductions = scoreSheet.deductions
        maxScore = scoreSheet.maxScore
        judgeNotes = scoreSheet.judgeNotes ?? ""
    }
}
