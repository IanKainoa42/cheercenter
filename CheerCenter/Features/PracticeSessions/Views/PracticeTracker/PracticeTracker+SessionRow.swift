import CoreData
import SwiftUI

@MainActor
class PracticeSessionRowViewModel: ObservableObject {
    @Published var cachedTotals: PracticeAnalytics.Totals?
    @Published var cachedWorstSkill: PracticeAnalytics.SkillSummary?
    @Published var isLoading = false
    
    private var analyticsTask: Task<Void, Never>?
    
    func loadAnalytics(for session: PracticeSession) {
        guard !isLoading, CoreDataSafetyUtils.isValidObject(session) else { return }
        isLoading = true
        
        analyticsTask?.cancel()
        
        analyticsTask = Task {
            let records = await MemoryOptimizer.processInChunksAsync(
                [session],
                chunkSize: 1
            ) { chunk in
                chunk.compactMap { $0.performanceRecords() }
            }
            
            let flattenedRecords = records.flatMap { $0 }
            let calculatedTotals = PracticeAnalytics.totals(for: flattenedRecords)
            let calculatedWorstSkill = await MemoryOptimizer.processInChunksAsync(
                flattenedRecords,
                chunkSize: 50
            ) { chunk in
                PracticeAnalytics.summariesBySkill(for: chunk)
            }
            .compactMap { $0 }
            .first
            
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
                self.cachedTotals = calculatedTotals
                self.cachedWorstSkill = calculatedWorstSkill
                self.isLoading = false
            }
        }
    }
    
    func cancelAnalytics() {
        analyticsTask?.cancel()
        analyticsTask = nil
    }
}

struct PracticeSessionRow: View {
    @ObservedObject var session: PracticeSession
    @StateObject private var viewModel = PracticeSessionRowViewModel()
    
    private var sessionDate: Date {
        session.value(forKey: "date") as? Date ?? Date()
    }
    
    private var totals: PracticeAnalytics.Totals {
        viewModel.cachedTotals ?? PracticeAnalytics.Totals(
            attempts: 0,
            totalDeduction: 0,
            majorFaults: 0,
            hitRate: 0,
            averageDeduction: 0,
            notAttempted: 0
        )
    }
    
    private var worstSkill: PracticeAnalytics.SkillSummary? {
        viewModel.cachedWorstSkill
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            headerRow
            focusRow
            metricsRow
            worstSkillRow
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelString)
        .accessibilityHint("Double tap to view details")
        .onAppear {
            viewModel.loadAnalytics(for: session)
        }
        .onDisappear {
            viewModel.cancelAnalytics()
        }
    }
    
    // MARK: - Subviews
    
    private var headerRow: some View {
        HStack {
            dateColumn
            Spacer()
            deductionColumn
        }
    }
    
    private var dateColumn: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(sessionDate, style: .date)
                .font(.headline)
            Text(sessionDate, style: .time)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private var deductionColumn: some View {
        Text(totalDeductionString)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.primary)
    }
    
    @ViewBuilder
    private var focusRow: some View {
        if let focus = session.focus, !focus.isEmpty {
            Text(focus)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private var metricsRow: some View {
        HStack(spacing: 12) {
            majorFaultsLabel
            hitRateLabel
            noThrowsLabel
        }
    }
    
    private var majorFaultsLabel: some View {
        Label("\(totals.majorFaults) major", systemImage: "exclamationmark.triangle")
            .font(.caption)
            .foregroundColor(totals.majorFaults > 0 ? .red : .secondary)
    }
    
    private var hitRateLabel: some View {
        Label(hitRateString, systemImage: "checkmark.seal")
            .font(.caption)
            .foregroundColor(.secondary)
    }
    
    @ViewBuilder
    private var noThrowsLabel: some View {
        let noThrows = totals.notAttempted
        if noThrows > 0 {
            Label("\(noThrows) no-throw", systemImage: "xmark.circle")
                .font(.caption)
                .foregroundColor(.orange)
        }
    }
    
    @ViewBuilder
    private var worstSkillRow: some View {
        if let worstSkill {
            Text("Focus: \(worstSkill.skillName)")
                .font(.caption)
                .foregroundColor(.orange)
        }
    }
    
    // MARK: - Computed Properties
    
    private var totalDeductionString: String {
        totals.totalDeduction.formatted(FloatingPointFormatStyle<Double>.number.precision(.fractionLength(2))) + " pts"
    }
    
    private var hitRateString: String {
        let percentage = totals.hitRate * 100
        return percentage.formatted(FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...1))) + "% hits"
    }

    private var accessibilityLabelString: String {
        var components: [String] = []

        // Date
        components.append(sessionDate.formatted(date: .long, time: .shortened))

        if viewModel.isLoading {
            components.append("Loading metrics")
            return components.joined(separator: ", ")
        }

        // Metrics
        components.append("Total deduction \(totals.totalDeduction.formatted(.number.precision(.fractionLength(2)))) points")

        // Hit Rate
        let hitRatePercent = Int(totals.hitRate * 100)
        components.append("Hit rate \(hitRatePercent) percent")

        // Faults
        if totals.majorFaults == 0 {
            components.append("No major faults")
        } else {
            components.append("\(totals.majorFaults) major fault\(totals.majorFaults == 1 ? "" : "s")")
        }

        // No throws
        if totals.notAttempted > 0 {
            components.append("\(totals.notAttempted) no throw\(totals.notAttempted == 1 ? "" : "s")")
        }

        // Focus
        if let focus = session.focus, !focus.isEmpty {
            components.append("Focus: \(focus)")
        }

        // Worst Skill
        if let worst = worstSkill {
            components.append("Needs work on \(worst.skillName)")
        }

        return components.joined(separator: ". ")
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let session = PracticeSession(context: context)
    session.date = Date()
    session.focus = "Working on standing tucks"
    
    return PracticeSessionRow(session: session)
        .environment(\.managedObjectContext, context)
        .padding()
}
