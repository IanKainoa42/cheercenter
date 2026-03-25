import CheerRulesKit
import CoreData
import Foundation

/// Concrete implementation of ScoringServiceProtocol
/// Provides routine scoring and compliance functionality with proper error handling and Core Data integration.
/// All Core Data access is performed on the context's queue via `performAndWait` for thread safety.
class ScoringService {
    /// A private struct to hold the results of skill categorization.
    private struct SkillCategorizationData {
        let standingTumblingSkills: Set<String>
        let runningTumblingSkills: Set<String>
        let stuntSkills: Set<String>
        let tossSkills: Set<String>
    }

    /// A DTO to safely pass skill data between methods without requiring managed object access.
    private struct SkillDTO {
        let name: String?
        let sectionName: String?
    }

    let context: NSManagedObjectContext

    // MARK: - Cached Data

    // Cached skill sets for performance
    private var standingTumblingSkillNames: Set<String> = []
    private var runningTumblingSkillNames: Set<String> = []
    private var stuntSkills: Set<String> = []
    private var tossSkills: Set<String> = []
    private var isInitialized = false

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - DataServiceProtocol Implementation

    func save() throws {
        var saveError: Error?
        context.performAndWait {
            guard self.context.hasChanges else { return }
            do {
                try self.context.save()
            } catch {
                saveError = error
            }
        }
        if let saveError {
            throw saveError
        }
    }

    func rollback() {
        context.performAndWait {
            self.context.rollback()
        }
    }

    func refresh<T: NSManagedObject>(_ object: T) {
        context.performAndWait {
            self.context.refresh(object, mergeChanges: false)
        }
    }

    // MARK: - ScoringServiceProtocol Implementation

    func calculateRoutineScore(for team: Team) throws -> RoutineScore? {
        var result: RoutineScore?
        var calcError: Error?

        context.performAndWait {
            guard let routine = team.routine else { return }

            let request: NSFetchRequest<Skill> = Skill.fetchRequest()
            request.predicate = NSPredicate(format: "routine == %@", routine)

            do {
                let skills = try self.context.fetch(request)
                guard !skills.isEmpty else { return }

                let classifier = self.ensureClassifierReady(using: skills)
                let teamSnapshot = self.createTeamSnapshot(from: team, skills: skills, routine: routine)
                result = CheerCenter.calculateRoutineScore(
                    teamSnapshot: teamSnapshot, classifier: classifier)
            } catch {
                calcError = error
            }
        }

        if let calcError {
            throw calcError
        }
        return result
    }

    func generateScoringGuidance(for team: Team) throws -> [ScoringGuidance] {
        var result: [ScoringGuidance] = []
        var calcError: Error?

        context.performAndWait {
            guard let routine = team.routine else {
                result = [
                    ScoringGuidance(
                        category: "General", message: "No routine found for team", priority: .high),
                ]
                return
            }

            let request: NSFetchRequest<Skill> = Skill.fetchRequest()
            request.predicate = NSPredicate(format: "routine == %@", routine)

            do {
                let skills = try self.context.fetch(request)
                guard !skills.isEmpty else {
                    result = [
                        ScoringGuidance(
                            category: "General",
                            message: "No skills found in routine",
                            priority: .high),
                    ]
                    return
                }

                let classifier = self.ensureClassifierReady(using: skills)
                let teamSnapshot = self.createTeamSnapshot(from: team, skills: skills, routine: routine)

                let score = CheerCenter.calculateRoutineScore(
                    teamSnapshot: teamSnapshot, classifier: classifier)

                result = CheerCenter.generateScoringGuidance(
                    standingScore: score.standingTumbling,
                    runningScore: score.runningTumbling,
                    stuntsScore: score.stunts,
                    teamSize: teamSnapshot.size
                )
            } catch {
                calcError = error
            }
        }

        if let calcError {
            throw calcError
        }
        return result
    }

    func validateRoutineCompliance(for team: Team) throws -> [ComplianceIssue] {
        var issues: [ComplianceIssue] = []
        var validationError: Error?

        context.performAndWait {
            guard let routine = team.routine else {
                issues.append(
                    ComplianceIssue(
                        issue: "No routine found for team",
                        severity: .high,
                        suggestion: "Create a routine before validation"
                    ))
                return
            }

            let request: NSFetchRequest<Skill> = Skill.fetchRequest()
            request.predicate = NSPredicate(format: "routine == %@", routine)

            do {
                let skills = try self.context.fetch(request)

                // Check for minimum skill count
                if skills.count < AppConfiguration.Scoring.minimumSkillsRequired {
                    issues.append(
                        ComplianceIssue(
                            issue: "Insufficient skills in routine",
                            severity: .high,
                            suggestion:
                                "Add more skills to meet minimum requirements (\(AppConfiguration.Scoring.minimumSkillsRequired) required)"
                        ))
                }

                // Check for level-appropriate skills
                let inappropriateSkills = skills.filter { skill in
                    guard let difficulty = skill.difficulty else { return false }
                    return difficulty == "Elite"
                        && team.level < AppConfiguration.Scoring.eliteLevelThreshold
                }

                if !inappropriateSkills.isEmpty {
                    issues.append(
                        ComplianceIssue(
                            issue: "Skills inappropriate for team level",
                            severity: .critical,
                            suggestion:
                                "Remove or replace elite skills with level-appropriate alternatives"
                        ))
                }

                // Check for required categories
                let categorySkills = Set(skills.compactMap { $0.sectionName })
                let missingCategories = AppConfiguration.Scoring.requiredCategories.filter {
                    !categorySkills.contains($0)
                }

                if !missingCategories.isEmpty {
                    issues.append(
                        ComplianceIssue(
                            issue:
                                "Missing required skill categories: \(missingCategories.joined(separator: ", "))",
                            severity: .high,
                            suggestion: "Add skills from missing categories to complete routine"
                        ))
                }
            } catch {
                validationError = error
            }
        }

        if let validationError {
            throw validationError
        }
        return issues
    }

