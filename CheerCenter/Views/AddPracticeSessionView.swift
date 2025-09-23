import SwiftUI
import CoreData

// MARK: - Supporting Types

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

struct AddPracticeSessionView: View {
    let team: Team
    @EnvironmentObject var viewModel: PracticeSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @State private var sessionDate = Date()
    @State private var focus = ""
    @State private var notes = ""
    @State private var skillPerformances: [SkillPerformanceData] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingScoringPreview = false

    private var saveDisabled: Bool {
        isLoading || skillPerformances.isEmpty
    }
    
    private var routine: Routine? {
        team.routine
    }
    
    private var skillsBySection: [String: [Skill]] {
        guard let routine = routine else { return [:] }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        return Dictionary(grouping: skills) { $0.sectionName ?? "Other" }
    }
    
    private var teamAthletes: [Athlete] {
        Array(team.athletes as? Set<Athlete> ?? [])
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if routine != nil {
                        sessionDetailsCard
                        
                        if showingScoringPreview {
                            scoringPreviewCard
                        }
                        
                        skillsPerformanceCard
                    } else {
                        noRoutineCard
                    }
                }
                .padding()
            }
            .navigationTitle("Add Run-thru")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveSession()
                    }
                    .disabled(saveDisabled)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(showingScoringPreview ? "Hide Scoring" : "Show Scoring") {
                        showingScoringPreview.toggle()
                    }
                }
            }
            .onAppear {
                setupSkillPerformances()
                scoringEngine.scoreRoutine(for: team)
            }
        }
    }
    
    private var sessionDetailsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Session Details")
                .font(.headline)
            
            VStack(spacing: 12) {
                DatePicker("Run-thru Date", selection: $sessionDate, displayedComponents: [.date, .hourAndMinute])
                
                TextField("Focus Area", text: $focus)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.headline)
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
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
    
    private var skillsPerformanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Skill Performance")
                .font(.headline)
            
            Text("Tap skills to mark as miss, absent, or injured. Skills without marks are recorded as hits.")
                .font(.caption)
                .foregroundColor(.secondary)
            
            ForEach(Array(skillsBySection.keys.sorted()), id: \.self) { sectionName in
                VStack(alignment: .leading, spacing: 8) {
                    Text(sectionName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    ForEach(skillsBySection[sectionName] ?? [], id: \.self) { skill in
                        SkillPerformanceRow(
                            skill: skill,
                            performance: skillPerformances.first { $0.skill == skill },
                            athletes: teamAthletes,
                            onUpdate: { updatedPerformance in
                                updateSkillPerformance(updatedPerformance)
                            }
                        )
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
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
    
    private func setupSkillPerformances() {
        guard let routine = routine else { return }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        skillPerformances = skills.map { SkillPerformanceData(skill: $0) }
    }
    
    private func updateSkillPerformance(_ updatedPerformance: SkillPerformanceData) {
        if let index = skillPerformances.firstIndex(where: { $0.skill == updatedPerformance.skill }) {
            skillPerformances[index] = updatedPerformance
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
                focus: focus,
                notes: notes,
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
                                Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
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