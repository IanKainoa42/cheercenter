import Foundation

// MARK: - Section Management Data Models

enum SectionPlacement: Equatable {
    case beginning
    case after(Int16)
    case end
}

enum PlacementChoice: String, CaseIterable, Identifiable {
    case beginning = "Beginning"
    case after = "After Section"
    case end = "End"
    
    var id: String { rawValue }
}
