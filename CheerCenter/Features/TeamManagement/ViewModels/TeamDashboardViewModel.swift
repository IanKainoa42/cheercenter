import Combine
import CoreData
import Foundation
import SwiftUI

struct AthleteStat: Identifiable {
    let id: UUID
    let name: String
    let value: String
    let subValue: String?
}

struct ProblematicSkill: Identifiable {
    let id: UUID
    let name: String
    let hitRate: Double
    let attempts: Int
    let misses: Int
}

struct CategoryHitRate: Identifiable {
    let id = UUID()
    let category: String
    let hitRate: Double
    let attempts: Int
}

struct SkillDeductionStat: Identifiable {
    let id: UUID
    let skillName: String
    let deductionCount: Int
    let totalDeductionPoints: Double
}

/// ViewModel for the Team Dashboard
@MainActor
class TeamDashboardViewModel: ObservableObject {
    let team: Team
    private let context: NSManagedObjectContext
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Published Properties

    @Published var skillCounts: [CategorySkillCount] = []
    @Published var currentHitStreak: Int = 0
    @Published var runThroughsLast7Days: Int = 0
    @Published var upcomingCompetition: Competition?
    @Published var daysUntilCompetition: Int?
    @Published var attendanceRate: Double = 0.0
    @Published var teamHitProbability: Double = 1.0  // 0.0 to 1.0
    @Published var skillsWithPerformanceData: Int = 0  // Skills that have been tracked

    // MARK: - Enhanced Team Stats
    @Published var totalDeductions: Double = 0.0
    @Published var skillsThrown: Int = 0
    @Published var skillsHit: Int = 0
    @Published var hitPercentage: Double = 0.0

    // Advanced Stats "ESPN Style"
    @Published var problematicSkills: [ProblematicSkill] = []
    @Published var categoryStats: [CategoryHitRate] = []
    @Published var mostDeductedSkills: [SkillDeductionStat] = []

    // Leaderboards
    @Published var topHitRateAthletes: [AthleteStat] = []
    @Published var hardestWorkerAthletes: [AthleteStat] = []
    @Published var lowestWorkloadAthletes: [AthleteStat] = []
    @Published var lowestHitRateAthletes: [AthleteStat] = []

    // MARK: - Initialization

    init(team: Team, context: NSManagedObjectContext) {
        self.team = team
        self.context = context

        setupObservers()
        refreshData()
    }

    private func setupObservers() {
        // Refresh when relevant notification occurs
        NotificationCenter.default.publisher(for: .athleteDataChanged)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshData() }
            .store(in: &cancellables)

