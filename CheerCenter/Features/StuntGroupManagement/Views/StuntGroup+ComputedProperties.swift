import Foundation

extension StuntGroup {
    /// Calculates the number of filled positions in the stunt group.
    var filledPositionsCount: Int {
        [flyer, spotter, mainBase, sideBase, frontSpot].compactMap { $0 }.count
    }

    /// Safely retrieves the athlete for a given position key.
    /// - Parameter positionKey: The string key for the position (e.g., "flyer").
    /// - Returns: The assigned `Athlete` or `nil`.
    func athlete(for positionKey: String) -> Athlete? {
        switch positionKey {
        case "flyer": return self.flyer // Use self.flyer
        case "spotter": return self.spotter
        case "mainBase": return self.mainBase
        case "sideBase": return self.sideBase
        case "frontSpot": return self.frontSpot
        default: return nil
        }
    }
}