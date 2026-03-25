//
//  PerformanceStatus+UI.swift
//  CheerCenter
//
//  SwiftUI extensions for CheerRulesKit's PerformanceStatus.
//

import SwiftUI
import CheerRulesKit

extension PerformanceStatus: Identifiable {
    public var id: String { rawValue }
}

extension PerformanceStatus {
    var color: Color {
        switch self {
        case .hit: return .green
        case .athleteFall: return .yellow
        case .majorAthleteFall: return .orange
        case .buildingBobble: return .yellow
        case .buildingFall: return .red
        case .majorBuildingFall: return .purple
        case .boundaryViolation: return .blue
        case .timeLimitViolation: return .blue
        case .divisionViolation: return .purple
        case .imagePolicyUniform: return .cyan
        case .imagePolicyAPS: return .cyan
        case .usasfGeneralRules: return .cyan
        case .usasfBuildingOutOfLevel: return .cyan
        case .usasfAllLevelRules: return .purple
        case .missedSkill: return .gray
        case .notAttempted: return .gray
        case .multipleIssues: return .orange
        }
    }

    var iconName: String {
        switch self {
        case .hit: return "checkmark.seal.fill"
        case .athleteFall: return "figure.fall"
        case .majorAthleteFall: return "figure.fall.circle.fill"
        case .buildingBobble: return "arrow.up.and.down"
        case .buildingFall: return "exclamationmark.triangle"
        case .majorBuildingFall: return "exclamationmark.triangle.fill"
        case .boundaryViolation: return "rectangle.slash"
        case .timeLimitViolation: return "clock.badge.exclamationmark"
        case .divisionViolation: return "person.2.slash"
        case .imagePolicyUniform: return "tshirt"
        case .imagePolicyAPS: return "eye.slash"
        case .usasfGeneralRules: return "book.closed"
        case .usasfBuildingOutOfLevel: return "scale.3d"
        case .usasfAllLevelRules: return "book.fill"
        case .missedSkill: return "nosign"
        case .notAttempted: return "minus.circle"
        case .multipleIssues: return "exclamationmark.3"
        }
    }
}
