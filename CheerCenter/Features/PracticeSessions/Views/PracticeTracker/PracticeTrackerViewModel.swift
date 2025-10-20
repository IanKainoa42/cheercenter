import Foundation
import CoreData

@MainActor
class PracticeTrackerViewModel: ObservableObject {
    @Published var cachedTotals: PracticeAnalytics.Totals?
    @Published var cachedTopSkillIssues: [PracticeAnalytics.SkillSummary] = []
    @Published var cachedAthleteLoads: [PracticeAnalytics.AthleteSummary] = []
    @Published var isCalculating = false
    
    private var analyticsTask: Task<Void, Never>?
    private var lastSessionCount = 0
    
    // MARK: - Computed Properties
    
    var totals: PracticeAnalytics.Totals {
        cachedTotals ?? PracticeAnalytics.Totals(
            attempts: 0,
            totalDeduction: 0,
            majorFaults: 0,
            hitRate: 0,
            averageDeduction: 0,
            notAttempted: 0
        )
    }
    
    // MARK: - Public Methods
    
    func updateAnalyticsIfNeeded(for sessions: [PracticeSession]) {
        guard sessions.count != lastSessionCount && !isCalculating else { return }
        lastSessionCount = sessions.count
        calculateAnalyticsAsync(for: sessions)
    }
    
    func cancelAnalytics() {
        analyticsTask?.cancel()
        analyticsTask = nil
    }
    
    // MARK: - Private Methods
    
    private func calculateAnalyticsAsync(for sessions: [PracticeSession]) {
        guard !isCalculating else { return }
        isCalculating = true
        
        analyticsTask?.cancel()
        
        analyticsTask = Task {
            let sessionArray = Array(sessions)
            
            // Use memory-optimized processing for large datasets
            let records = await MemoryOptimizer.processInChunksAsync(
                sessionArray,
                chunkSize: 50
            ) { chunk in
                chunk.compactMap { $0.performanceRecords() }
            }
            
            // Process analytics in chunks to avoid memory spikes
            let flattenedRecords = records.flatMap { $0 }
            let calculatedTotals = PracticeAnalytics.totals(for: flattenedRecords)
            
            let calculatedTopSkillIssues = await calculateTopSkillIssues(from: flattenedRecords)
            let calculatedAthleteLoads = await calculateAthleteLoads(from: flattenedRecords)
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
                self.cachedTotals = calculatedTotals
                self.cachedTopSkillIssues = calculatedTopSkillIssues
                self.cachedAthleteLoads = calculatedAthleteLoads
                self.isCalculating = false
            }
        }
    }
    
    private func calculateTopSkillIssues(from records: [SkillPerformanceRecord]) async -> [PracticeAnalytics.SkillSummary] {
        await MemoryOptimizer.processInChunksAsync(
            records,
            chunkSize: 100
        ) { chunk in
            PracticeAnalytics.summariesBySkill(for: chunk)
        }
        .compactMap { $0 }
        .filter { $0.attempts >= 2 && ($0.majorFaults > 0 || $0.averageDeduction >= 0.25) }
        .prefix(3)
        .map { $0 }
    }
    
    private func calculateAthleteLoads(from records: [SkillPerformanceRecord]) async -> [PracticeAnalytics.AthleteSummary] {
        await MemoryOptimizer.processInChunksAsync(
            records,
            chunkSize: 100
        ) { chunk in
            PracticeAnalytics.summariesByAthlete(for: chunk)
        }
        .compactMap { $0 }
        .prefix(3)
        .map { $0 }
    }
}
