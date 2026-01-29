import Foundation

extension NumberFormatter {
    /// Cached ordinal number formatter (e.g., 1st, 2nd, 3rd)
    /// Creating NumberFormatter is expensive, so reuse this static instance.
    static let ordinal: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter
    }()
}
