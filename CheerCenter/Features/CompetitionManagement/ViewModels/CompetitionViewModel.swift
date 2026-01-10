import Combine
import CoreData
import Foundation
import SwiftUI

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
    @Published var deductions: [DeductionFormData] = []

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

        // setup default score sheets with MAX scores as defaults
        scoreSheets = [
            ScoreSheetFormData(category: .stuntDifficulty, maxScore: 4.5, defaultToMax: true),
            ScoreSheetFormData(category: .stuntDOD, maxScore: 0.8, defaultToMax: true),
            ScoreSheetFormData(category: .stuntMPD, maxScore: 0.7, defaultToMax: true),
            ScoreSheetFormData(category: .stuntExecution, maxScore: 4.0, defaultToMax: true),
            ScoreSheetFormData(category: .stuntDrivers, maxScore: 1.5, defaultToMax: true),
            ScoreSheetFormData(category: .pyramidDifficulty, maxScore: 4.0, defaultToMax: true),
            ScoreSheetFormData(category: .pyramidExecution, maxScore: 4.0, defaultToMax: true),
            ScoreSheetFormData(category: .tossesDifficulty, maxScore: 2.0, defaultToMax: true),
            ScoreSheetFormData(category: .tossesExecution, maxScore: 2.0, defaultToMax: true),
            ScoreSheetFormData(
                category: .standingTumblingDifficulty, maxScore: 3.0, defaultToMax: true),
            ScoreSheetFormData(
                category: .standingTumblingDOD, maxScore: 1.0, defaultToMax: true),
            ScoreSheetFormData(
                category: .standingTumblingExecution, maxScore: 4.0, defaultToMax: true),
            ScoreSheetFormData(
                category: .runningTumblingDifficulty, maxScore: 3.0, defaultToMax: true),
            ScoreSheetFormData(
                category: .runningTumblingDOD, maxScore: 0.5, defaultToMax: true),
            ScoreSheetFormData(
                category: .runningTumblingMPD, maxScore: 0.5, defaultToMax: true),
            ScoreSheetFormData(
                category: .runningTumblingExecution, maxScore: 4.0, defaultToMax: true),
            ScoreSheetFormData(category: .jumpsDifficulty, maxScore: 2.0, defaultToMax: true),
            ScoreSheetFormData(category: .jumpsExecution, maxScore: 2.0, defaultToMax: true),
            ScoreSheetFormData(
                category: .formationsTransitions, maxScore: 2.0, defaultToMax: true),
            ScoreSheetFormData(category: .routineCreativity, maxScore: 2.0, defaultToMax: true),
            ScoreSheetFormData(category: .danceDifficulty, maxScore: 1.0, defaultToMax: true),
            ScoreSheetFormData(category: .danceExecution, maxScore: 1.0, defaultToMax: true),
            ScoreSheetFormData(category: .showmanship, maxScore: 2.0, defaultToMax: true),
        ]
    }

    func prepareForEdit(_ competition: Competition) {
        competitionName = competition.name ?? ""
        competitionDate = competition.date ?? Date()
        competitionLocation = competition.location ?? ""
        eventType = competition.eventTypeEnum
        placement = competition.placement > 0 ? competition.placement : nil
        notes = competition.notes ?? ""
        scoreSheets = competition.scoreSheetsArray.map { ScoreSheetFormData(from: $0) }
        deductions = competition.deductionsArray.map { DeductionFormData(from: $0) }

        // Sort score sheets by display order to maintain consistency
        scoreSheets.sort { $0.category.displayOrder < $1.category.displayOrder }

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
        deductions = []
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

    // MARK: - Team Assets Helper

    var availableAthletes: [Athlete] {
        guard let team = team else { return [] }
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        return athletes.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var availableStuntGroups: [StuntGroup] {
        guard let team = team else { return [] }
        let groups = team.stuntGroups?.allObjects as? [StuntGroup] ?? []
        return groups.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var availableSkills: [Skill] {
        guard let team = team, let routine = team.routine else { return [] }
        let skills = routine.skills?.allObjects as? [Skill] ?? []
        // Sort by section order then name for better organization
        return skills.sorted {
            if $0.sectionOrder != $1.sectionOrder {
                return $0.sectionOrder < $1.sectionOrder
            }
            return ($0.name ?? "") < ($1.name ?? "")
        }
    }

    // MARK: - Deduction Management

    func addDeduction() {
        deductions.append(DeductionFormData())
    }

    func removeDeduction(at index: Int) {
        guard deductions.indices.contains(index) else { return }
        deductions.remove(at: index)
    }

    // MARK: - CRUD Operations

    func saveCompetition() async {
        guard let team = team else { return }

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave {
                    [weak self] backgroundContext in
                    guard let self = self else { return }

                    guard let teamInBackground = backgroundContext.object(with: team.objectID) as? Team else {
                        throw NSError(domain: "CompetitionViewModel", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to get team in background context"])
                    }

                    let competition: Competition
                    if let existing = self.selectedCompetition {
                        guard let existingInBackground = backgroundContext.object(with: existing.objectID) as? Competition else {
                            throw NSError(domain: "CompetitionViewModel", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to get competition in background context"])
                        }
                        competition = existingInBackground

                        // Clear existing score sheets
                        if let existingSheets = competition.scoreSheets as? Set<ScoreSheet> {
                            for sheet in existingSheets {
                                backgroundContext.delete(sheet)
                            }
                        }

                        // Clear existing deductions
                        if let existingDeductions = competition.deductions
                            as? Set<CompetitionDeduction>
                        {
                            for deduction in existingDeductions {
                                backgroundContext.delete(deduction)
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
                        // Deprecated on sheet, but zeroing out to be safe or keep legacy clean
                        sheet.deductions = 0.0
                        sheet.finalScore = sheetData.rawScore  // Deductions are now global
                        sheet.maxScore = sheetData.maxScore
                        sheet.judgeNotes = sheetData.judgeNotes
                        sheet.competition = competition
                    }

                    // Create deductions
                    for deductionData in self.deductions {
                        let deduction = CompetitionDeduction(context: backgroundContext)
                        deduction.id = UUID()
                        deduction.amount = deductionData.amount
                        deduction.performanceStatus = deductionData.performanceStatus
                        deduction.notes = deductionData.notes
                        deduction.groupName = deductionData.groupName  // Legacy/Backup
                        deduction.competition = competition

                        // Set relationships if they exist
                        if let athlete = deductionData.athlete {
                            let athleteInCtx =
                                backgroundContext.object(with: athlete.objectID) as? Athlete
                            deduction.athlete = athleteInCtx
                        }

                        if let group = deductionData.stuntGroup {
                            let groupInCtx =
                                backgroundContext.object(with: group.objectID) as? StuntGroup
                            deduction.stuntGroup = groupInCtx
                        }

                        if let skill = deductionData.skill {
                            let skillInCtx =
                                backgroundContext.object(with: skill.objectID) as? Skill
                            deduction.skill = skillInCtx
                        }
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

    // MARK: - Nested Form Data Models

    struct ScoreSheetFormData: Identifiable {
        let id = UUID()
        var category: ScoreCategory = .stuntDifficulty
        var rawScore: Double = 0.0
        // Deductions deprecated at sheet level
        var deductions: Double = 0.0
        var maxScore: Double = 10.0
        var judgeNotes: String = ""

        var finalScore: Double {
            rawScore  // Deductions are handled globally now
        }

        init() {}

        init(category: ScoreCategory, maxScore: Double, defaultToMax: Bool = false) {
            self.category = category
            self.maxScore = maxScore
            if defaultToMax {
                self.rawScore = maxScore
            }
        }

        init(from scoreSheet: ScoreSheet) {
            category = scoreSheet.categoryEnum
            rawScore = scoreSheet.rawScore
            deductions = scoreSheet.deductions
            maxScore = scoreSheet.maxScore
            judgeNotes = scoreSheet.judgeNotes ?? ""
        }
    }

    struct DeductionFormData: Identifiable {
        let id = UUID()
        var amount: Double = 0.0
        var performanceStatus: PerformanceStatus = .athleteFall
        var notes: String = ""
        var groupName: String = ""  // Keeping for specific notes but might be redundant with stuntGroup
        var athlete: Athlete?
        var stuntGroup: StuntGroup?
        var skill: Skill?
        var isExpanded: Bool = true

        init() {
            // Set default amount for the default status
            amount = PerformanceStatus.athleteFall.recommendedDeduction
        }

        init(from deduction: CompetitionDeduction) {
            amount = deduction.amount
            performanceStatus = deduction.performanceStatus
            notes = deduction.notes ?? ""
            groupName = deduction.groupName ?? ""
            athlete = deduction.athlete
            stuntGroup = deduction.stuntGroup
            skill = deduction.skill
        }
    }

}
