import SwiftUI
import CoreData
import Foundation

struct PracticeSessionDetailView: View {
    @ObservedObject var session: PracticeSession
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var selectedSkillForAssignment: Skill?
    @State private var showingAssignmentSheet = false

    // Cached analytics to avoid recomputing expensive operations
    @State private var cachedRecords: [SkillPerformanceRecord] = []
    @State private var cachedTotals: PracticeAnalytics.Totals?
    @State private var cachedSkillSummaries: [PracticeAnalytics.SkillSummary] = []
    @State private var isLoadingAnalytics = false
    
    // Task cancellation for async operations
    @State private var analyticsTask: Task<Void, Never>?
    
    private var sessionRecords: [SkillPerformanceRecord] {
        return cachedRecords
    }

    private var totals: PracticeAnalytics.Totals {
        return cachedTotals ?? PracticeAnalytics.Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0)
    }

    private var skillSummaries: [PracticeAnalytics.SkillSummary] {
        return cachedSkillSummaries
    }

    @State private var groupedSkills: [(name: String, skills: [Skill])] = []

    private var archivedPerformances: [SkillPerformance] {
        (session.performances as? Set<SkillPerformance> ?? [])
            .filter { $0.skill == nil }
            .sorted { $0.displaySkillName < $1.displaySkillName }
    }

    init(session: PracticeSession) {
        self.session = session
    }
    
    private func loadAnalyticsAsync() {
        guard !isLoadingAnalytics else { return }
        isLoadingAnalytics = true
        
        // Cancel any existing task
        analyticsTask?.cancel()
        
        analyticsTask = Task {
            // Use memory-optimized processing for better performance
            let records = await MemoryOptimizer.processInChunksAsync(
                [session],
                chunkSize: 1
            ) { chunk in
                chunk.compactMap { $0.performanceRecords() }
            }
            
            let flattenedRecords = records.flatMap { $0 }
            let totals = PracticeAnalytics.totals(for: flattenedRecords)
            let summaries = await MemoryOptimizer.processInChunksAsync(
                flattenedRecords,
                chunkSize: 50
            ) { chunk in
                PracticeAnalytics.summariesBySkill(for: chunk)
            }
            .compactMap { $0 }
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
                self.cachedRecords = flattenedRecords
                self.cachedTotals = totals
                self.cachedSkillSummaries = summaries
                self.isLoadingAnalytics = false
            }
        }
    }

    private func buildGroupedSkills() -> [(name: String, skills: [Skill])] {
        guard let routine = session.routine ?? session.team?.routine,
              let rawSkills = routine.skills as? Set<Skill> else { 
            return [] 
        }
        

        let sorted = rawSkills.sorted { lhs, rhs in
            if lhs.sectionOrder != rhs.sectionOrder {
                return lhs.sectionOrder < rhs.sectionOrder
            }
            let leftName = (lhs.sectionName ?? lhs.name ?? "").lowercased()
            let rightName = (rhs.sectionName ?? rhs.name ?? "").lowercased()
            if leftName == rightName {
                return (lhs.name ?? "") < (rhs.name ?? "")
            }
            return leftName < rightName
        }

        let groups = Dictionary(grouping: sorted) { skill in
            skill.sectionName ?? "Unassigned"
        }

        return groups.map { key, value in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }
        .sorted { lhs, rhs in
            if lhs.skills.first?.sectionOrder != rhs.skills.first?.sectionOrder {
                return (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0)
            }
            return lhs.name < rhs.name
        }
    }
    
    private var runThroughExplanation: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Run-thru Recording")
                .font(.headline)
            Text("This run-thru assumes all skills were hit successfully. Only record deductions for skills that had issues. If no deduction is recorded, the skill is considered a hit.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.systemBlue).opacity(0.1))
        )
    }
    
    private var skillsGroupsView: some View {
        LazyVStack(spacing: 16) {
            ForEach(groupedSkills, id: \.name) { group in
                VStack(alignment: .leading, spacing: 12) {
                    Text(group.name)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVStack(spacing: 8) {
                        ForEach(group.skills, id: \.objectID) { skill in
                            SkillPerformanceEditor(
                                skill: skill,
                                performances: performances(for: skill),
                                saveAction: saveChanges,
                                openAssignment: {
                                    // Setting selectedSkillForAssignment
                                    selectedSkillForAssignment = skill
                                    // selectedSkillForAssignment updated
                                    showingAssignmentSheet = true
                                }
                            )
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    sessionSummary
                    runThroughExplanation
                    skillsGroupsView

                    if !archivedPerformances.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Archived Skills")
                                .font(.title3.weight(.semibold))
                            ForEach(archivedPerformances, id: \.objectID) { performance in
                                PerformanceRow(
                                    performance: performance,
                                    saveAction: saveChanges,
                                    label: performance.displaySkillName
                                )
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(.tertiarySystemBackground))
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("Run-thru Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sync assignments") {
                        seedPerformances()
                    }
                }
            }
            .onAppear {
                seedPerformances()
                groupedSkills = buildGroupedSkills()
                loadAnalyticsAsync()
            }
            .onDisappear {
                analyticsTask?.cancel()
                analyticsTask = nil
            }
            .onChange(of: showingAssignmentSheet) { oldValue, newValue in
                if !newValue {
                    seedPerformances()
                }
            }
            .sheet(isPresented: $showingAssignmentSheet) {
                if let skill = selectedSkillForAssignment {
                    NavigationStack {
                        // SkillAssignmentView(skill: skill)
                        Text("Skill Assignment temporarily disabled")
                            .environmentObject(SkillViewModel())
                            .environmentObject(StuntGroupViewModel())
                    }
                } else {
                    Text("No skill selected")
                        .padding()
                }
            }
            .onChange(of: showingAssignmentSheet) { oldValue, newValue in
                if newValue {
                    if selectedSkillForAssignment != nil {
                        // Sheet opening with skill
                    } else {
                        // Sheet opening but selectedSkillForAssignment is nil
                    }
                }
            }
        }
    }

    private var sessionTitle: String {
        let date = session.value(forKey: "date") as? Date ?? Date()
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private var sessionSummary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total deduction")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(totals.totalDeduction, format: .number.precision(.fractionLength(2)))
                        .font(.title.weight(.semibold))
                        .foregroundColor(totals.totalDeduction > 0 ? .red : .green)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Skills with issues")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(totals.attempts - Int(totals.hitRate * Double(totals.attempts)))")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(totals.hitRate < 1.0 ? .orange : .green)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Major faults")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(totals.majorFaults)")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(totals.majorFaults > 0 ? .red : .primary)
                }
            }

            if let focus = session.focus, !focus.isEmpty {
                Text("Focus: \(focus)")
                    .font(.subheadline)
            }

            if let notes = session.notes, !notes.isEmpty {
                Text(notes)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            if let toughest = skillSummaries.first, toughest.averageDeduction > 0 {
                Text("Most problematic skill: \(toughest.skillName) • Avg \(toughest.averageDeduction, format: .number.precision(.fractionLength(2))) deduction")
                    .font(.caption)
                    .foregroundColor(.orange)
            } else if totals.totalDeduction == 0 {
                Text("Perfect run-thru! No deductions recorded.")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private func performances(for skill: Skill) -> [SkillPerformance] {
        guard let rawPerformances = session.performances as? Set<SkillPerformance> else { return [] }
        return rawPerformances
            .filter { $0.skill?.objectID == skill.objectID }
            .sorted { lhs, rhs in
                lhs.displayAthleteName < rhs.displayAthleteName
            }
    }

    private func seedPerformances() {
        guard let team = session.team else { return }
        guard let routine = session.routine ?? team.routine,
              let rawSkills = routine.skills as? Set<Skill> else { return }

        let sessionInContext = (try? viewContext.existingObject(with: session.objectID)) as? PracticeSession ?? session
        let existingPerformances = sessionInContext.performances as? Set<SkillPerformance> ?? []

        var lookup = Set(existingPerformances.map { performance in
            PerformanceKey(skillID: performance.skill?.objectID, athleteID: performance.athlete?.objectID)
        })

        var didChange = false

        // Update snapshots for existing performances
        for performance in existingPerformances {
            if let skillName = performance.skill?.name, performance.skillNameSnapshot != skillName {
                performance.skillNameSnapshot = skillName
                didChange = true
            }
            if let athleteName = performance.athlete?.name, performance.athleteNameSnapshot != athleteName {
                performance.athleteNameSnapshot = athleteName
                didChange = true
            }
        }

        // For each skill in the routine, create hit performances for all assigned athletes
        for skill in rawSkills {
            // Check if this is a stunt/toss skill (uses stunt group assignment)
            let isStuntOrTossSkill = isStuntSkill(skill.name ?? "") || isTossSkill(skill.name ?? "")
            
            if isStuntOrTossSkill {
                // For stunt/toss skills, create one performance record per stunt group (1 group = 1 skill instance)
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    for stuntGroup in stuntGroups {
                        // Create one performance record per stunt group, not per individual athlete
                        let key = PerformanceKey(skillID: skill.objectID, athleteID: stuntGroup.objectID)
                        if !lookup.contains(key) {
                            createHitPerformance(skill: skill, athlete: nil, session: sessionInContext)
                            lookup.insert(key)
                            didChange = true
                        }
                    }
                } else {
                    // If no stunt groups assigned, create a team performance
                    let key = PerformanceKey(skillID: skill.objectID, athleteID: nil)
                    if !lookup.contains(key) {
                        createHitPerformance(skill: skill, athlete: nil, session: sessionInContext)
                        lookup.insert(key)
                        didChange = true
                    }
                }
            } else {
                // For individual skills (tumbling, jumps), use athlete assignments
                let assignedAthletes = (skill.athletes as? Set<Athlete>) ?? []
                
                if assignedAthletes.isEmpty {
                    // If no athletes assigned to skill, create a team performance
                    let key = PerformanceKey(skillID: skill.objectID, athleteID: nil)
                    if !lookup.contains(key) {
                        createHitPerformance(skill: skill, athlete: nil, session: sessionInContext)
                        lookup.insert(key)
                        didChange = true
                    }
                } else {
                    // Create hit performance for each assigned athlete
                    for athlete in assignedAthletes {
                        let key = PerformanceKey(skillID: skill.objectID, athleteID: athlete.objectID)
                        if !lookup.contains(key) {
                            createHitPerformance(skill: skill, athlete: athlete, session: sessionInContext)
                            lookup.insert(key)
                            didChange = true
                        }
                    }
                }
            }
        }

        if didChange {
            saveChanges()
        }

        groupedSkills = buildGroupedSkills()
    }

    private func createHitPerformance(skill: Skill, athlete: Athlete?, session: PracticeSession) {
        let performance = SkillPerformance(context: viewContext)
        performance.id = UUID()
        performance.status = PerformanceStatus.hit.rawValue
        performance.deductionValue = 0
        performance.session = session
        performance.skill = skill
        performance.skillNameSnapshot = skill.name
        if let athlete {
            performance.athlete = athlete
            performance.athleteNameSnapshot = athlete.name
        }
    }

    private func saveChanges() {
        guard viewContext.hasChanges else { return }
        do {
            try viewContext.save()
        } catch {
            // Failed to save practice session detail: \(error)
        }
    }

    private var hitRateString: String {
        let percentage = totals.hitRate * 100
        return percentage.formatted(.number.precision(.fractionLength(0...1))) + "%"
    }
}

