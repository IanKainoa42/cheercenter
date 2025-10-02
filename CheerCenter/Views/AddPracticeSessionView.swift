import SwiftUI
import CoreData

// MARK: - Supporting Types

/// Represents the performance data for a skill during a practice session
struct SkillPerformanceData: Identifiable {
    let id = UUID()
    let skill: Skill
    var athlete: Athlete?
    var status: PerformanceStatus
    var notes: String
    var deduction: Double
    
    init(skill: Skill, athlete: Athlete? = nil, status: PerformanceStatus = .hit, deduction: Double = 0.0, notes: String = "") {
        self.skill = skill
        self.athlete = athlete
        self.status = status
        self.deduction = deduction
        self.notes = notes
    }
}

/// Represents the category of a skill for filtering purposes
private enum SkillType {
    case tumbling, stunting, jumping, dancing, other
    
    static func type(for skill: Skill) -> SkillType {
        let sectionName = skill.sectionName?.lowercased() ?? ""
        let skillName = skill.name?.lowercased() ?? ""
        
        if sectionName.contains("tumbling") || sectionName.contains("tumble") ||
           skillName.contains("tumbling") || skillName.contains("tumble") ||
           skillName.contains("roundoff") || skillName.contains("handspring") ||
           skillName.contains("tuck") || skillName.contains("walkover") ||
           skillName.contains("cartwheel") || skillName.contains("aerial") ||
           skillName.contains("standing") || skillName.contains("running") {
            return .tumbling
        } else if sectionName.contains("stunt") || sectionName.contains("pyramid") {
            return .stunting
        } else if sectionName.contains("jump") || sectionName.contains("leap") {
            return .jumping
        } else if sectionName.contains("dance") || sectionName.contains("motion") {
            return .dancing
        } else {
            return .other
        }
    }
}

/// Represents the attendance status of an athlete for a practice session
enum AttendanceStatus: String, CaseIterable, Identifiable {
    case present = "Present"
    case missing = "Missing"
    case injured = "Injured"

    var id: String { rawValue }

    var isAvailableForAttempt: Bool {
        switch self {
        case .present:
            return true
        case .missing, .injured:
            return false
        }
    }

    var tint: Color {
        switch self {
        case .present:
            return .green
        case .missing:
            return .orange
        case .injured:
            return .red
        }
    }
}


/// Represents a mistake reported during a practice session
struct MistakeReport: Identifiable {
    let id = UUID()
    let skill: Skill
    let mistakeType: PerformanceStatus
    let athlete: Athlete?
    let deduction: Double
    let timestamp: Date
    
