import Foundation
import CoreData

extension StuntGroup {
    /// Returns all athletes in the group, ordered by position:
    /// Flyer -> Spotter -> Main Base -> Side Base -> Front Spot
    var orderedAthletes: [Athlete] {
        var athletes: [Athlete] = []
        if let flyer = self.flyer { athletes.append(flyer) }
        if let spotter = self.spotter { athletes.append(spotter) }
        if let mainBase = self.mainBase { athletes.append(mainBase) }
        if let sideBase = self.sideBase { athletes.append(sideBase) }
        if let frontSpot = self.frontSpot { athletes.append(frontSpot) }
        return athletes
    }

    /// Alias for orderedAthletes to provide a consistent collection of all members
    var allAthletes: [Athlete] {
        orderedAthletes
    }

    /// Calculates the number of filled positions in the stunt group.
    var filledPositionsCount: Int {
        var count = 0
        if flyer != nil { count += 1 }
        if spotter != nil { count += 1 }
        if mainBase != nil { count += 1 }
        if sideBase != nil { count += 1 }
        if frontSpot != nil { count += 1 }
        return count
    }

    /// Checks if the stunt group has the minimum required positions filled (Flyer, Spotter, Main Base).
    var hasRequiredPositions: Bool {
        flyer != nil && spotter != nil && mainBase != nil
    }

    /// Safely retrieves the athlete for a given position key.
    /// - Parameter positionKey: The string key for the position (e.g., "flyer").
    /// - Returns: The assigned `Athlete` or `nil`.
    func athlete(for positionKey: String) -> Athlete? {
        switch positionKey {
        case "flyer": return self.flyer
        case "spotter": return self.spotter
        case "mainBase": return self.mainBase
        case "sideBase": return self.sideBase
        case "frontSpot": return self.frontSpot
        default: return nil
        }
    }
}
