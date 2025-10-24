import Foundation
import CoreData

// MARK: - Analytics Service Helper Functions

extension AnalyticsService {
    func calculateAthleteRankings(for team: Team, in backgroundContext: NSManagedObjectContext) throws -> [AthleteRanking] {
        // Resolve team in background context
        guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
            throw DataServiceError.fetchFailed(NSError(domain: "AnalyticsService", code: 1_002, userInfo: [NSLocalizedDescriptionKey: "Team not found in context"]))
        }
        
        // Fetch athletes for the team synchronously
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", teamInContext)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        // Remove relationship prefetching to avoid Core Data threading issues
        // We'll fetch performances separately in a safer way
        
        let athletes = try backgroundContext.fetch(request)
        
        // Fetch all performances for athletes in background context safely
        let athleteObjectIDs = athletes.map { $0.objectID }
        let performancesRequest: NSFetchRequest<SkillPerformance> = SkillPerformance.fetchRequest()
        performancesRequest.predicate = NSPredicate(format: "athlete IN %@", athleteObjectIDs)
        let allPerformances = try backgroundContext.fetch(performancesRequest)
        
        // Group performances by athlete object ID, filtering out performances with nil athletes
        var performancesByAthlete: [NSManagedObjectID: [SkillPerformance]] = [:]
        for performance in allPerformances {
            guard let athlete = performance.athlete, CoreDataSafetyUtils.isValidObject(athlete) else { continue }
            let athleteID = athlete.objectID
            if performancesByAthlete[athleteID] == nil {
                performancesByAthlete[athleteID] = []
            }
            performancesByAthlete[athleteID]?.append(performance)
        }
        
        // Calculate rankings
        let rankings = athletes.compactMap { athlete -> AthleteRanking? in
            guard let athletePerformances = performancesByAthlete[athlete.objectID],
                  !athletePerformances.isEmpty else {
                return nil
            }
            
            let hitRate = self.calculateHitRate(from: athletePerformances)
            return AthleteRanking(
                athlete: athlete,
                rank: 0, // Will be set after sorting
                metric: "Hit Rate",
                value: hitRate
            )
        }
        
        // Sort by hit rate descending and assign ranks
        let sortedRankings = rankings.sorted { $0.value > $1.value }
        return sortedRankings.enumerated().map { index, ranking in
            AthleteRanking(
                athlete: ranking.athlete,
                rank: index + 1,
                metric: ranking.metric,
                value: ranking.value
            )
        }
    }
}