    init(skill: Skill, mistakeType: PerformanceStatus, athlete: Athlete?) {
        self.skill = skill
        self.mistakeType = mistakeType
        self.athlete = athlete
        self.deduction = mistakeType.recommendedDeduction
        self.timestamp = Date()
    }
}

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
    
    // New mistake reporting system
    @State private var reportedMistakes: [MistakeReport] = []
    @State private var selectedSkillForMistake: Skill?
    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedAthleteForMistake: Athlete?

    private var saveDisabled: Bool {
        isLoading
    }
    
    private var routine: Routine? {
        team.routine
    }
    
    private var teamAthletes: [Athlete] {
        let athletes = Array(team.athletes as? Set<Athlete> ?? [])
        return athletes.sorted { lhs, rhs in
            let lhsName = (CoreDataSafetyUtils.safeAccessRelationship { lhs.name } ?? nil) ?? ""
            let rhsName = (CoreDataSafetyUtils.safeAccessRelationship { rhs.name } ?? nil) ?? ""
            return lhsName < rhsName
        }
    }

    private var presentAthletes: [Athlete] {
        teamAthletes.filter { attendanceStatuses[$0.objectID] ?? .present == .present }
    }
    
    private var allRoutineSkills: [Skill] {
        guard let routine = routine else { return [] }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        return skills.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private var mistakeTypes: [PerformanceStatus] {
        PerformanceStatus.allCases.filter { $0 != .hit && $0 != .notAttempted }
    }
    
    private var filteredSkillsForMistakeType: [Skill] {
        guard let mistakeType = selectedMistakeType else { return [] }
        
        let allSkills = allRoutineSkills
        
        // For athlete falls, only show tumbling skills
        if mistakeType == .athleteFall || mistakeType == .majorAthleteFall {
            return allSkills.filter { skill in
                SkillType.type(for: skill) == .tumbling
            }
        }
        
        // For other mistake types, show all skills
        return allSkills
    }
    
    private var athletesForSelectedSkill: [Athlete] {
        guard let selectedSkill = selectedSkillForMistake else { return [] }
        
        // First validate the skill is safe to access
        guard CoreDataSafetyUtils.isValidObject(selectedSkill) else {
            print("Warning: Invalid Skill object")
            return []
        }
        
        var allAthletes: Set<Athlete> = []
        
        // Safely get athletes directly assigned to this skill
        if let athletesSet = CoreDataSafetyUtils.safeAccessRelationship({
            return selectedSkill.athletes as? Set<Athlete>
        }), let unwrappedAthletesSet = athletesSet {
            allAthletes.formUnion(unwrappedAthletesSet)
        }
        
        // Safely get athletes from stunt groups assigned to this skill
        if let stuntGroupsSet = CoreDataSafetyUtils.safeAccessRelationship({
            return selectedSkill.stuntGroups as? Set<StuntGroup>
        }), let unwrappedStuntGroupsSet = stuntGroupsSet {
            let stuntGroupAthletes = unwrappedStuntGroupsSet.flatMap { stuntGroup in
                getStuntGroupMembers(stuntGroup)
            }
            allAthletes.formUnion(stuntGroupAthletes)
        }
        
        // Filter to only present athletes and sort
        return Array(allAthletes).filter { athlete in
            CoreDataSafetyUtils.isValidObject(athlete) && 
            (attendanceStatuses[athlete.objectID] ?? .present) == .present
        }.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if routine != nil {
                        sessionDetailsCard
                        attendanceCard
                        mistakeReportingCard
                        reportedMistakesCard
                        
                        if showingScoringPreview {
                            scoringPreviewCard
                        }
                    } else {
                        noRoutineCard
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
    
    private var sessionDetailsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Run-thru Details")
                .font(.title2)
                .fontWeight(.semibold)
            
            VStack(spacing: 16) {
                DatePicker("Date", selection: $sessionDate, displayedComponents: [.date])
                    .datePickerStyle(.compact)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
    
    private var scoringPreviewCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Routine Scoring")
                .font(.headline)
            
            if let score = scoringEngine.currentScore {
                
                HStack {
                    VStack(alignment: .leading) {
                        Text("Current Score")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("\(score.totalScore, specifier: "%.1f")")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Percentage")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("\(score.overallPercentage, specifier: "%.1f")%")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(score.overallPercentage >= 80 ? .green : score.overallPercentage >= 60 ? .orange : .red)
                    }
                }
                
                if !scoringEngine.scoringGuidance.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Coaching Focus")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        ForEach(scoringEngine.scoringGuidance, id: \.category) { guidance in
                            Text(guidance.message)
                                .font(.caption)
                                .padding(.vertical, 2)
                        }
                        .font(.body)
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
    
    private var mistakeReportingCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Report Mistakes")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Select skills that had issues during this run-thru")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                // Mistake Type Selection (first)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Type of mistake:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Picker("Mistake Type", selection: $selectedMistakeType) {
                        Text("Choose mistake type...").tag(nil as PerformanceStatus?)
                        ForEach(mistakeTypes, id: \.self) { mistakeType in
                            HStack {
                                Text(mistakeType.rawValue)
                                Spacer()
                                Text("\(mistakeType.recommendedDeduction, specifier: "%.2f") pts")
                                    .foregroundColor(.secondary)
                            }
                            .tag(mistakeType as PerformanceStatus?)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onChange(of: selectedMistakeType) { oldValue, newValue in
                        // Reset skill and athlete selections when mistake type changes
                        resetMistakeSelections()
                    }
                }
                
                // Skill Selection (only show if mistake type is selected)
                if selectedMistakeType != nil {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Skill with mistake:")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Picker("Select Skill", selection: $selectedSkillForMistake) {
                            Text("Choose a skill...").tag(nil as Skill?)
                            ForEach(filteredSkillsForMistakeType, id: \.objectID) { skill in
                                Text(skill.name ?? "Unknown Skill").tag(skill as Skill?)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onChange(of: selectedSkillForMistake) { oldValue, newValue in
                            // Reset athlete selection when skill changes
                            selectedAthleteForMistake = nil
                        }
                    }
                }
                
                // Athlete Selection (only show if skill is selected)
                if selectedSkillForMistake != nil {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Athlete who performed the skill:")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Picker("Athlete", selection: $selectedAthleteForMistake) {
                            Text("Choose athlete...").tag(nil as Athlete?)
                            ForEach(athletesForSelectedSkill, id: \.objectID) { athlete in
                                Text(AthleteNameFormatter.displayName(for: athlete, among: athletesForSelectedSkill)).tag(athlete as Athlete?)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                
                // Add Mistake Button
                if selectedSkillForMistake != nil && selectedMistakeType != nil {
                    Button(action: addMistake) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Mistake")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
    
    private var reportedMistakesCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Reported Mistakes")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if !reportedMistakes.isEmpty {
                    Text("\(reportedMistakes.count) mistake\(reportedMistakes.count == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            if reportedMistakes.isEmpty {
                Text("No mistakes reported yet. All skills are considered hits unless reported.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(reportedMistakes) { mistake in
                        MistakeRow(mistake: mistake) {
                            removeMistake(mistake)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
    
    private var noRoutineCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            
            Text("No Routine Found")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("This team doesn't have a routine set up yet. Please create a routine before recording practice sessions.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }

    private var attendanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Attendance")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Mark who is present for this run-thru")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if teamAthletes.isEmpty {
                Text("No athletes on this team yet.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                    ForEach(teamAthletes, id: \.objectID) { athlete in
                        AttendanceRow(
                            athlete: athlete,
                            status: attendanceStatuses[athlete.objectID] ?? .present,
                            onStatusChange: { newStatus in
                                attendanceStatuses[athlete.objectID] = newStatus
                            }
                        )
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }

    private func initializeAttendanceStatuses() {
        var updated: [NSManagedObjectID: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete.objectID] == nil {
                updated[athlete.objectID] = .present
            }
        }
        attendanceStatuses = updated
    }

    /// Reset all mistake selection states to nil
    private func resetMistakeSelections() {
        selectedSkillForMistake = nil
        selectedMistakeType = nil
        selectedAthleteForMistake = nil
    }

    private func addMistake() {
        guard let skill = selectedSkillForMistake,
              let mistakeType = selectedMistakeType else { return }
        
        let mistake = MistakeReport(
            skill: skill,
            mistakeType: mistakeType,
            athlete: selectedAthleteForMistake
        )
        
        reportedMistakes.append(mistake)
        
        // Reset selections for next mistake
        resetMistakeSelections()
    }
    
    private func removeMistake(_ mistake: MistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
    }
    
    
    private func saveSession() {
        guard routine != nil else { return }

        isLoading = true
        errorMessage = nil
        
        Task {
            await viewModel.createSession(
                for: team,
                context: viewContext,
                sessionDate: sessionDate,
                skillPerformances: reportedMistakes.map { mistake in
                    SkillPerformanceData(
                        skill: mistake.skill,
                        athlete: mistake.athlete,
                        status: mistake.mistakeType,
                        deduction: mistake.deduction,
                        notes: ""
                    )
                }
            )
            
            await MainActor.run {
                isLoading = false
                dismiss()
            }
        }
    }
    
    // MARK: - Helper Functions
    
    /// Gets all athletes from a stunt group
    private func getStuntGroupMembers(_ stuntGroup: StuntGroup) -> [Athlete] {
        var members: [Athlete] = []
        
        if let flyer = stuntGroup.flyer {
            members.append(flyer)
        }
        if let spotter = stuntGroup.spotter {
            members.append(spotter)
        }
        if let mainBase = stuntGroup.mainBase {
            members.append(mainBase)
        }
        if let sideBase = stuntGroup.sideBase {
            members.append(sideBase)
        }
        if let frontSpot = stuntGroup.frontSpot {
            members.append(frontSpot)
        }
        
        return members
    }
}

// MARK: - Supporting Views

/// A view that displays an athlete's attendance status with a segmented control
struct AttendanceRow: View {
    let athlete: Athlete
    let status: AttendanceStatus
    let onStatusChange: (AttendanceStatus) -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(AthleteNameFormatter.shortName(for: athlete))
                .font(.subheadline)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .accessibilityLabel(AthleteNameFormatter.shortName(for: athlete))

            Picker("Status", selection: Binding(
                get: { status },
                set: { newValue in onStatusChange(newValue) }
            )) {
                ForEach(AttendanceStatus.allCases) { option in
                    Text(option.rawValue)
                        .tag(option)
                }
            }
            .pickerStyle(.segmented)
            .tint(status.tint)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.tertiarySystemBackground))
        )
    }
}

/// A view that displays a reported mistake with details and removal option
struct MistakeRow: View {
    let mistake: MistakeReport
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(mistake.skill.name ?? "Unknown Skill")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(mistake.mistakeType.rawValue)
                    .font(.caption)
                    .foregroundColor(mistake.mistakeType.color)
                
                if let athlete = mistake.athlete {
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(mistake.deduction, specifier: "%.2f") pts")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.red)
                
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                        .font(.title3)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.tertiarySystemBackground))
        )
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
