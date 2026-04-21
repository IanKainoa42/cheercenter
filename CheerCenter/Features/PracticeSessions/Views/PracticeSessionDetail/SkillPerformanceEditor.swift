import SwiftUI

struct SkillPerformanceEditor: View {
    @ObservedObject var skill: Skill
    let performances: [SkillPerformance]
    let saveAction: () -> Void
    let openAssignment: () -> Void

    @State private var showingAllPerformances = false

    // MARK: - Cache State

    @State private var cachedSummaryPerformances: [SkillPerformance]
    /// Cache of performances grouped by athlete name to enable O(1) lookup in the view body
    @State private var cachedGroupedPerformances: [String: [SkillPerformance]]
    @State private var cachedAssignedAthletes: [Athlete]

    // MARK: - Initialization

    init(
        skill: Skill, performances: [SkillPerformance], saveAction: @escaping () -> Void,
        openAssignment: @escaping () -> Void
    ) {
        self.skill = skill
        self.performances = performances
        self.saveAction = saveAction
        self.openAssignment = openAssignment

        // Initialize state with computed values to prevent initial flash
        let grouped = Self.groupPerformances(performances)
        _cachedGroupedPerformances = State(initialValue: grouped)

        let summary = Self.computeSummary(from: grouped)
        _cachedSummaryPerformances = State(initialValue: summary)

        let athletes = Self.computeAssignedAthletes(skill)
        _cachedAssignedAthletes = State(initialValue: athletes)
    }

    private static func groupPerformances(_ performances: [SkillPerformance]) -> [String: [SkillPerformance]] {
        Dictionary(grouping: performances) { $0.displayAthleteName }
    }

    private static func computeSummary(from grouped: [String: [SkillPerformance]]) -> [SkillPerformance] {
        grouped.compactMap { _, group in
            // Return the first performance as representative, but show count
            group.first
        }.sorted { $0.displayAthleteName < $1.displayAthleteName }
    }

    private static func computeAssignedAthletes(_ skill: Skill) -> [Athlete] {
        // Get athletes assigned to this specific skill from routine overview
        if let skillAthletes = skill.athletes as? Set<Athlete> {
            return Array(skillAthletes).sorted { ($0.name ?? "") < ($1.name ?? "") }
        }
        return []
    }

    // MARK: - Cache Updates

    private func updatePerformancesCache() {
        let grouped = Self.groupPerformances(performances)
        cachedGroupedPerformances = grouped
        cachedSummaryPerformances = Self.computeSummary(from: grouped)
    }

    private func updateAssignedAthletes() {
        cachedAssignedAthletes = Self.computeAssignedAthletes(skill)
    }

    // MARK: - Computed Statistics

    // ⚡ Bolt: Consolidate multiple O(N) traversals (.filter.count, .reduce) into a single pass
    private var performanceStats: (hitCount: Int, totalDeductions: Double) {
        var hits = 0
        var deductions = 0.0
        for perf in performances {
            if perf.statusValue.isHit { hits += 1 }
            deductions += perf.deductionValue
        }
        return (hits, deductions)
    }

    var body: some View {
        // ⚡ Bolt: Extract tuple to local constants to avoid repeated O(N) evaluation during render
        let stats = performanceStats
        let hitCount = stats.hitCount
        let totalDeductions = stats.totalDeductions
        let totalAttempts = performances.count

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
                    let hasAssignments = skill.isStuntOrToss ? (skill.stuntGroups?.count ?? 0) > 0 : !cachedAssignedAthletes.isEmpty
                    let label = skill.isStuntOrToss
                        ? (hasAssignments ? "Manage Assigned Groups" : "Assign Groups")
                        : (hasAssignments ? "Manage Assigned Athletes" : "Assign Athletes")

                    Button(label) {
                        openAssignment()
                    }
                    .font(.caption)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    if performances.count > cachedSummaryPerformances.count {
                        Button(showingAllPerformances ? "Summary" : "All (\(performances.count))") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showingAllPerformances.toggle()
                            }
                        }
                        .font(.caption2)
                        .foregroundColor(AppConfiguration.Colors.info)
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
                if !cachedAssignedAthletes.isEmpty {
                    Text(
                        "\(cachedAssignedAthletes.count) athlete\(cachedAssignedAthletes.count == 1 ? "" : "s")"
                    )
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
                    ForEach(cachedSummaryPerformances, id: \.objectID) { performance in
                        // Optimized: O(1) lookup instead of O(N) filter
                        let athletePerformances = cachedGroupedPerformances[performance.displayAthleteName] ?? []

                        SummaryPerformanceRow(
                            representativePerformance: performance,
                            allPerformances: athletePerformances,
                            saveAction: saveAction
                        )
                    }
                }
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(AppConfiguration.Colors.cardBackground)
        )
        .onChange(of: performances) {
            updatePerformancesCache()
        }
        .onChange(of: skill.athletes) {
            updateAssignedAthletes()
        }
    }
}