private struct PerformanceKey: Hashable {
    let skillID: NSManagedObjectID?
    let athleteID: NSManagedObjectID?
}

private struct SkillPerformanceEditor: View {
    let skill: Skill
    let performances: [SkillPerformance]
    let saveAction: () -> Void
    let openAssignment: () -> Void
    
    @State private var showingAllPerformances = false
    
    private var summaryPerformances: [SkillPerformance] {
        // Group performances by athlete/stunt group and show summary
        let grouped = Dictionary(grouping: performances) { $0.displayAthleteName }
        return grouped.compactMap { (_, group) in
            // Return the first performance as representative, but show count
            group.first
        }.sorted { $0.displayAthleteName < $1.displayAthleteName }
    }
    
    private var totalDeductions: Double {
        performances.reduce(0) { $0 + $1.deductionValue }
    }
    
    private var hitCount: Int {
        performances.filter { $0.statusValue.isHit }.count
    }
    
    private var totalAttempts: Int {
        performances.count
    }
    
    private var assignedAthletes: [Athlete] {
        // Get athletes assigned to this specific skill from routine overview
        if let skillAthletes = skill.athletes as? Set<Athlete> {
            return Array(skillAthletes).sorted { ($0.name ?? "") < ($1.name ?? "") }
        }
        return []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Fixed header to prevent jumping
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unnamed Skill")
                        .font(.headline)
                        .lineLimit(2)
                    if let difficulty = skill.difficulty {
                        Text(difficulty)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                VStack(alignment: .trailing, spacing: 4) {
                    Button(assignedAthletes.isEmpty ? "Assign Athletes" : "Manage Athletes") {
                        openAssignment()
                    }
                    .font(.caption)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    
                    if performances.count > summaryPerformances.count {
                        Button(showingAllPerformances ? "Summary" : "All (\(performances.count))") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showingAllPerformances.toggle()
                            }
                        }
                        .font(.caption2)
                        .foregroundColor(.blue)
                    }
                }
            }
            
            // Summary stats in fixed layout
            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Text("\(hitCount)/\(totalAttempts)")
                        .font(.caption)
                        .fontWeight(.medium)
                    Text("Hits")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                if totalDeductions > 0 {
                    HStack(spacing: 4) {
                        Text("\(totalDeductions, format: .number.precision(.fractionLength(2)))")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.red)
                        Text("Deductions")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Show assigned athletes count
                if !assignedAthletes.isEmpty {
                    Text("\(assignedAthletes.count) athlete\(assignedAthletes.count == 1 ? "" : "s")")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            // Stable list of performances
            LazyVStack(spacing: 8) {
                if showingAllPerformances {
                    ForEach(performances, id: \.objectID) { performance in
                        PerformanceRow(
                            performance: performance,
                            saveAction: saveAction,
                            label: performance.displayAthleteName
                        )
                    }
                } else {
                    ForEach(summaryPerformances, id: \.objectID) { performance in
                        let athletePerformances = performances.filter { $0.displayAthleteName == performance.displayAthleteName }
                        SummaryPerformanceRow(
                            representativePerformance: performance,
                            allPerformances: athletePerformances,
                            saveAction: saveAction
                        )
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.systemBackground))
        )
    }
}

