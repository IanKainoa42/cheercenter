import SwiftUI
import CoreData

struct MultiAttemptStuntGroupView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var attemptCount: Int = 1
    @State private var showingStuntGroupManagement = false
    @State private var showingAddStuntGroup = false
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    @FetchRequest private var attempts: FetchedResults<SkillAttempt>
    
    init(skill: Skill) {
        self.skill = skill
        self._attemptCount = State(initialValue: Int(skill.attemptCount))
        
        _ = skill.section?.routine?.team
        self._stuntGroups = CoreDataRequestBuilder.createStuntGroupFetchRequest(from: skill)
        self._attempts = CoreDataRequestBuilder.createSkillAttemptFetchRequest(for: skill)
    }
    
    private var assignedAttempts: Int {
        attempts.filter { $0.isAssigned }.count
    }
    
    private var unassignedAttempts: Int {
        attemptCount - assignedAttempts
    }

    private var teamPerformanceSummary: TeamSkillPerformanceSummary {
        skillViewModel.teamPerformanceSummary(for: skill)
    }

    private static let percentFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    private static let deductionFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    private static let historyDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    var body: some View {
        VStack(spacing: 16) {
                // Header
                VStack(spacing: 8) {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color(UIColor.systemGray5))
                        .cornerRadius(8)
                }
                .padding()
                .background(Color(UIColor.systemGray6))
                .cornerRadius(12)
                
                // Attempt Count Selector
                VStack(spacing: 12) {
                    HStack {
                        Text("Number of Attempts")
                            .font(.headline)
                        Spacer()
                        Stepper(value: $attemptCount, in: 1...10) {
                            Text("\(attemptCount)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                    }
                    
                    // Warning for incomplete assignments
                    if unassignedAttempts > 0 {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("You have \(attemptCount) attempts planned but only \(assignedAttempts) stunt group\(assignedAttempts == 1 ? "" : "s") assigned")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    } else if attemptCount > 0 {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("All \(attemptCount) attempts have stunt groups assigned")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .background(Color(UIColor.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)

                performanceTrackingSection
                
                // Attempts List
                if attemptCount > 0 {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Attempt Assignments")
                                .font(.headline)
                            Spacer()
                            Button("Manage Groups") {
                                showingStuntGroupManagement = true
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                        .padding(.horizontal)
                        
                        List {
                            ForEach(1...attemptCount, id: \.self) { attemptNumber in
                                AttemptRowView(
                                    attemptNumber: attemptNumber,
                                    skill: skill,
                                    stuntGroups: Array(stuntGroups),
                                    skillViewModel: skillViewModel,
                                    stuntGroupViewModel: stuntGroupViewModel,
                                    viewContext: viewContext
                                )
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                }
                
                Spacer()
            }
            .navigationTitle("Multi-Attempt Assignment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { saveChanges() }
                }
            }
            .sheet(isPresented: $showingStuntGroupManagement) {
                if let team = skill.routine?.team as? Team {
                    StuntGroupManagementView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            }
            .sheet(isPresented: $showingAddStuntGroup) {
                if let team = skill.routine?.team as? Team {
                    AddStuntGroupView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            }
        .onChange(of: attemptCount) { _, newValue in
            updateAttemptsCount(newValue)
        }
        .onAppear {
            // Refresh the view context to ensure we have the latest data
            viewContext.refreshAllObjects()
        }
    }

    @ViewBuilder
    private var performanceTrackingSection: some View {
        let summary = teamPerformanceSummary

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Team Performance")
                    .font(.headline)
                Spacer()
                if let lastUpdated = summary.lastUpdated {
                    Text("Updated \(lastUpdated, style: .relative)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if summary.hasData {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                    metricColumn(
                        title: "Hit Rate",
                        value: formattedHitRate(summary),
                        color: .green
                    )
                    metricColumn(
                        title: "Total Attempts",
                        value: "\(summary.totals.attempts)"
                    )
                    metricColumn(
                        title: "Major Faults",
                        value: "\(summary.totals.majorFaults)",
                        color: summary.totals.majorFaults > 0 ? .orange : .primary
                    )
                    metricColumn(
                        title: "Avg Deduction",
                        value: formattedAverageDeduction(summary)
                    )
                }

                Divider()

                Text("Recent History")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                ForEach(Array(summary.history.prefix(5))) { entry in
                    historyRow(for: entry)
                }

                if summary.history.count > 5 {
                    Text("Showing last 5 records")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("No team performance records yet. Track practice attempts to build history.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }

    private func updateAttemptsCount(_ newCount: Int) {
        Task {
            await skillViewModel.updateSkillAttemptCount(skill, newCount: newCount, context: viewContext)
        }
    }

    private func saveChanges() {
        Task {
            await skillViewModel.updateSkillAttemptCount(skill, newCount: attemptCount, context: viewContext)
        }
        dismiss()
    }

    private func formattedHitRate(_ summary: TeamSkillPerformanceSummary) -> String {
        guard summary.hasData else { return "—" }
        return Self.percentFormatter.string(from: NSNumber(value: summary.hitRate)) ?? String(format: "%.0f%%", summary.hitRate * 100)
    }

    private func formattedAverageDeduction(_ summary: TeamSkillPerformanceSummary) -> String {
        guard summary.hasData else { return "—" }
        return Self.deductionFormatter.string(from: NSNumber(value: summary.totals.averageDeduction)) ?? String(format: "%.2f", summary.totals.averageDeduction)
    }

    private func formattedDeduction(value: Double) -> String {
        Self.deductionFormatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    private func formattedDate(for entry: TeamSkillPerformanceHistoryEntry) -> String {
        guard let date = entry.date else { return "Unknown Date" }
        return Self.historyDateFormatter.string(from: date)
    }

    private func metricColumn(title: String, value: String, color: Color = .primary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.headline)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func historyRow(for entry: TeamSkillPerformanceHistoryEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(formattedDate(for: entry))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                Text(entry.status.rawValue)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(entry.status.color.opacity(0.18))
                    .foregroundColor(entry.status.color)
                    .clipShape(Capsule())
            }

            Text(entry.displayFocus)
                .font(.caption)
                .foregroundColor(.secondary)

            if entry.deduction > 0 {
                Text("Deduction: \(formattedDeduction(value: entry.deduction))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            if entry.hasNotes, let notes = entry.notes {
                Text(notes)
                    .font(.footnote)
                    .foregroundColor(.primary)
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(10)
    }
}

struct AttemptRowView: View {
    let attemptNumber: Int
    let skill: Skill
    let stuntGroups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let stuntGroupViewModel: StuntGroupViewModel
    let viewContext: NSManagedObjectContext
    
    @State private var showingAssignmentSheet = false
    
    private var currentAttempt: SkillAttempt? {
        skill.attempts?.first { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        } as? SkillAttempt
    }
    
    private var assignedStuntGroup: StuntGroup? {
        currentAttempt?.stuntGroup
    }
    
    private var isAssigned: Bool {
        currentAttempt?.isAssigned ?? false
    }
    
    var body: some View {
        HStack {
            // Attempt number
            Text("Attempt \(attemptNumber)")
                .font(.headline)
                .fontWeight(.medium)
                .frame(width: 80, alignment: .leading)
            
            // Assignment status
            if isAssigned, let stuntGroup = assignedStuntGroup {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stuntGroup.name ?? "Unnamed Group")
                        .font(.body)
                        .fontWeight(.medium)
                    
                    if let flyer = stuntGroup.flyer as? Athlete, CoreDataSafetyUtils.isValidObject(flyer) {
                        Text("Flyer: \(flyer.name ?? "Unknown")")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    
                    HStack(spacing: 8) {
                        if let spotter = stuntGroup.spotter as? Athlete, CoreDataSafetyUtils.isValidObject(spotter) {
                            VStack(spacing: 2) {
                                Text("S")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                Text(spotter.name ?? "Unknown")
                                    .font(.caption2)
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.green)
                            .cornerRadius(8)
                        }
                        
                        if let mainBase = stuntGroup.mainBase as? Athlete, CoreDataSafetyUtils.isValidObject(mainBase) {
                            VStack(spacing: 2) {
                                Text("MB")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                Text(mainBase.name ?? "Unknown")
                                    .font(.caption2)
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange)
                            .cornerRadius(8)
                        }
                        
                        if let sideBase = stuntGroup.sideBase as? Athlete, CoreDataSafetyUtils.isValidObject(sideBase) {
                            VStack(spacing: 2) {
                                Text("SB")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                Text(sideBase.name ?? "Unknown")
                                    .font(.caption2)
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.purple)
                            .cornerRadius(8)
                        }
                        
                        if let frontSpot = stuntGroup.frontSpot as? Athlete, CoreDataSafetyUtils.isValidObject(frontSpot) {
                            VStack(spacing: 2) {
                                Text("FS")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                Text(frontSpot.name ?? "Unknown")
                                    .font(.caption2)
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.red)
                            .cornerRadius(8)
                        }
                    }
                }
                
                Spacer()
                
                Button("Change") {
                    showingAssignmentSheet = true
                }
                .font(.caption)
                .foregroundColor(.blue)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No stunt group assigned")
                        .font(.body)
                        .foregroundColor(.secondary)
                    
                    Text("Tap to assign a stunt group")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                Button("Assign") {
                    showingAssignmentSheet = true
                }
                .font(.caption)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            showingAssignmentSheet = true
        }
        .sheet(isPresented: $showingAssignmentSheet) {
            DynamicStuntPositionView(
                skill: skill,
                attemptNumber: attemptNumber
            )
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
        }
        .onChange(of: showingAssignmentSheet) { _, isShowing in
            if !isShowing {
                // Refresh the view context when the assignment sheet is dismissed
                viewContext.refreshAllObjects()
            }
        }
    }
}

// Old AttemptAssignmentSheet has been replaced with DynamicStuntPositionView

#Preview {
    MultiAttemptStuntGroupView(skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Liberty"
        skill.difficulty = "Intermediate"
        skill.attemptCount = 3
        return skill
    }())
    .environmentObject(SkillViewModel())
    .environmentObject(StuntGroupViewModel())
}
