import SwiftUI
import CoreData
import Foundation

// MARK: - Supporting Types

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

struct SkillPerformanceData: Identifiable {
    let id = UUID()
    let skill: Skill
    var athlete: Athlete?
    var status: PerformanceStatus
    var notes: String
    var deduction: Double
    
    init(skill: Skill, athlete: Athlete? = nil) {
        self.skill = skill
        self.athlete = athlete
        self.status = .hit // Default to hit
        self.notes = ""
        self.deduction = 0.0
    }
}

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
    @State private var skillPerformances: [SkillPerformanceData] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingScoringPreview = false
    @State private var attendanceStatuses: [NSManagedObjectID: AttendanceStatus] = [:]
    
    // New mistake reporting system
    @State private var reportedMistakes: [MistakeReport] = []
    @State private var selectedSkillForMistake: Skill?
    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedAthleteForMistake: Athlete?

    private var saveDisabled: Bool {
        isLoading || skillPerformances.isEmpty
    }
    
    private var routine: Routine? {
        team.routine
    }
    
    private var skillsBySection: [String: [Skill]] {
        guard let routine = routine else { return [:] }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        return Dictionary(grouping: skills) { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) ?? "Other"
        }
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
                // Check if skill is tumbling based on section name or skill name
                let sectionName = skill.sectionName?.lowercased() ?? ""
                let skillName = skill.name?.lowercased() ?? ""
                
                return sectionName.contains("tumbling") || 
                       sectionName.contains("tumble") ||
                       skillName.contains("tumbling") ||
                       skillName.contains("tumble") ||
                       skillName.contains("roundoff") ||
                       skillName.contains("back handspring") ||
                       skillName.contains("front handspring") ||
                       skillName.contains("back tuck") ||
                       skillName.contains("front tuck") ||
                       skillName.contains("back walkover") ||
                       skillName.contains("front walkover") ||
                       skillName.contains("cartwheel") ||
                       skillName.contains("aerial") ||
                       skillName.contains("standing") ||
                       skillName.contains("running")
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
                stuntGroupMembers(stuntGroup)
            }
            allAthletes.formUnion(stuntGroupAthletes)
        }
        
        // Filter to only present athletes and sort
        return Array(allAthletes).filter { athlete in
            CoreDataSafetyUtils.isValidObject(athlete) && 
            (attendanceStatuses[athlete.objectID] ?? .present) == .present
        }.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var attemptedSkillsBySection: [(name: String, skills: [Skill])] {
        let sections = skillsBySection.compactMap { entry -> (String, [Skill])? in
            let attempted = entry.value
                .filter { skill in skillPerformances.contains { $0.skill.objectID == skill.objectID } }
                .sorted { lhs, rhs in
                    if lhs.sectionOrder != rhs.sectionOrder {
                        return lhs.sectionOrder < rhs.sectionOrder
                    }
                    return (lhs.name ?? "") < (rhs.name ?? "")
                }
            return attempted.isEmpty ? nil : (entry.key, attempted)
        }

        return sections.sorted { (lhs: (name: String, skills: [Skill]), rhs: (name: String, skills: [Skill])) in
            if lhs.skills.first?.sectionOrder != rhs.skills.first?.sectionOrder {
                return (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0)
            }
            return lhs.name < rhs.name
        }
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
                

                    .textFieldStyle(RoundedBorderTextFieldStyle())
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
                        selectedSkillForMistake = nil
                        selectedAthleteForMistake = nil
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
                                setupSkillPerformances()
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

    private func setupSkillPerformances() {
        guard let routine = routine else { return }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        let existing = Dictionary(uniqueKeysWithValues: skillPerformances.map { ($0.skill.objectID, $0) })

        let attemptedSkills = skills
            .filter { shouldAttemptSkill($0) }
            .sorted { lhs, rhs in
                if lhs.sectionOrder != rhs.sectionOrder {
                    return lhs.sectionOrder < rhs.sectionOrder
                }
                return (lhs.name ?? "") < (rhs.name ?? "")
            }

        skillPerformances = attemptedSkills.map { skill in
            existing[skill.objectID] ?? SkillPerformanceData(skill: skill)
        }
    }

    private func updateSkillPerformance(_ updatedPerformance: SkillPerformanceData) {
        if let index = skillPerformances.firstIndex(where: { $0.skill.objectID == updatedPerformance.skill.objectID }) {
            skillPerformances[index] = updatedPerformance
        }
    }

    private func initializeAttendanceStatuses() {
        var updated: [NSManagedObjectID: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete.objectID] == nil {
                updated[athlete.objectID] = .present
            }
        }
        attendanceStatuses = updated
        setupSkillPerformances()
    }

    private func shouldAttemptSkill(_ skill: Skill) -> Bool {
        // First validate the skill is safe to access
        guard CoreDataSafetyUtils.isValidObject(skill) else {
            print("Warning: Invalid Skill object in shouldAttemptSkill")
            return false
        }
        
        // Safely get assigned athletes
        if let athletesSet = CoreDataSafetyUtils.safeAccessRelationship({
            return skill.athletes as? Set<Athlete>
        }), let unwrappedAthletesSet = athletesSet, !unwrappedAthletesSet.isEmpty {
            let assignedAthletes = Array(unwrappedAthletesSet)
            return assignedAthletes.allSatisfy { athlete in
                CoreDataSafetyUtils.isValidObject(athlete) &&
                (attendanceStatuses[athlete.objectID] ?? .present).isAvailableForAttempt
            }
        }

        // Safely get stunt group athletes
        if let stuntGroups = CoreDataSafetyUtils.safeAccessRelationship({
            return skill.stuntGroups as? Set<StuntGroup>
        }), let unwrappedStuntGroups = stuntGroups, !unwrappedStuntGroups.isEmpty {
            for stuntGroup in unwrappedStuntGroups {
                let groupAthletes = stuntGroupMembers(stuntGroup)
                if !groupAthletes.isEmpty {
                    let allAvailable = groupAthletes.allSatisfy { athlete in
                        CoreDataSafetyUtils.isValidObject(athlete) &&
                        (attendanceStatuses[athlete.objectID] ?? .present).isAvailableForAttempt
                    }
                    if !allAvailable { return false }
                }
            }
        }

        return !presentAthletes.isEmpty
    }

    private func stuntGroupMembers(_ stuntGroup: StuntGroup) -> [Athlete] {
        var athletes: [Athlete] = []
        
        // First validate the stunt group is safe to access
        guard CoreDataSafetyUtils.isValidObject(stuntGroup) else {
            print("Warning: Invalid StuntGroup object")
            return athletes
        }
        
        // Safely extract athletes from stunt group relationships
        let relationshipNames = ["flyer", "mainBase", "sideBase", "frontSpot", "spotter"]
        
        for relationshipName in relationshipNames {
            // Use safe access with error handling
            let value = CoreDataSafetyUtils.safeAccessRelationship {
                return stuntGroup.value(forKey: relationshipName)
            }
            
            // Check if it's an Athlete object
            if let athlete = value as? Athlete {
                // Validate the athlete object is safe to use
                if CoreDataSafetyUtils.isValidObject(athlete) {
                    athletes.append(athlete)
                } else {
                    print("Warning: Invalid Athlete object for \(relationshipName)")
                }
            } else if value != nil {
                print("Warning: Expected Athlete object but got \(type(of: value!)) for \(relationshipName)")
            }
            // nil values are fine, no warning needed
        }

        return athletes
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
        selectedSkillForMistake = nil
        selectedMistakeType = nil
        selectedAthleteForMistake = nil
        
        // Update skill performances
        updateSkillPerformancesFromMistakes()
    }
    
    private func removeMistake(_ mistake: MistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
        updateSkillPerformancesFromMistakes()
    }
    
    private func updateSkillPerformancesFromMistakes() {
        // Convert mistakes to skill performances
        skillPerformances = reportedMistakes.map { mistake in
            var performance = SkillPerformanceData(skill: mistake.skill, athlete: mistake.athlete)
            performance.status = mistake.mistakeType
            performance.deduction = mistake.deduction
            performance.notes = ""
            return performance
        }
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
                skillPerformances: skillPerformances
            )
            
            await MainActor.run {
                isLoading = false
                dismiss()
            }
        }
    }
}

