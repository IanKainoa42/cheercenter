import SwiftUI
import CoreData
import UIKit

struct RoutineScoringView: View {
    let team: NSManagedObject
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Overall Score Header
                    if let score = scoringEngine.currentScore {
                        OverallScoreCard(score: score)
                    }
                    
                    // Category Breakdown
                    if let score = scoringEngine.currentScore {
                        CategoryBreakdownView(score: score)
                    }
                    
                    // Coaching Guidance
                    CoachingGuidanceView(guidance: scoringEngine.scoringGuidance)
                }
                .padding()
            }
            .navigationTitle("Routine Scoring")
            .onAppear {
                scoringEngine.scoreRoutine(for: team)
            }
            .refreshable {
                scoringEngine.scoreRoutine(for: team)
            }
        }
    }
}

struct OverallScoreCard: View {
    let score: RoutineScore
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Overall Routine Score")
                .font(.title2)
                .fontWeight(.bold)
            
            HStack(spacing: 20) {
                VStack {
                    Text("\(String(format: "%.1f", score.totalScore))")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text("Current Score")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text("out of")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                VStack {
                    Text("\(String(format: "%.1f", score.maxPossibleScore))")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                    Text("Maximum")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress Bar
            ProgressView(value: score.totalScore, total: score.maxPossibleScore)
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 2, anchor: .center)
            
            Text("\(String(format: "%.1f", score.overallPercentage))% Complete")
                .font(.headline)
                .foregroundColor(score.overallPercentage >= 90 ? .green : score.overallPercentage >= 70 ? .orange : .red)
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
    }
}

struct CategoryBreakdownView: View {
    let score: RoutineScore
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Category Breakdown")
                .font(.title2)
                .fontWeight(.bold)
            
            CategoryScoreRow(title: "Standing Tumbling", score: score.standingTumbling)
            CategoryScoreRow(title: "Running Tumbling", score: score.runningTumbling)
            CategoryScoreRow(title: "Stunts", score: score.stunts)
            CategoryScoreRow(title: "Tosses", score: score.tosses)
            CategoryScoreRow(title: "Jumps", score: score.jumps)
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
    }
}

struct CategoryScoreRow: View {
    let title: String
    let score: CategoryScore
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text(score.status)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.2))
                    .foregroundColor(statusColor)
                    .cornerRadius(8)
            }
            
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Difficulty: \(String(format: "%.1f", score.difficulty))/\(String(format: "%.1f", score.maxDifficulty))")
                        .font(.caption)
                    Text("DoD: \(String(format: "%.1f", score.degreeOfDifficulty))/\(String(format: "%.1f", score.maxDegreeOfDifficulty))")
                        .font(.caption)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("\(String(format: "%.1f", score.total))/\(String(format: "%.1f", score.maxTotal))")
                        .font(.headline)
                        .fontWeight(.bold)
                    Text("\(String(format: "%.0f", score.percentage))%")
                        .font(.caption)
                        .foregroundColor(statusColor)
                }
            }
            
            ProgressView(value: score.total, total: score.maxTotal)
                .progressViewStyle(LinearProgressViewStyle(tint: statusColor))
        }
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(8)
    }
    
    private var statusColor: Color {
        if score.isMaximized { return .green }
        if score.needsImprovement { return .red }
        return .orange
    }
}

struct CoachingGuidanceView: View {
    let guidance: [ScoringGuidance]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Coaching Guidance")
                .font(.title2)
                .fontWeight(.bold)
            
            if guidance.isEmpty {
                Text("No specific guidance available. Keep building your routine!")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(guidance) { item in
                    GuidanceRow(guidance: item)
                }
            }
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
    }
}

struct GuidanceRow: View {
    let guidance: ScoringGuidance
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Priority indicator
            Circle()
                .fill(priorityColor)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(guidance.category)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                
                Text(guidance.message)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(8)
    }
    
    private var priorityColor: Color {
        switch guidance.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}

#Preview {
    // Preview with sample team
    RoutineScoringView(team: NSManagedObject())
}