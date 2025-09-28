import SwiftUI
import CoreData
// import UIKit not required for SwiftUI-only view

struct RoutineScoringView: View {
    let team: Team
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @Environment(\.colorScheme) var colorScheme
    @StateObject private var selectionService = TeamSelectionService.shared
    @State private var currentTeamID: NSManagedObjectID?
    
    private var teamSize: Int {
        return selectionService.selectedTeam?.athletes?.count ?? team.athletes?.count ?? 12
    }
    
    var body: some View {
        if scoringEngine.isInitialized {
            ScrollView {
                VStack(spacing: 20) {
                    // Category Breakdown - Main Focus
                    if let score = scoringEngine.currentScore {
                        CategoryBreakdownView(score: score, teamSize: teamSize)
                    }
                    
                    // Overall Score Summary (Compact)
                    if let score = scoringEngine.currentScore {
                        CompactScoreSummary(score: score)
                    }
                    
                    // Coaching Guidance
                    CoachingGuidanceView(guidance: scoringEngine.scoringGuidance)
                }
                .padding()
                .environmentObject(scoringEngine)
            }
            .navigationTitle("Routine Scoring")
            .task {
                // Initial load and whenever the view appears
                refreshScoringForCurrentTeam()
            }
            .task(id: team.objectID) {
                // Recompute when the injected team changes
                refreshScoringForCurrentTeam()
            }
            .task(id: selectionService.selectedTeam?.objectID) {
                // Recompute when the selected team changes
                refreshScoringForCurrentTeam()
            }
            .refreshable {
                refreshScoringForCurrentTeam()
            }
        } else {
            VStack(spacing: 20) {
                ProgressView()
                    .scaleEffect(1.5)
                
                Text("Loading scoring engine...")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Routine Scoring")
        }
    }
    
    private func refreshScoringForCurrentTeam() {
        // Use the currently selected team from the selection service to ensure consistency
        guard let currentTeam = selectionService.selectedTeam else {
            return
        }
        
        // Only refresh if the team has actually changed
        if currentTeamID != currentTeam.objectID {
            currentTeamID = currentTeam.objectID
            scoringEngine.scoreRoutine(for: currentTeam)
        }
    }
}

struct CompactScoreSummary: View {
    let score: RoutineScore
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Overall Score")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(String(format: "%.1f", score.totalScore))/\(String(format: "%.1f", score.maxPossibleScore))")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(score.overallPercentage >= 90 ? .green : score.overallPercentage >= 70 ? .orange : .red)
            }
            
            // Progress Bar
            ProgressView(value: score.totalScore, total: score.maxPossibleScore)
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
            
            Text("\(String(format: "%.1f", score.overallPercentage))% Complete")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.gray.opacity(0.12))
        .cornerRadius(8)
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
        .background(Color.gray.opacity(0.12))
        .cornerRadius(12)
    }
}

struct CategoryBreakdownView: View {
    let score: RoutineScore
    let teamSize: Int
    @EnvironmentObject var scoringEngine: RoutineScoringEngine
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Category Breakdown")
                .font(.title2)
                .fontWeight(.bold)
            
            EnhancedCategoryScoreRow(title: "Standing Tumbling", score: score.standingTumbling, teamSize: teamSize)
            EnhancedCategoryScoreRow(title: "Running Tumbling", score: score.runningTumbling, teamSize: teamSize)
            EnhancedCategoryScoreRow(title: "Stunts", score: score.stunts, teamSize: teamSize)
            EnhancedCategoryScoreRow(title: "Tosses", score: score.tosses, teamSize: teamSize)
            EnhancedCategoryScoreRow(title: "Jumps", score: score.jumps, teamSize: teamSize)
            EnhancedCategoryScoreRow(title: "Pyramid", score: score.pyramid, teamSize: teamSize)
            
            // Pyramid details
            if !scoringEngine.pyramidSkills.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Pyramid Skills (\(scoringEngine.pyramidSkills.count))")
                        .font(.headline)
                    Text(scoringEngine.pyramidSkills.joined(separator: ", "))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.12))
        .cornerRadius(12)
    }
}

