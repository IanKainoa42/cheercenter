import CoreData
import Foundation
import SwiftUI

// MARK: - Essential Types (minimal set to resolve compilation)

struct SkillPerformanceData: Identifiable {
    let id = UUID()
    let skill: NSManagedObject
    var athlete: NSManagedObject?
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
    let mistakeType: PerformanceStatus
    let athlete: NSManagedObject?
    let stuntGroup: NSManagedObject?
    let deduction: Double
    let timestamp: Date
    
    init(skill: NSManagedObject, mistakeType: PerformanceStatus, athlete: NSManagedObject?, stuntGroup: NSManagedObject? = nil) {
        self.skill = skill
        self.mistakeType = mistakeType
        self.athlete = athlete
        self.stuntGroup = stuntGroup
        self.deduction = mistakeType.recommendedDeduction
        self.timestamp = Date()
    }
}

enum RunThruType: String, CaseIterable, Identifiable {
    case fullOut = "Full Out"
    case tumblingOnly = "All Tumbling Passes"
    case stuntsOnly = "All Stunts/Tosses/Pyramids"
    case sectionsSelect = "Sections Select"

    var id: String { rawValue }
}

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

// LocalSkillsData removed - functionality integrated into SkillType enum

// RoutineScoringEngine moved to Scoring/Data/RoutineScoringEngine.swift to avoid duplication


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
    
    private var routine: NSManagedObject? {
        team.value(forKey: "routine") as? NSManagedObject
    }
    
    private var teamAthletes: [NSManagedObject] {
        let athletes = team.value(forKey: "athletes") as? NSSet ?? NSSet()
        let athletesArray = athletes.allObjects.compactMap { $0 as? NSManagedObject }
        return athletesArray.sorted { lhs, rhs in
            let lhsName = lhs.value(forKey: "name") as? String ?? ""
            let rhsName = rhs.value(forKey: "name") as? String ?? ""
            return lhsName < rhsName
        }
    }

    private var allRoutineSkills: [NSManagedObject] {
        guard let routine = routine else { return [] }
        let skills = routine.value(forKey: "skills") as? NSSet ?? NSSet()
        let skillsArray = skills.allObjects.compactMap { $0 as? NSManagedObject }
        return skillsArray.sorted { lhs, rhs in
            let lhsName = lhs.value(forKey: "name") as? String ?? ""
            let rhsName = rhs.value(forKey: "name") as? String ?? ""
            return lhsName < rhsName
        }
    }
    
    private var availableSections: [String] {
        let names = allRoutineSkills.compactMap { skill in
            skill.value(forKey: "sectionName") as? String
        }.map { $0.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) }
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
                                if canAddMistake(mistake) {
                                    reportedMistakes.append(mistake)
                                } else {
                                    errorMessage = "This mistake has already been reported for this skill/athlete combination."
                                    showingErrorAlert = true
                                }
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
                                score: scoringEngine.currentScore?.totalScore ?? 0.0,
                                guidance: scoringEngine.scoringGuidance.first?.message ?? "No guidance available"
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
                    Button(showingScoringPreview ? "Hide Score" : "Show Score") {
                        showingScoringPreview.toggle()
                    }

                    Button("Save Run-thru") {
                        saveSession()
                    }
                    .disabled(saveDisabled)
                    .fontWeight(.semibold)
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
    
    private func canAddMistake(_ newMistake: MistakeReport) -> Bool {
        // Prevent duplicate mistakes for the same skill/athlete/group combination
        return !reportedMistakes.contains { existingMistake in
            existingMistake.skill.objectID == newMistake.skill.objectID &&
            existingMistake.athlete?.objectID == newMistake.athlete?.objectID &&
            existingMistake.stuntGroup?.objectID == newMistake.stuntGroup?.objectID
        }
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

    private func isIncluded(_ skill: NSManagedObject) -> Bool {
        switch runThruType {
        case .fullOut:
            return true
        case .tumblingOnly:
            return SkillType.type(for: skill) == .tumbling
        case .stuntsOnly:
            return isBuildingSkill(skill)
        case .sectionsSelect:
            let section = skill.value(forKey: "sectionName") as? String ?? ""
            return selectedSections.contains(section)
        }
    }

    private func isBuildingSkill(_ skill: NSManagedObject) -> Bool {
        let skillType = SkillType.type(for: skill)
        return skillType == .stunting
    }

    private func athleteIsPresent(_ athlete: NSManagedObject) -> Bool {
        attendanceStatuses[athlete.objectID] == AttendanceStatus.present
    }

    private func groupIsAvailable(_ group: NSManagedObject) -> Bool {
        getStuntGroupMembers(group).allSatisfy { athleteIsPresent($0) }
    }

    private func buildAttemptedPerformances() -> [AttemptKey: SkillPerformanceData] {
        var result: [AttemptKey: SkillPerformanceData] = [:]
        for skill in allRoutineSkills where isIncluded(skill) {
            if isBuildingSkill(skill) {
                if let groups = skill.value(forKey: "stuntGroups") as? NSSet, groups.count > 0 {
                    for group in groups.compactMap({ $0 as? NSManagedObject }) where groupIsAvailable(group) {
                        let key = AttemptKey.group(skill.objectID, group.objectID)
                        result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: group, status: PerformanceStatus.hit, deduction: 0, notes: "")
                    }
                } else {
                    // Team-level building skill
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: nil, status: PerformanceStatus.hit, deduction: 0, notes: "")
                }
            } else {
                if let athletes = skill.value(forKey: "athletes") as? NSSet, athletes.count > 0 {
                    for athlete in athletes.compactMap({ $0 as? NSManagedObject }) where athleteIsPresent(athlete) {
                        let key = AttemptKey.athlete(skill.objectID, athlete.objectID)
                        result[key] = SkillPerformanceData(skill: skill, athlete: athlete, stuntGroup: nil, status: PerformanceStatus.hit, deduction: 0, notes: "")
                    }
                } else {
                    // Team level skill
                    let key = AttemptKey.team(skill.objectID)
                    result[key] = SkillPerformanceData(skill: skill, athlete: nil, stuntGroup: nil, status: PerformanceStatus.hit, deduction: 0, notes: "")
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
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    return AddPracticeSessionView(team: team)
        .environmentObject(PracticeSessionViewModel())
        .environment(\.managedObjectContext, context)
}
