import SwiftUI

struct SummaryPerformanceRow: View {
    @ObservedObject var representativePerformance: SkillPerformance
    let allPerformances: [SkillPerformance]
    let saveAction: () -> Void
    
    @State private var showingDetails = false
    
    // ⚡ Bolt: Consolidate multiple O(N) traversals (.filter.count, .reduce) into a single pass
    private var performanceStats: (hitCount: Int, totalDeductions: Double) {
        var hits = 0
        var deductions = 0.0
        for perf in allPerformances {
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
        let hasDeductions = totalDeductions > 0
        let hasMultipleAttempts = allPerformances.count > 1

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
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "\(representativePerformance.displayAthleteName), " +
                (hasMultipleAttempts ? "\(hitCount) of \(allPerformances.count) hits, " : "") +
                (hasDeductions ? "\(totalDeductions.formatted(.number.precision(.fractionLength(2)))) total deductions" : "All Hits")
            )
            
            if hasMultipleAttempts {
                Button(showingDetails ? "Hide Details" : "Show Details (\(allPerformances.count) attempts)") {
                    showingDetails.toggle()
                }
                .font(.caption2)
                .foregroundColor(AppConfiguration.Colors.info)
                .accessibilityValue(showingDetails ? "Expanded" : "Collapsed")
            }
            
            if showingDetails {
                ForEach(allPerformances, id: \.objectID) { performance in
                    PerformanceRow(
                        performance: performance,
                        saveAction: saveAction,
                        label: "Attempt \((allPerformances.firstIndex { $0.objectID == performance.objectID } ?? 0) + 1)"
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
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(backgroundColorForSummary(hasDeductions: hasDeductions))
        )
    }
    
    private func backgroundColorForSummary(hasDeductions: Bool) -> Color {
        if hasDeductions {
            return Color.red.opacity(0.1)
        } else {
            return Color.green.opacity(0.1)
        }
    }
}