        // Assuming we might have a notification for practice/routine changes too
        // For now, we will rely on onAppear calls to refreshData as well
    }

    func refreshData() {
        loadSkillCounts()
        calculateStats()
        calculateLeaderboards()
        calculateAdvancedStats()
        loadCompetitionInfo()
    }

    // MARK: - Data Loading

    private func loadSkillCounts() {
        skillCounts = SkillCountingService.shared.getSkillCountsForTeam(team)
    }

    private func calculateStats() {
        guard let sessions = team.practiceSessions as? Set<PracticeSession> else {
            currentHitStreak = 0
            runThroughsLast7Days = 0
            totalDeductions = 0.0
            skillsThrown = 0
            skillsHit = 0
            hitPercentage = 0.0
            return
        }

        let sortedSessions = sessions.sorted {
            ($0.date ?? Date.distantPast) < ($1.date ?? Date.distantPast)
        }
        let now = Date()
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now

        // 1. Calculate Run-Throughs in Last 7 Days
        runThroughsLast7Days =
            sortedSessions.filter { session in
                guard let date = session.date else { return false }
                return date >= sevenDaysAgo && date <= now
            }.count

        // 2. Calculate Hit Streak
        // Definition of "Hit": Functionally, a session with 0 deductions or explicit "Hit" status.
        // We'll look at the performances in the session.
        // For 'Team' streak, we might define it as consecutive 'Zero Deduction' sessions given the context.
        // Or if we track 'Hit' boolean on session.

        // Let's assume a "Hit" session means ZERO total deductions for the team in that session.

        var streak = 0
        // Iterate backwards from most recent
        for session in sortedSessions.reversed() {
            let performances = session.performances as? Set<SkillPerformance> ?? []
            let totalDeductions = performances.reduce(0.0) { $0 + ($1.deductionValue) }

            // If we have performances and 0 deductions, it's a hit.
            // If no performances, it doesn't count as a hit or miss? Or maybe exclude?
            // Let's assume a valid session must have performances.
            if !performances.isEmpty {
                if totalDeductions == 0 {
                    streak += 1
                } else {
                    break  // Streak broken
                }
            }
        }
        currentHitStreak = streak

        // 3. Calculate Team Hit Probability (Joint Probability)
        // P(Team Hit) = P(Skill 1 Hit) * P(Skill 2 Hit) * ... * P(Skill N Hit)

        var jointProbability = 1.0
        var trackedSkillCount = 0

        if let routine = team.routine, let skills = routine.skills as? Set<Skill>, !skills.isEmpty {
            for skill in skills {
                let performances = skill.performances as? Set<SkillPerformance> ?? []
                let attempts = performances.count
                if attempts > 0 {
                    // Logic: A hit is 0 deduction.
                    let hits = performances.lazy.filter { $0.deductionValue == 0 }.count
                    let skillProbability = Double(hits) / Double(attempts)
                    jointProbability *= skillProbability
                    trackedSkillCount += 1
                } else {
                    // No history for this skill yet. Assume 100% or exclude?
                    // Mathematically, 1.0 is neutral for multiplication.
                    // If we assume 0, the whole team prob becomes 0 which is demotivating for new routines.
                    // Let's assume 1.0 (innocent until proven guilty).
                    jointProbability *= 1.0
                }
            }
        } else {
            // No routine or skills.
            jointProbability = 0.0
        }

        teamHitProbability = jointProbability
        skillsWithPerformanceData = trackedSkillCount

        // 4. Calculate Enhanced Team Stats (Cumulative)
        var cumulativeDeductions = 0.0
        var totalAttempts = 0
        var totalHits = 0

        for session in sessions {
            let performances = session.performances as? Set<SkillPerformance> ?? []
            for performance in performances {
                cumulativeDeductions += performance.deductionValue

                // Assuming every performance entry counts as a "thrown" skill
                totalAttempts += 1
                if performance.deductionValue == 0 {
                    totalHits += 1
                }
            }
        }

        totalDeductions = cumulativeDeductions
        skillsThrown = totalAttempts
        skillsHit = totalHits
        hitPercentage = totalAttempts > 0 ? (Double(totalHits) / Double(totalAttempts)) : 0.0
    }

    private func calculateLeaderboards() {
        guard let athletes = team.athletes as? Set<Athlete> else { return }

        var hitRates: [(Athlete, Double, Int)] = []  // Athlete, Rate, Attempts
        var workloads: [(Athlete, Int, Double)] = []  // Athlete, Skill Count, Deductions

        for athlete in athletes {
            let metrics = CompetitiveCalculator.calculate(for: athlete, team: team)

            // Hit Rate Logic
            let rate =
                metrics.seasonAttempts > 0
                ? Double(metrics.seasonHits) / Double(metrics.seasonAttempts) : 0.0
            hitRates.append((athlete, rate, metrics.seasonAttempts))

            // Workload Logic (Logic from CompetitiveCalculator uses skills count)
            // recalculating purely for display or relying on metrics?
            // Metrics has 'teamRankWorkload' but not raw value exposed easily except via re-calc
            // Let's use metrics.seasonAttempts as a proxy for 'Hardest Routine' participation?
            // Or better, count the skills assigned.
            let skillCount = (athlete.skills?.count ?? 0)
            workloads.append((athlete, skillCount, metrics.seasonDeductions))
        }

        // Top Hit Rate (Min 5 attempts to be significant)
        topHitRateAthletes =
            hitRates
            .filter { $0.2 >= 5 }
            .sorted { $0.1 > $1.1 }
            .prefix(5)
            .map { athlete, rate, attempts in
                AthleteStat(
                    id: athlete.id ?? UUID(),
                    name: athlete.name ?? "Unknown",
                    value: String(format: "%.1f%%", rate * 100),
                    subValue: "\(attempts) attempts"
                )
            }

        // Hardest Worker (Most Skills)
        hardestWorkerAthletes =
            workloads
            .sorted { $0.1 > $1.1 }
            .prefix(5)
            .map { athlete, count, deductions in
                AthleteStat(
                    id: athlete.id ?? UUID(),
                    name: athlete.name ?? "Unknown",
                    value: "\(count)",
                    subValue: String(format: "skills • -%.1f pts", deductions)
                )
            }

        // Weakest Areas (Lowest Hit Rate, Min 5 attempts)
        // We only show this if there are actually misses (rate < 100%)
        lowestHitRateAthletes =
            hitRates
            .filter { $0.2 >= 5 && $0.1 < 1.0 }
            .sorted { $0.1 < $1.1 }
            .prefix(3)
            .map { athlete, rate, attempts in
                AthleteStat(
                    id: athlete.id ?? UUID(),
                    name: athlete.name ?? "Unknown",
                    value: String(format: "%.1f%%", rate * 100),
                    subValue: "\(attempts - Int(Double(attempts) * rate)) misses"
                )
            }

        // Lightest Load (Fewest Skills)
        lowestWorkloadAthletes =
            workloads
            .sorted { $0.1 < $1.1 }
            .prefix(5)
            .map { athlete, count, deductions in
                AthleteStat(
                    id: athlete.id ?? UUID(),
                    name: athlete.name ?? "Unknown",
                    value: "\(count)",
                    subValue: String(format: "skills • -%.1f pts", deductions)
                )
            }
    }

    private func calculateAdvancedStats() {
        guard let routine = team.routine, let skills = routine.skills as? Set<Skill> else {
            problematicSkills = []
            categoryStats = []
            return
        }

        var skillStats: [ProblematicSkill] = []
        var sectionStats: [String: (hits: Int, attempts: Int)] = [:]

        for skill in skills {
            let performances = skill.performances as? Set<SkillPerformance> ?? []
            let attempts = performances.count

            if attempts > 0 {
                let hits = performances.lazy.filter { $0.deductionValue == 0 }.count
                let misses = attempts - hits
                let rate = Double(hits) / Double(attempts)

                // 1. Problematic Skills
                // Threshold: At least 5 attempts, and less than 95% hit rate to be worth flagging
                if attempts >= 5 && rate < 0.95 {
                    skillStats.append(
                        ProblematicSkill(
                            id: skill.id ?? UUID(),
                            name: skill.name ?? "Unknown Skill",
                            hitRate: rate,
                            attempts: attempts,
                            misses: misses
                        ))
                }

                // 2. Category Stats
                let category = skill.sectionName ?? "Unassigned"
                var current = sectionStats[category] ?? (0, 0)
                current.hits += hits
                current.attempts += attempts
                sectionStats[category] = current
            }
        }

        // Sort Problematic Skills: Lowest hit rate first
        problematicSkills = skillStats.sorted { $0.hitRate < $1.hitRate }

        // Format Category Stats
        categoryStats = sectionStats.map { key, value in
            let rate = value.attempts > 0 ? Double(value.hits) / Double(value.attempts) : 0.0
            return CategoryHitRate(category: key, hitRate: rate, attempts: value.attempts)
        }.sorted { $0.hitRate > $1.hitRate }  // Highest hit rate first (strengths vs weaknesses)

        // 3. Most Deducted Skills (from Competitions)
        calculateMostDeductedSkills()
    }

    private func calculateMostDeductedSkills() {
        guard let competitions = team.competitions as? Set<Competition> else {
            mostDeductedSkills = []
            return
        }

        var skillStats: [UUID: (name: String, count: Int, points: Double)] = [:]

        for competition in competitions {
            if let deductions = competition.deductions as? Set<CompetitionDeduction> {
                for deduction in deductions {
                    if let skill = deduction.skill, let skillId = skill.id {
                        let current =
                            skillStats[skillId] ?? (
                                name: skill.name ?? "Unknown", count: 0, points: 0.0
                            )
                        skillStats[skillId] = (
                            name: current.name,
                            count: current.count + 1,
                            points: current.points + deduction.amount
                        )
                    }
                }
            }
        }

        mostDeductedSkills = skillStats.map { id, data in
            SkillDeductionStat(
                id: id,
                skillName: data.name,
                deductionCount: data.count,
                totalDeductionPoints: data.points
            )
        }.sorted { $0.deductionCount > $1.deductionCount }  // Sort by frequency
            .prefix(5)  // Top 5
            .map { $0 }
    }

    private func loadCompetitionInfo() {
        guard let competitions = team.competitions as? Set<Competition> else {
            upcomingCompetition = nil
            daysUntilCompetition = nil
            return
        }

        let now = Date()
        // Find the next upcoming competition
        let upcoming =
            competitions
            .filter { ($0.date ?? Date.distantPast) >= now }
            .sorted { ($0.date ?? Date.distantPast) < ($1.date ?? Date.distantPast) }
            .first

        upcomingCompetition = upcoming

        if let date = upcoming?.date {
            let calendar = Calendar.current
            let components = calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date))
            daysUntilCompetition = components.day
        } else {
            daysUntilCompetition = nil
        }
    }
}
