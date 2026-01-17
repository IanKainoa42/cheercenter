import Foundation

extension PracticeSession {
    // Static formatter to avoid expensive recreation
    private static let sectionDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// Transient property used for grouping sessions by date in FetchRequests.
    /// Returns a string in "yyyy-MM-dd" format.
    @objc var sectionIdentifier: String {
        guard let date = date else { return "" }
        return Self.sectionDateFormatter.string(from: date)
    }
}
