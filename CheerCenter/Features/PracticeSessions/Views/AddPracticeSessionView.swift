import CoreData
import SwiftUI

// MARK: - Essential Types (minimal set to resolve compilation)

struct SkillPerformanceData: Identifiable {
    let id = UUID()
    let skill: NSManagedObject
    var athlete: Athlete?
    var stuntGroup: NSManagedObject?
    var status: PerformanceStatus
    var notes: String
    var deduction: Double
    
    init(skill: NSManagedObject, athlete: NSManagedObject? = nil, stuntGroup: NSManagedObject? = nil, status: PerformanceStatus = .hit, deduction: Double = 0.0, notes: String = "") {
        self.skill = skill
        self.athlete = athlete
        self.stuntGroup = stuntGroup
        self.status = status
        self.deduction = deduction
        self.notes = notes
    }
}

enum AttendanceStatus: String, CaseIterable, Identifiable {
    case present = "Present"
    case missing = "Missing"
    case injured = "Injured"

    var id: String { rawValue }

    var isAvailableForAttempt: Bool {
        switch self {
        case .present: return true
        case .missing, .injured: return false
        }
    }

    var tint: Color {
        switch self {
        case .present: return .green
        case .missing: return .orange
        case .injured: return .red
        }
    }
}

struct MistakeReport: Identifiable {
    let id = UUID()
    let skill: NSManagedObject
    let mistakeType: PerformanceStatus // Should be specific to mistake type, not general PerformanceStatus
    let athlete: NSManagedObject?
    let stuntGroup: NSManagedObject?
    let deduction: Double
    let timestamp: Date
    
    init(skill: NSManagedObject, mistakeType: PerformanceStatus, athlete: NSManagedObject?, stuntGroup: NSManagedObject? = nil) {
        self.skill = skill
        self.mistakeType = mistakeType
        self.athlete = athlete
        self.stuntGroup = stuntGroup // Should be StuntGroup type
        self.deduction = mistakeType.recommendedDeduction
        self.timestamp = Date()
    }
}

extension MistakeReport {
    var attemptKey: AttemptKey {
        if let group = stuntGroup {
            return .group(skill.objectID, group.objectID)
        }
        if let athlete = athlete {
            return .athlete(skill.objectID, athlete.objectID)
        }
        return .team(skill.objectID)
    }
}

enum RunThruType: String, CaseIterable, Identifiable {
    case fullOut = "Full Out"
    case tumblingOnly = "All Tumbling Passes"
    case stuntsOnly = "All Stunts/Tosses/Pyramids"
    case sectionsSelect = "Sections Select"
    var id: String { rawValue }
}

// SkillType enum should be moved to a more central location if used by other features.
enum SkillType {
    case tumbling, stunting, jumping, dancing, other
    
    static func type(for skill: NSManagedObject) -> SkillType {
        let sectionName = skill.value(forKey: "sectionName") as? String ?? ""
        let skillName = skill.value(forKey: "name") as? String ?? ""
        
        if sectionName.lowercased().contains("tumbling") || sectionName.lowercased().contains("tumble") ||
           skillName.lowercased().contains("tumbling") || skillName.lowercased().contains("tumble") ||
           skillName.lowercased().contains("roundoff") || skillName.lowercased().contains("handspring") ||
           skillName.lowercased().contains("tuck") || skillName.lowercased().contains("walkover") ||
           skillName.lowercased().contains("cartwheel") || skillName.lowercased().contains("aerial") ||
           skillName.lowercased().contains("standing") || skillName.lowercased().contains("running") {
            return .tumbling
        } else if sectionName.lowercased().contains("stunt") || sectionName.lowercased().contains("pyramid") {
            return .stunting
        } else if sectionName.lowercased().contains("jump") || sectionName.lowercased().contains("leap") {
            return .jumping
        } else if sectionName.lowercased().contains("dance") || sectionName.lowercased().contains("motion") {
            return .dancing
        } else {
            return .other
        }
    }
}

