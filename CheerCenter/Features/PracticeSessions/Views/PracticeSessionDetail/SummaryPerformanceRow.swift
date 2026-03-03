import SwiftUI

struct SummaryPerformanceRow: View {
    @ObservedObject var representativePerformance: SkillPerformance
    let allPerformances: [SkillPerformance]
    let saveAction: () -> Void
    
    @State private var showingDetails = false
    
    private var totalDeductions: Double {
        allPerformances.reduce(0) { $0 + $1.deductionValue }
    }
    
    private var hitCount: Int {
        allPerformances.lazy.filter { $0.statusValue.isHit }.count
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
                .foregroundColor(AppConfiguration.Colors.info)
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
                .fill(backgroundColorForSummary())
        )
    }
    
    private func backgroundColorForSummary() -> Color {
        if hasDeductions {
            return Color.red.opacity(0.1)
        } else {
            return Color.green.opacity(0.1)
        }
    }
}
