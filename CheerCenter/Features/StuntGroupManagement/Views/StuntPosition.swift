import SwiftUI

/// A centralized configuration model for stunt group positions.
enum StuntPosition {
    struct Configuration: Identifiable, Hashable {
        let id: StuntRole
        let key: String
        let title: String
        let color: Color
        let icon: String
        let isRequired: Bool
    }

    static let all: [Configuration] = [
        flyer, spotter, mainBase, sideBase, frontSpot
    ]

    static let flyer = Configuration(
        id: .flyer, key: "flyer", title: NSLocalizedString("Flyer", comment: "Stunt role name"),
        color: .blue, icon: "person.fill", isRequired: true
    )
    static let spotter = Configuration(
        id: .spotter, key: "spotter", title: NSLocalizedString("Spotter", comment: "Stunt role name"),
        color: .green, icon: "person.fill", isRequired: true
    )
    static let mainBase = Configuration(
        id: .mainBase, key: "mainBase", title: NSLocalizedString("Main Base", comment: "Stunt role name"),
        color: .orange, icon: "person.fill", isRequired: true
    )
    static let sideBase = Configuration(
        id: .sideBase, key: "sideBase", title: NSLocalizedString("Side Base", comment: "Stunt role name"),
        color: .purple, icon: "person.fill", isRequired: false
    )
    static let frontSpot = Configuration(
        id: .frontSpot, key: "frontSpot", title: NSLocalizedString("Front Spot", comment: "Stunt role name"),
        color: .red, icon: "person.fill", isRequired: false
    )

    static func forRole(_ role: StuntRole) -> Configuration {
        switch role {
        case .flyer: return Self.flyer
        case .spotter: return Self.spotter
        case .mainBase: return Self.mainBase
        case .sideBase: return Self.sideBase // Corrected to use Self.sideBase
        case .frontSpot: return Self.frontSpot
        }
    }
}