struct EnhancedCategoryScoreRow: View {
    let title: String
    let score: CategoryScore
    let teamSize: Int
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(String(format: "%.1f", score.total))/\(String(format: "%.1f", score.maxTotal))")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(statusColor)
            }
            
            // Enhanced skill slots view
            SkillSlotsView(title: title, score: score, teamSize: teamSize)
        }
        .padding()
        .background(Color.white.opacity(0.9))
        .cornerRadius(8)
    }
    
    private var statusColor: Color {
        if score.isMaximized { return .green }
        if score.needsImprovement { return .red }
        return .orange
    }
}

struct CategoryScoreRow: View {
    let title: String
    let score: CategoryScore
    let teamSize: Int
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(String(format: "%.1f", score.total))/\(String(format: "%.1f", score.maxTotal))")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(statusColor)
            }
            
            // Magazine-style visual breakdown
            MagazineStyleBreakdown(title: title, score: score, teamSize: teamSize)
        }
        .padding()
        .background(Color.white.opacity(0.9))
        .cornerRadius(8)
    }
    
    private var statusColor: Color {
        if score.isMaximized { return .green }
        if score.needsImprovement { return .red }
        return .orange
    }
}

struct SkillSlotsView: View {
    let title: String
    let score: CategoryScore
    let teamSize: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if title == "Standing Tumbling" {
                StandingTumblingSlots(score: score, teamSize: teamSize)
            } else if title == "Running Tumbling" {
                RunningTumblingSlots(score: score, teamSize: teamSize)
            } else if title == "Stunts" {
                StuntsSlots(score: score, teamSize: teamSize)
            } else if title == "Tosses" {
                TossesSlots(score: score, teamSize: teamSize)
            } else if title == "Jumps" {
                JumpsSlots(score: score, teamSize: teamSize)
            } else if title == "Pyramid" {
                PyramidSlots(score: score, teamSize: teamSize)
            }
        }
    }
}

struct StandingTumblingSlots: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill Requirements")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            // Difficulty slots
            VStack(alignment: .leading, spacing: 6) {
                Text("Level Skills (Difficulty)")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 8) {
                    // MOST level skills (3.0 points)
                    SkillSlotGroup(
                        title: "MOST Level",
                        filled: score.difficulty >= 3.0 ? thresholds.most : 0,
                        total: thresholds.most,
                        color: .green,
                        description: "3.0 pts"
                    )
                    
                    Spacer()
                    
                    // MAJORITY level skills (2.5 points)
                    SkillSlotGroup(
                        title: "MAJORITY Level",
                        filled: score.difficulty >= 2.5 ? thresholds.majority : 0,
                        total: thresholds.majority,
                        color: .orange,
                        description: "2.5 pts"
                    )
                }
            }
            
            Divider()
            
            // DoD slots
            VStack(alignment: .leading, spacing: 6) {
                Text("Advanced/Elite Skills (Degree of Difficulty)")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 8) {
                    // Pass 1: MAJORITY advanced/elite
                    SkillSlotGroup(
                        title: "Pass 1",
                        filled: score.degreeOfDifficulty >= 0.4 ? thresholds.majority : 0,
                        total: thresholds.majority,
                        color: .blue,
                        description: "0.4 pts"
                    )
                    
                    Spacer()
                    
                    // Pass 2: MOST elite
                    SkillSlotGroup(
                        title: "Pass 2",
                        filled: score.degreeOfDifficulty >= 1.0 ? thresholds.most : 0,
                        total: thresholds.most,
                        color: .purple,
                        description: "0.6 pts"
                    )
                }
            }
        }
    }
}

struct RunningTumblingSlots: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill Requirements")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Advanced/Elite Skills")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 8) {
                    // MOST elite (0.5 points)
                    SkillSlotGroup(
                        title: "MOST Elite",
                        filled: Int(Double(thresholds.most) * min(score.degreeOfDifficulty / 0.5, 1.0)),
                        total: thresholds.most,
                        color: .blue,
                        description: "0.5 pts"
                    )
                    
                    Spacer()
                    
                    // MAX advanced/elite (0.5 points)
                    SkillSlotGroup(
                        title: "MAX Elite",
                        filled: Int(Double(thresholds.max) * min(max(0, score.degreeOfDifficulty - 0.5) / 0.5, 1.0)),
                        total: thresholds.max,
                        color: .purple,
                        description: "0.5 pts"
                    )
                }
            }
        }
    }
}

