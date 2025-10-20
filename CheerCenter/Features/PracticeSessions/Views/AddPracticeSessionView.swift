import CoreData
import SwiftUI

struct AddPracticeSessionView: View {
    let team: Team
    @EnvironmentObject var viewModel: PracticeSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @State private var sessionDate = Date()
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingErrorAlert = false
    @State private var showingScoringPreview = false
    @State private var attendanceStatuses: [NSManagedObjectID: AttendanceStatus] = [:]
    @State private var runThruType: RunThruType = .fullOut
    @State private var selectedSections: Set<String> = []
    
    // New mistake reporting system
    @State private var reportedMistakes: [MistakeReport] = []

    private var saveDisabled: Bool {
        isLoading
    }
    
    private var routine: Routine? {
        team.routine
    }
    
    private var teamAthletes: [Athlete] {
        let athletes = Array(team.athletes as? Set<Athlete> ?? [])
        return athletes.sorted { lhs, rhs in
            let lhsName = lhs.name ?? ""
            let rhsName = rhs.name ?? ""
            return lhsName < rhsName
        }
    }

    private var allRoutineSkills: [Skill] {
        guard let routine = routine else { return [] }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        return skills.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private var availableSections: [String] {
        let names = allRoutineSkills.compactMap { $0.sectionName?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) }
        let unique = Array(Set(names.filter { !$0.isEmpty }))
        return unique.sorted()
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if routine != nil {
                        AddPracticeSessionViewSessionDetails(sessionDate: $sessionDate)
                        AddPracticeSessionViewRunThruType(
                            runThruType: $runThruType,
                            availableSections: availableSections,
                            selectedSections: $selectedSections
                        )
                        AddPracticeSessionViewAttendance(
                            athletes: teamAthletes,
                            attendanceStatuses: $attendanceStatuses
                        )
                        AddPracticeSessionViewMistakeReporting(
                            allSkills: allRoutineSkills,
                            attendanceStatuses: $attendanceStatuses,
                            onAdd: { mistake in
                                reportedMistakes.append(mistake)
                            }
                        )
                        AddPracticeSessionViewReportedMistakes(
                            reportedMistakes: reportedMistakes,
                            onRemove: { mistake in
                                removeMistake(mistake)
                            }
                        )
                        
                        if showingScoringPreview {
                            AddPracticeSessionViewScoringPreview(
                                score: scoringEngine.currentScore,
                                guidance: scoringEngine.scoringGuidance
                            )
                        }
                    } else {
                        AddPracticeSessionViewEmptyState()
                    }
                }
                .padding()
            }
            .navigationTitle("Log Run-thru")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save Run-thru") {
                        saveSession()
                    }
                    .disabled(saveDisabled)
                    .fontWeight(.semibold)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(showingScoringPreview ? "Hide Score" : "Show Score") {
                        showingScoringPreview.toggle()
                    }
                }
            }
            .onAppear {
                initializeAttendanceStatuses()
                scoringEngine.scoreRoutine(for: team)
            }
            .alert("Error", isPresented: $showingErrorAlert) {
                Button("OK") {
                    errorMessage = nil
                    showingErrorAlert = false
                }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func initializeAttendanceStatuses() {
        var updated: [NSManagedObjectID: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete.objectID] == nil {
                updated[athlete.objectID] = AttendanceStatus.present
            }
        }
        attendanceStatuses = updated
    }

    private func removeMistake(_ mistake: MistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
    }
    
    private func saveSession() {
        guard routine != nil else { return }

        isLoading = true
        errorMessage = nil
        
        Task {
            let allAttempted = buildAttemptedPerformances()
            let merged = applyMistakes(allAttempted: allAttempted, mistakes: reportedMistakes)

            await viewModel.createSession(
                for: team,
                context: viewContext,
                sessionDate: sessionDate,
                skillPerformances: merged
            )
            
            await MainActor.run {
                isLoading = false
                dismiss()
            }
        }
    }
    
    // MARK: - Attempt building
    private enum AttemptKey: Hashable {
        case team(NSManagedObjectID)
        case athlete(NSManagedObjectID, NSManagedObjectID) // skill, athlete
        case group(NSManagedObjectID, NSManagedObjectID)   // skill, stuntGroup
    }

    private func isIncluded(_ skill: Skill) -> Bool {
        switch runThruType {
        case .fullOut:
            return true
        case .tumblingOnly:
            return SkillType.type(for: skill) == .tumbling
        case .stuntsOnly:
            return isBuildingSkill(skill)
        case .sectionsSelect:
            let section = skill.sectionName ?? ""
            return selectedSections.contains(section)
        }
    }

    private func isBuildingSkill(_ skill: Skill) -> Bool {
        let name = skill.name ?? ""
        let section = skill.sectionName ?? ""
        return OfficialSkillsData.shared.isStuntSkill(name) ||
               OfficialSkillsData.shared.isTossSkill(name) ||
               section.lowercased().contains("pyramid")
    }

    private func athleteIsPresent(_ athlete: Athlete) -> Bool {
        attendanceStatuses[athlete.objectID] == AttendanceStatus.present
    }

    private func groupIsAvailable(_ group: StuntGroup) -> Bool {
        getStuntGroupMembers(group).allSatisfy { athleteIsPresent($0) }
    }

    private func buildAttemptedPerformances() -> [AttemptKey: SkillPerformanceData] {
        var result: [AttemptKey: SkillPerformanceData] = [:]
        for skill in allRoutineSkills where isIncluded(skill) {
            if isBuildingSkill(skill) {
                if let groups = skill.stuntGroups as? Set<StuntGroup>, !groups.isEmpty {
                    for group in groups where groupIsAvailable(group) {
                        let key = AttemptKey.group(skill.objectID, group.objectID)
                        result[key] = SkillPerformanceData(skill: skill, athlete: nil as Athlete?, stuntGroup: group, status: PerformanceStatus.hit, deduction: 0, notes: "")
                    }
                } else {
                    // Team-level building skill
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil as Athlete?, stuntGroup: nil as StuntGroup?, status: PerformanceStatus.hit, deduction: 0, notes: "")
                }
            } else {
                if let athletes = skill.athletes as? Set<Athlete>, !athletes.isEmpty {
                    for athlete in athletes where athleteIsPresent(athlete) {
                        let key = AttemptKey.athlete(skill.objectID, athlete.objectID)
                        result[key] = SkillPerformanceData(skill: skill, athlete: athlete, stuntGroup: nil as StuntGroup?, status: PerformanceStatus.hit, deduction: 0, notes: "")
                    }
                } else {
                    // Team level skill
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil as Athlete?, stuntGroup: nil as StuntGroup?, status: PerformanceStatus.hit, deduction: 0, notes: "")
                }
            }
        }
        return result
    }

    private func applyMistakes(allAttempted: [AttemptKey: SkillPerformanceData], mistakes: [MistakeReport]) -> [SkillPerformanceData] {
        var merged = allAttempted

        func key(for mistake: MistakeReport) -> AttemptKey {
            if let group = mistake.stuntGroup {
                return .group(mistake.skill.objectID, group.objectID)
            }
            if let athlete = mistake.athlete {
                return .athlete(mistake.skill.objectID, athlete.objectID)
            }
            return .team(mistake.skill.objectID)
        }

        for mistake in mistakes {
            let k = key(for: mistake)
            let base = merged[k] ?? SkillPerformanceData(skill: mistake.skill, athlete: mistake.athlete, stuntGroup: mistake.stuntGroup, status: PerformanceStatus.hit)
            var updated = base
            updated.status = mistake.mistakeType
            updated.deduction = mistake.deduction
            merged[k] = updated
        }

        return Array(merged.values)
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    return AddPracticeSessionView(team: team)
        .environmentObject(PracticeSessionViewModel())
        .environment(\.managedObjectContext, context)
}
