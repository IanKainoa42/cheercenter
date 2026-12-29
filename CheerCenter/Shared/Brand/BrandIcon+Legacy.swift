//
//  BrandIcon+Legacy.swift
//  CheerCenter
//

import Foundation

extension BrandIcon {
    /// Maps prior SF Symbol names to the closest brand glyph (for gradual migration).
    static func legacyOrNil(systemName: String) -> BrandIcon? {
        switch systemName {
        case "person.3.fill", "person.3":
            return .emptyTeam
        case "person.crop.circle.badge.plus", "person.badge.plus":
            return .addAthlete
        case "chart.bar.doc.horizontal", "chart.bar.doc.horizontal.fill": return .runThrough
        case "link": return .routine
        case "list.bullet.rectangle", "list.bullet.rectangle.fill": return .routine
        case "trophy", "trophy.fill", "trophy.circle": return .competition
        case "star.fill", "star.circle", "star.circle.fill": return .skills
        case "play.fill", "play.circle.fill": return .play
        case "pencil": return .edit
        case "checklist", "checkmark.circle.fill", "checkmark.shield.fill": return .difficulty
        case "flame.fill": return .hitStreak
        case "target": return .hitRate
        case "clock.arrow.circlepath": return .recentActivity
        case "minus.circle.fill": return .deductions
        case "chart.bar": return .chart
        case "chart.bar.fill", "chart.line.uptrend.xyaxis.circle": return .teamStats
        case "doc.on.doc", "doc.text.fill", "doc.text.magnifyingglass", "doc.text": return .document
        case "square.grid.3x3", "square.grid.3x3.fill": return .scoresheet
        case "calendar", "calendar.badge.plus": return .calendar
        case "plus", "plus.circle.fill": return .plus
        case "exclamationmark.triangle", "exclamationmark.triangle.fill", "exclamationmark.shield.fill":
            return .warning
        case "gearshape", "gear": return .settings
        case "sparkles": return .checkmark
        case "book.fill": return .document
        case "ellipsis.circle", "ellipsis": return .more
        default: return nil
        }
    }

    static func legacy(systemName: String) -> BrandIcon {
        legacyOrNil(systemName: systemName) ?? .document
    }
}