struct StuntsSlots: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill Requirements")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Level Skills (Difficulty)")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                // Different level skills by MOST
                SkillSlotGroup(
                    title: "4 Different Level Skills",
                    filled: score.difficulty >= 4.5 ? 4 : Int((score.difficulty - 3.5) / 0.5 * 2 + 2),
                    total: 4,
                    color: .green,
                    description: "4.5 pts"
                )
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Advanced/Elite Skills (Degree of Difficulty)")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                // Different advanced/elite skills by MOST
                SkillSlotGroup(
                    title: "4 Different Adv/Elite",
                    filled: Int(min(score.degreeOfDifficulty / 0.2, 4.0)),
                    total: 4,
                    color: .blue,
                    description: "0.8 pts"
                )
            }
        }
    }
}

struct TossesSlots: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill Requirements")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Level Tosses")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 8) {
                    // Same section (2.0 points)
                    SkillSlotGroup(
                        title: "Same Section",
                        filled: score.difficulty >= 2.0 ? thresholds.majority : 0,
                        total: thresholds.majority,
                        color: .green,
                        description: "2.0 pts"
                    )
                    
                    Spacer()
                    
                    // Anywhere (1.5 points)
                    SkillSlotGroup(
                        title: "Anywhere",
                        filled: score.difficulty >= 1.5 ? thresholds.majority : 0,
                        total: thresholds.majority,
                        color: .orange,
                        description: "1.5 pts"
                    )
                }
            }
        }
    }
}

struct JumpsSlots: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill Requirements")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Advanced Jumps")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                SkillSlotGroup(
                    title: "3 Connected OR 2+1 Advanced",
                    filled: score.difficulty >= 2.0 ? thresholds.max : 0,
                    total: thresholds.max,
                    color: .green,
                    description: "2.0 pts"
                )
            }
        }
    }
}

struct PyramidSlots: View {
    let score: CategoryScore
    let teamSize: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Skill Requirements")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Level Skills")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                SkillSlotGroup(
                    title: "4+ Level Skills",
                    filled: score.difficulty >= 3.5 ? 4 : 0,
                    total: 4,
                    color: .green,
                    description: "High Range"
                )
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Total Skills")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                SkillSlotGroup(
                    title: "30+ Total Skills",
                    filled: score.difficulty >= 4.0 ? 30 : Int(score.difficulty * 7.5),
                    total: 30,
                    color: .orange,
                    description: "Max Difficulty"
                )
            }
        }
    }
}

struct SkillSlotGroup: View {
    let title: String
    let filled: Int
    let total: Int
    let color: Color
    let description: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text(description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                ForEach(0..<total, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(index < filled ? color : Color.gray.opacity(0.3))
                        .frame(width: 16, height: 12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3)
                                .stroke(index < filled ? color : Color.gray.opacity(0.5), lineWidth: 1)
                        )
                }
                
                if filled < total {
                    Text("Need \(total - filled) more")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.leading, 4)
                }
            }
        }
    }
}

struct MagazineStyleBreakdown: View {
    let title: String
    let score: CategoryScore
    let teamSize: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if title == "Standing Tumbling" {
                StandingTumblingMagazine(score: score, teamSize: teamSize)
            } else if title == "Running Tumbling" {
                RunningTumblingMagazine(score: score, teamSize: teamSize)
            } else if title == "Stunts" {
                StuntsMagazine(score: score, teamSize: teamSize)
            } else if title == "Tosses" {
                TossesMagazine(score: score, teamSize: teamSize)
            } else if title == "Jumps" {
                JumpsMagazine(score: score, teamSize: teamSize)
            } else if title == "Pyramid" {
                PyramidMagazine(score: score, teamSize: teamSize)
            }
        }
    }
}

