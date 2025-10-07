import SwiftUI
import CoreData

struct SkillPerformanceEditor: View {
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