// MARK: - Supporting Views

struct SkillPerformanceRow: View {
    let skill: Skill
    let performance: SkillPerformanceData?
    let athletes: [Athlete]
    let onUpdate: (SkillPerformanceData) -> Void
    
    @State private var localStatus: PerformanceStatus
    @State private var localDeduction: Double
    @State private var localNotes: String
    @State private var localAthlete: Athlete?
    
    init(skill: Skill, performance: SkillPerformanceData?, athletes: [Athlete], onUpdate: @escaping (SkillPerformanceData) -> Void) {
        self.skill = skill
        self.performance = performance
        self.athletes = athletes
        self.onUpdate = onUpdate
        self._localStatus = State(initialValue: performance?.status ?? .hit)
        self._localDeduction = State(initialValue: performance?.deduction ?? 0.0)
        self._localNotes = State(initialValue: performance?.notes ?? "")
        self._localAthlete = State(initialValue: performance?.athlete)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.body)
                        .fontWeight(.medium)
                    
                    Text(skill.difficulty ?? "Unknown Difficulty")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Status buttons
                HStack(spacing: 8) {
                    ForEach(PerformanceStatus.allCases, id: \.self) { status in
                        Button(action: {
                            localStatus = status
                            updatePerformance()
                        }) {
                            Text(status.rawValue)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(localStatus == status ? status.color : Color.gray.opacity(0.2))
                                )
                                .foregroundColor(localStatus == status ? .white : .primary)
                        }
                    }
                }
            }
            
            // Athlete selection (only show for non-hit statuses)
            if localStatus != .hit {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Athlete:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Picker("Select Athlete", selection: $localAthlete) {
                            Text("Team").tag(nil as Athlete?)
                            ForEach(athletes, id: \.self) { athlete in
                                Text(AthleteNameFormatter.displayName(for: athlete, among: athletes)).tag(athlete as Athlete?)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .onChange(of: localAthlete) {
                            updatePerformance()
                        }
                        
                        Spacer()
                    }
                }
                .padding(.top, 4)
            }
            
            // Deduction and notes for non-hit statuses
            if localStatus != .hit {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Deduction:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        TextField("0.0", value: $localDeduction, format: .number)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .frame(width: 60)
                            .onChange(of: localDeduction) {
                                updatePerformance()
                            }
                        
                        Spacer()
                    }
                    
                    TextField("Notes (optional)", text: $localNotes)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .onChange(of: localNotes) {
                            updatePerformance()
                        }
                }
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 4)
    }
    
    private func updatePerformance() {
        var updatedPerformance = SkillPerformanceData(skill: skill, athlete: localAthlete)
        updatedPerformance.status = localStatus
        updatedPerformance.deduction = localDeduction
        updatedPerformance.notes = localNotes
        onUpdate(updatedPerformance)
    }
}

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
