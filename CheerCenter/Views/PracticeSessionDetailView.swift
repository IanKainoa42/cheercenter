import SwiftUI
import CoreData

struct PracticeSessionDetailView: View {
    @ObservedObject var session: PracticeSession
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var selectedSkillForAssignment: Skill?
    @State private var showingAssignmentSheet = false

    private var sessionRecords: [SkillPerformanceRecord] {
        session.performanceRecords()
    }

    private var totals: PracticeAnalytics.Totals {
        PracticeAnalytics.totals(for: sessionRecords)
    }

    private var skillSummaries: [PracticeAnalytics.SkillSummary] {
        PracticeAnalytics.summariesBySkill(for: sessionRecords)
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

    private func buildGroupedSkills() -> [(name: String, skills: [Skill])] {
        guard let routine = session.routine ?? session.team?.routine,
              let rawSkills = routine.skills as? Set<Skill> else { return [] }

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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    sessionSummary

                    ForEach(groupedSkills, id: \.name) { group in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(group.name)
                                .font(.title3.weight(.semibold))

                            ForEach(group.skills, id: \.objectID) { skill in
                                SkillPerformanceEditor(
                                    skill: skill,
                                    performances: performances(for: skill),
                                    saveAction: saveChanges,
                                    openAssignment: {
                                        selectedSkillForAssignment = skill
                                        showingAssignmentSheet = true
                                    }
                                )
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(.secondarySystemBackground))
                        )
                    }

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
            .navigationTitle(sessionTitle)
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
            }
            .onChange(of: showingAssignmentSheet) { isPresented in
                if !isPresented {
                    seedPerformances()
                }
            }
            .sheet(isPresented: $showingAssignmentSheet) {
                if let skill = selectedSkillForAssignment {
                    NavigationStack {
                        SkillAssignmentView(skill: skill)
                            .environmentObject(SkillViewModel())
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
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Hit rate")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(hitRateString)
                        .font(.title3.weight(.semibold))
                        .foregroundColor(totals.hitRate >= 0.8 ? .green : .orange)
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

            if let toughest = skillSummaries.first {
                Text("Toughest skill: \(toughest.skillName) • Avg \(toughest.averageDeduction, format: .number.precision(.fractionLength(2)))")
                    .font(.caption)
                    .foregroundColor(.orange)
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

        for skill in rawSkills {
            let assignedAthletes = (skill.athletes as? Set<Athlete>) ?? []
            if assignedAthletes.isEmpty {
                let key = PerformanceKey(skillID: skill.objectID, athleteID: nil)
                if !lookup.contains(key) {
                    createPerformance(skill: skill, athlete: nil, session: sessionInContext)
                    lookup.insert(key)
                    didChange = true
                }
            } else {
                for athlete in assignedAthletes {
                    let key = PerformanceKey(skillID: skill.objectID, athleteID: athlete.objectID)
                    if !lookup.contains(key) {
                        createPerformance(skill: skill, athlete: athlete, session: sessionInContext)
                        lookup.insert(key)
                        didChange = true
                    }
                }
            }
        }

        if didChange {
            saveChanges()
        }

        groupedSkills = buildGroupedSkills()
    }

    private func createPerformance(skill: Skill, athlete: Athlete?, session: PracticeSession) {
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
            print("Failed to save practice session detail: \(error)")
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

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading) {
                    Text(skill.name ?? "Unnamed Skill")
                        .font(.headline)
                    if let difficulty = skill.difficulty {
                        Text(difficulty)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                Button("Adjust") {
                    openAssignment()
                }
                .font(.caption)
            }

            ForEach(performances, id: \.objectID) { performance in
                PerformanceRow(
                    performance: performance,
                    saveAction: saveAction,
                    label: performance.displayAthleteName
                )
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
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.subheadline)
                Spacer()
                Text(performance.deductionValue, format: .number.precision(.fractionLength(2)))
                    .font(.caption)
                    .foregroundColor(.orange)
            }

            Picker("Status", selection: statusBinding) {
                ForEach(PerformanceStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Text("Deduction")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("0.0", value: deductionBinding, format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
            }

            TextField("Notes", text: notesBinding, axis: .vertical)
                .focused($isNotesFocused)
                .lineLimit(1...2)
                .textFieldStyle(.roundedBorder)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.systemGray6))
        )
    }

    private func shouldAutofill(oldStatus: PerformanceStatus, newStatus: PerformanceStatus) -> Bool {
        let tolerance = 0.05
        return performance.deductionValue <= tolerance || abs(performance.deductionValue - oldStatus.recommendedDeduction) <= tolerance
    }
}