// This helper function should ideally be in a utility or ViewModel, not directly in a View file.
// It also uses NSManagedObject, which could be more type-safe.
// It should be moved to a more appropriate location, e.g., StuntGroup+Helpers.swift or StuntGroupViewModel.
// For now, I'll update it to be type-safe.
func getStuntGroupMembers(_ group: StuntGroup) -> [Athlete] {
    func getStuntGroupMembers(_ group: NSManagedObject) -> [NSManagedObject] {
        var members: [NSManagedObject] = []
        if let flyer = group.value(forKey: "flyer") as? NSManagedObject { members.append(flyer) }
        if let spotter = group.value(forKey: "spotter") as? NSManagedObject { members.append(spotter) }
        if let mainBase = group.value(forKey: "mainBase") as? NSManagedObject { members.append(mainBase) }
        if let sideBase = group.value(forKey: "sideBase") as? NSManagedObject { members.append(sideBase) }
        if let frontSpot = group.value(forKey: "frontSpot") as? NSManagedObject { members.append(frontSpot) }
        return members
    }
    // MARK: - View Components
    // Note: All view components have been moved to separate extension files
    // to improve code organization and maintainability.
    
    struct AddPracticeSessionView: View {
        @ObservedObject var viewModel: PracticeTrackerViewModel
        @Environment(\.dismiss) private var dismiss
        @Environment(\.managedObjectContext) private var viewContext
        @State private var showingScoringPreview = false
        
        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 24) {
                        // Check if routine exists via ViewModel
                        if viewModel.team?.routine != nil {
                            AddPracticeSessionViewSessionDetails(sessionDate: $viewModel.sessionDate)
                            AddPracticeSessionViewRunThruType(
                                runThruType: $viewModel.runThruType,
                                availableSections: viewModel.availableSections,
                                selectedSections: $viewModel.selectedSections
                            )
                            AddPracticeSessionViewAttendance(
                                athletes: viewModel.teamAthletes,
                                attendanceStatuses: $viewModel.attendanceStatuses
                            )
                            AddPracticeSessionViewMistakeReporting(
                                allSkills: viewModel.allRoutineSkills,
                                attendanceStatuses: $viewModel.attendanceStatuses
                            ) { mistake in
                                if viewModel.canAddMistake(mistake) {
                                    viewModel.reportedMistakes.append(mistake)
                                } else {
                                    viewModel.setError("This mistake has already been reported for this skill/athlete combination.")
                                }
                            }
                            AddPracticeSessionViewReportedMistakes(
                                reportedMistakes: viewModel.reportedMistakes // This is already a @Published property
                            ) { mistake in
                                viewModel.removeMistake(mistake)
                            }
                            
                            if showingScoringPreview {
                                AddPracticeSessionViewScoringPreview(
                                    score: 0.0, // Scoring preview needs to be re-evaluated
                                    guidance: "Scoring guidance will be available when scoring engine is implemented"
                                )
                            }
                        } else {
                            AddPracticeSessionViewEmptyState()
                        }
                    }
                    .padding()
                }
                .navigationTitle("Log Run-thru")
#if os(iOS)
                .navigationBarTitleDisplayMode(.large)
#endif
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                    
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button("Save Run-thru") {
                            Task { await viewModel.saveNewSession() }
                        }
                        .disabled(viewModel.isSavingSession || !viewModel.isFormValid)
                        .fontWeight(.semibold)
                    }
                }
                .onAppear {
                    viewModel.initializeAttendanceStatuses()
                    // scoringEngine.scoreRoutine(for: team) // Scoring engine logic needs review
                }
                .alert("Error", isPresented: $viewModel.showingError) {
                    Button("OK") { viewModel.clearError() }
                } message: {
                    Text(viewModel.errorMessage ?? "An unknown error occurred.")
                }
                .overlay {
                    if viewModel.isSavingSession {
                        LoadingOverlayView(message: "Saving Session...")
                    }
                }
                .onChange(of: viewModel.shouldDismissAddSession) { shouldDismiss in
                    if shouldDismiss { dismiss() }
                }
            }
        }
    }
    
    #Preview {
        let context = PersistenceController.preview.container.viewContext
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Sample Team"
        team.level = 1
        team.createdDate = Date()
        
        let viewModel = PracticeTrackerViewModel(coreDataService: BaseCoreDataService(context: context))
        viewModel.setTeam(team)
        
        return AddPracticeSessionView(viewModel: viewModel)
            .environment(\.managedObjectContext, context)
    }
}