struct StandingTumblingMagazine: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        // Simplified thresholds calculation
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Difficulty Requirements
            Text("Difficulty Requirements:")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 4) {
                Text("3.0 pts:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 3.0 ? thresholds.most : Int(score.difficulty >= 2.5 ? Double(thresholds.majority) * (score.difficulty - 1.5) / 1.0 : 0),
                    total: thresholds.most,
                    color: score.difficulty >= 3.0 ? .green : .orange
                )
                
                Text("MOST level skills")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                Text("2.5 pts:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 2.5 ? thresholds.majority : Int(score.difficulty > 1.5 ? Double(thresholds.majority) * (score.difficulty - 1.5) / 1.0 : 0),
                    total: thresholds.majority,
                    color: score.difficulty >= 2.5 ? .green : .orange
                )
                
                Text("MAJORITY level skills")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Divider()
            
            // DoD Requirements
            Text("Degree of Difficulty (up to 1.0):")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 4) {
                Text("Pass 1:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.degreeOfDifficulty >= 0.4 ? thresholds.majority : Int(Double(thresholds.majority) * min(score.degreeOfDifficulty / 0.4, 1.0)),
                    total: thresholds.majority,
                    color: score.degreeOfDifficulty >= 0.4 ? .green : .blue
                )
                
                Text("MAJORITY adv/elite (0.4)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                Text("Pass 2:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.degreeOfDifficulty >= 1.0 ? thresholds.most : Int(Double(thresholds.most) * max(0, min((score.degreeOfDifficulty - 0.4) / 0.6, 1.0))),
                    total: thresholds.most,
                    color: score.degreeOfDifficulty >= 1.0 ? .green : .blue
                )
                
                Text("MOST elite (0.6)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct RunningTumblingMagazine: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Difficulty (same as Standing):")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 4) {
                Text("DoD:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: Int(Double(thresholds.most) * min(min(score.degreeOfDifficulty, 0.5) / 0.5, 1.0)),
                    total: thresholds.most,
                    color: .blue
                )
                
                Text("MOST elite (0.5)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                Text("Max:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: Int(Double(thresholds.max) * min(max(0, score.degreeOfDifficulty - 0.5) / 0.5, 1.0)),
                    total: thresholds.max,
                    color: .purple
                )
                
                Text("MAX adv/elite (0.5)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct StuntsMagazine: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Difficulty (different skills needed):")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 4) {
                Text("4.5:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                SkillCountMagazine(
                    filled: score.difficulty >= 4.5 ? 4 : Int((score.difficulty - 3.5) / 0.5 * 2 + 2),
                    total: 4,
                    color: score.difficulty >= 4.5 ? .green : .orange
                )
                
                Text("4 diff level by MOST")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                Text("DoD:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                SkillCountMagazine(
                    filled: Int(min(score.degreeOfDifficulty / 0.2, 4.0)),
                    total: 4,
                    color: .blue
                )
                
                Text("4 diff adv/elite by MOST")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct TossesMagazine: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text("2.0:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 2.0 ? thresholds.majority : 0,
                    total: thresholds.majority,
                    color: score.difficulty >= 2.0 ? .green : .orange
                )
                
                Text("MAJORITY level in same section")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                Text("1.5:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 1.5 ? thresholds.majority : 0,
                    total: thresholds.majority,
                    color: score.difficulty >= 1.5 ? .green : .orange
                )
                
                Text("MAJORITY level anywhere")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct JumpsMagazine: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text("2.0:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 2.0 ? thresholds.max : 0,
                    total: thresholds.max,
                    color: score.difficulty >= 2.0 ? .green : .orange
                )
                
                Text("MAX: 3 connected OR 2+1 advanced")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct PyramidMagazine: View {
    let score: CategoryScore
    let teamSize: Int
    
    private var thresholds: (majority: Int, most: Int, max: Int) {
        switch teamSize {
        case 5...11: return (5, 6, 10)
        case 12...17: return (6, 7, 12)
        case 18...22: return (9, 10, 18)
        case 23...30: return (11, 12, 22)
        default: return (6, 7, 12)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Difficulty (up to 4.0):")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 4) {
                Text("Level-appropriate skills:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 3.5 ? 4 : 0,
                    total: 4,
                    color: score.difficulty >= 3.5 ? .green : .orange
                )
                
                Text("4+ level skills anywhere")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 4) {
                Text("Total skills:")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                BulletMagazine(
                    filled: score.difficulty >= 4.0 ? 30 : Int(score.difficulty * 7.5),
                    total: 30,
                    color: score.difficulty >= 4.0 ? .green : .orange
                )
                
                Text("30+ for max difficulty")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct BulletMagazine: View {
    let filled: Int
    let total: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(index < filled ? color : Color.gray.opacity(0.3))
                    .frame(width: 6, height: 6)
            }
        }
    }
}

struct SkillCountMagazine: View {
    let filled: Int
    let total: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<total, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(index < filled ? color : Color.gray.opacity(0.3))
                    .frame(width: 12, height: 8)
            }
        }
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
        .background(Color.gray.opacity(0.12))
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
        .background(Color.white.opacity(0.9))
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
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return RoutineScoringView(team: team)
}