    // MARK: - Private Helper Methods

    /// Creates a snapshot of team data for pure scoring calculations.
    /// Must be called on the context's queue (inside performAndWait).
    private func createTeamSnapshot(from team: Team, skills: [Skill], routine: Routine? = nil)
        -> TeamSnapshot {
        let teamSize = team.effectiveAthleteCount
        let jumpBlockConfig = routine?.jumpBlockConfiguration

        let skillSnapshots = skills.compactMap { skill -> SkillSnapshot? in
            guard let name = skill.name, !name.isEmpty else { return nil }

            let difficulty = skill.difficulty
            let sectionName = skill.sectionName
            var stuntGroupHasMembers = false
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                for group in stuntGroups {
                    if group.flyer != nil || group.spotter != nil || group.mainBase != nil
                        || group.sideBase != nil || group.frontSpot != nil {
                        stuntGroupHasMembers = true
                        break
                    }
                }
            }

            let athleteCount = skill.athletes?.count ?? 0

            var athleteIDs = Set<String>()
            if let athletes = skill.athletes as? Set<NSManagedObject> {
                athletes.forEach {
                    athleteIDs.insert($0.objectID.uriRepresentation().absoluteString)
                }
            }

            let groupCount: Int = {
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    return stuntGroups.count
                }
                return 0
            }()

            return SkillSnapshot(
                name: name,
                difficulty: difficulty ?? "Level Appropriate",
                sectionName: sectionName,
                stuntGroupHasMembers: stuntGroupHasMembers,
                athleteCount: athleteCount,
                groupCount: groupCount,
                athleteIDs: athleteIDs,
                tags: []
            )
        }

        return TeamSnapshot(
            size: teamSize, skills: skillSnapshots, jumpBlockConfiguration: jumpBlockConfig)
    }

    private func createSkillClassifier() -> SkillClassifier {
        SkillClassifier(
            standingTumbling: standingTumblingSkillNames,
            runningTumbling: runningTumblingSkillNames,
            stunts: stuntSkills,
            tosses: tossSkills,
            jumpKeywords: AppConfiguration.Scoring.jumpSkillKeywords
        )
    }

    /// Ensures classifier data is available. If not yet initialized,
    /// lazily builds classification sets from the provided skills.
    /// Must be called on the context's queue (inside performAndWait).
    private func ensureClassifierReady(using skills: [Skill]) -> SkillClassifier {
        if !isInitialized {
            let skillDTOs = skills.map { SkillDTO(name: $0.name, sectionName: $0.sectionName) }
            let categorized = categorizeSkills(skillDTOs)
            self.standingTumblingSkillNames = categorized.standingTumblingSkills
            self.runningTumblingSkillNames = categorized.runningTumblingSkills
            self.stuntSkills = categorized.stuntSkills
            self.tossSkills = categorized.tossSkills
            self.isInitialized = true
        }
        return createSkillClassifier()
    }

    /// Categorizes skills in a single pass for efficiency
    private func categorizeSkills(_ skills: [SkillDTO]) -> SkillCategorizationData {
        var standingTumblingSkills: Set<String> = []
        var runningTumblingSkills: Set<String> = []
        var stuntSkills: Set<String> = []
        var tossSkills: Set<String> = []

        for skill in skills {
            guard let name = skill.name, let sectionName = skill.sectionName else { continue }

            let upperSectionName = sectionName.uppercased()
            let upperSkillName = name.uppercased()

            if upperSectionName.contains("STANDING") || upperSectionName.contains("TUMBLING") {
                if upperSkillName.contains("RUNNING") || upperSkillName.contains("PASS") {
                    runningTumblingSkills.insert(upperSkillName)
                } else {
                    standingTumblingSkills.insert(upperSkillName)
                }
            } else if upperSectionName.contains("STUNT") {
                stuntSkills.insert(upperSkillName)
            } else if upperSectionName.contains("TOSS") {
                tossSkills.insert(upperSkillName)
            }
        }

        return SkillCategorizationData(
            standingTumblingSkills: standingTumblingSkills,
            runningTumblingSkills: runningTumblingSkills,
            stuntSkills: stuntSkills,
            tossSkills: tossSkills
        )
    }
}