private struct PerformanceRow: View {
    @ObservedObject var performance: SkillPerformance
    let saveAction: () -> Void
    let label: String

    @FocusState private var isNotesFocused: Bool

    private var statusBinding: Binding<PerformanceStatus> {
        Binding {
            performance.statusValue
        } set: { newStatus in
            let oldStatus = performance.statusValue
            performance.status = newStatus.rawValue
            if shouldAutofill(oldStatus: oldStatus, newStatus: newStatus) {
                performance.deductionValue = newStatus.recommendedDeduction
            }
            saveAction()
        }
    }

    private var deductionBinding: Binding<Double> {
        Binding {
            performance.deductionValue
        } set: { newValue in
            performance.deductionValue = max(0, newValue)
            // Auto-update status based on deduction value
            updateStatusFromDeduction(newValue)
            saveAction()
        }
    }

    private var notesBinding: Binding<String> {
        Binding {
            performance.notes ?? ""
        } set: { newValue in
            performance.notes = newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : newValue
            saveAction()
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Fixed header with athlete name and deduction display
            HStack {
                Text(label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(performance.deductionValue, format: .number.precision(.fractionLength(2)))
                        .font(.title3.weight(.semibold))
                        .foregroundColor(performance.deductionValue > 0 ? .red : .green)
                    Text(performance.deductionValue > 0 ? "Deduction" : "Hit")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            // Deduction input and quick buttons in stable layout
            VStack(spacing: 8) {
                // Manual deduction input
                HStack {
                    Text("Deduction")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 60, alignment: .leading)
                    TextField("0.0", value: deductionBinding, format: .number.precision(.fractionLength(0...2)))
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 80)
                    
                    Spacer()
                }
                
                // Quick deduction buttons in organized grid
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 6) {
                    // Athlete Falls
                    Group {
                        Button("0.15") {
                            applyDeduction(0.15)
                        }
                        Button("0.25") {
                            applyDeduction(0.25)
                        }
                        Text("Athlete Falls")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    // Building Deductions
                    Group {
                        Button("0.25") {
                            applyDeduction(0.25)
                        }
                        Button("0.75") {
                            applyDeduction(0.75)
                        }
                        Button("1.25") {
                            applyDeduction(1.25)
                        }
                    }
                    
                    // Rule Violations
                    Group {
                        Button("0.05") {
                            applyDeduction(0.05)
                        }
                        Button("5.0") {
                            applyDeduction(5.0)
                        }
                        Text("Rule Violations")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    // Special Status
                    Group {
                        Button("Not Attempted") {
                            performance.status = PerformanceStatus.notAttempted.rawValue
                            performance.deductionValue = 0
                            saveAction()
                        }
                        Spacer()
                        Text("Special")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(DeductionButtonStyle())
            }

            // Status picker
            Picker("Status", selection: statusBinding) {
                ForEach(PerformanceStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            .pickerStyle(.segmented)
            .opacity(0.8)

            // Notes field
            TextField("Notes", text: notesBinding, axis: .vertical)
                .focused($isNotesFocused)
                .lineLimit(1...2)
                .textFieldStyle(.roundedBorder)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(backgroundColorForPerformance(performance))
        )
    }
    
    private func applyDeduction(_ deduction: Double) {
        withAnimation(.easeInOut(duration: 0.15)) {
            performance.deductionValue = deduction
            updateStatusFromDeduction(deduction)
            saveAction()
        }
    }

    private func updateStatusFromDeduction(_ deduction: Double) {
        let newStatus: PerformanceStatus
        switch deduction {
        case 0:
            newStatus = .hit
        case 0.01:
            newStatus = .imagePolicyUniform
        case 0.05:
            newStatus = .boundaryViolation
        case 0.10:
            newStatus = .usasfBuildingOutOfLevel
        case 0.15:
            newStatus = .athleteFall
        case 0.25:
            newStatus = .buildingBobble
        case 0.50:
            newStatus = .usasfAllLevelRules
        case 0.75:
            newStatus = .buildingFall
        case 1.25:
            newStatus = .majorBuildingFall
        case 5.0:
            newStatus = .divisionViolation
        default:
            // For custom deduction values, determine closest status
            if deduction <= 0.005 {
                newStatus = .hit
            } else if deduction <= 0.02 {
                newStatus = .imagePolicyUniform
            } else if deduction <= 0.075 {
                newStatus = .boundaryViolation
            } else if deduction <= 0.125 {
                newStatus = .usasfBuildingOutOfLevel
            } else if deduction <= 0.2 {
                newStatus = .athleteFall
            } else if deduction <= 0.375 {
                newStatus = .buildingBobble
            } else if deduction <= 0.625 {
                newStatus = .usasfAllLevelRules
            } else if deduction <= 1.0 {
                newStatus = .buildingFall
            } else if deduction <= 3.0 {
                newStatus = .majorBuildingFall
            } else {
                newStatus = .divisionViolation
            }
        }
        performance.status = newStatus.rawValue
    }

    private func shouldAutofill(oldStatus: PerformanceStatus, newStatus: PerformanceStatus) -> Bool {
        let tolerance = 0.05
        return performance.deductionValue <= tolerance || abs(performance.deductionValue - oldStatus.recommendedDeduction) <= tolerance
    }
    
    private func backgroundColorForPerformance(_ performance: SkillPerformance) -> Color {
        let status = performance.statusValue
        switch status {
        case .hit:
            return Color(.systemGreen).opacity(0.1)
        case .notAttempted:
            return Color(.systemGray).opacity(0.1)
        case .athleteFall, .majorAthleteFall:
            return Color(.systemYellow).opacity(0.1)
        case .buildingBobble:
            return Color(.systemOrange).opacity(0.1)
        case .buildingFall, .majorBuildingFall:
            return Color(.systemRed).opacity(0.1)
        case .boundaryViolation, .timeLimitViolation:
            return Color(.systemBlue).opacity(0.1)
        case .divisionViolation:
            return Color(.systemPurple).opacity(0.1)
        case .imagePolicyUniform, .imagePolicyAPS, .usasfGeneralRules, .usasfBuildingOutOfLevel, .usasfAllLevelRules:
            return Color(.systemCyan).opacity(0.1)
        }
    }
}

private struct SummaryPerformanceRow: View {
    @ObservedObject var representativePerformance: SkillPerformance
    let allPerformances: [SkillPerformance]
    let saveAction: () -> Void
    
    @State private var showingDetails = false
    
    private var totalDeductions: Double {
        allPerformances.reduce(0) { $0 + $1.deductionValue }
    }
    
    private var hitCount: Int {
        allPerformances.filter { $0.statusValue.isHit }.count
    }
    
    private var hasMultipleAttempts: Bool {
        allPerformances.count > 1
    }
    
    private var hasDeductions: Bool {
        totalDeductions > 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(representativePerformance.displayAthleteName)
                    .font(.subheadline)
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    if hasMultipleAttempts {
                        Text("\(hitCount)/\(allPerformances.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if hasDeductions {
                        Text("\(totalDeductions, format: .number.precision(.fractionLength(2)))")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(.red)
                        Text("Total Deductions")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else {
                        Text("All Hits")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            
            if hasMultipleAttempts {
                Button(showingDetails ? "Hide Details" : "Show Details (\(allPerformances.count) attempts)") {
                    showingDetails.toggle()
                }
                .font(.caption2)
                .foregroundColor(.blue)
            }
            
            if showingDetails {
                ForEach(allPerformances, id: \.objectID) { performance in
                    PerformanceRow(
                        performance: performance,
                        saveAction: saveAction,
                        label: "Attempt \(allPerformances.firstIndex(of: performance)! + 1)"
                    )
                }
            } else if !hasDeductions {
                // Show a simple hit indicator for single clean attempts
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Clean Hit")
                        .font(.caption)
                        .foregroundColor(.green)
                    Spacer()
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(backgroundColorForSummary())
        )
    }
    
    private func backgroundColorForSummary() -> Color {
        if hasDeductions {
            return Color(.systemRed).opacity(0.1)
        } else {
            return Color(.systemGreen).opacity(0.1)
        }
    }
}

// MARK: - Custom Button Style for Deduction Buttons

private struct DeductionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption2)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.systemBlue).opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(.systemBlue).opacity(0.3), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Helper Functions for Skill Classification

private func isStuntSkill(_ skillName: String) -> Bool {
    return OfficialSkillsData.shared.isStuntSkill(skillName)
}

private func isTossSkill(_ skillName: String) -> Bool {
    return OfficialSkillsData.shared.isTossSkill(skillName)
}

