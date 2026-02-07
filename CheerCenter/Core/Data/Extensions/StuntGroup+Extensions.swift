import CoreData
import Foundation

extension StuntGroup {
    /// Returns all athletes assigned to any position in this stunt group
    var allAthletes: Set<Athlete> {
        var members: Set<Athlete> = []
        if let flyer = flyer { members.insert(flyer) }
        if let spotter = spotter { members.insert(spotter) }
        if let mainBase = mainBase { members.insert(mainBase) }
        if let sideBase = sideBase { members.insert(sideBase) }
        if let frontSpot = frontSpot { members.insert(frontSpot) }
        return members
    }

    /// Returns athletes in a standard order: Flyer, Spotter, Main Base, Side Base, Front Spot
    var orderedAthletes: [Athlete] {
        var members: [Athlete] = []
        if let flyer = flyer { members.append(flyer) }
        if let spotter = spotter { members.append(spotter) }
        if let mainBase = mainBase { members.append(mainBase) }
        if let sideBase = sideBase { members.append(sideBase) }
        if let frontSpot = frontSpot { members.append(frontSpot) }
        return members
    }
}
