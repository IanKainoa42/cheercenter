//
//  BrandIcon.swift
//  CheerCenter
//
//  Custom chamfered icon set — template-tinted, mark-inspired geometry.
//

import SwiftUI

/// Semantic brand icons (asset-catalog vectors, not SF Symbols).
enum BrandIcon: String, CaseIterable, Identifiable {
    case overview
    case athletes
    case stuntGroups
    case routine
    case scoresheet
    case practice
    case competition
    case more

    case runThrough
    case roster
    case edit
    case play
    case addAthlete
    case difficulty
    case settings

    case hitStreak
    case hitRate
    case deductions
    case teamStats
    case recentActivity

    case chart
    case document
    case plus
    case checkmark
    case warning
    case emptyTeam
    case skills
    case calendar

    var id: String { rawValue }

    /// Asset catalog imageset name (`BrandIcon<case>.imageset`).
    var assetName: String { "BrandIcon\(rawValue)" }

    var accessibilityLabel: String {
        switch self {
        case .overview: return "Overview"
        case .athletes: return "Athletes"
        case .stuntGroups: return "Stunt groups"
        case .routine: return "Routine"
        case .scoresheet: return "Scoresheet"
        case .practice: return "Practice"
        case .competition: return "Competition"
        case .more: return "More"
        case .runThrough: return "Run-through"
        case .roster: return "Roster"
        case .edit: return "Edit"
        case .play: return "Play"
        case .addAthlete: return "Add athlete"
        case .difficulty: return "Difficulty"
        case .settings: return "Settings"
        case .hitStreak: return "Hit streak"
        case .hitRate: return "Hit rate"
        case .deductions: return "Deductions"
        case .teamStats: return "Team stats"
        case .recentActivity: return "Recent activity"
        case .chart: return "Chart"
        case .document: return "Document"
        case .plus: return "Add"
        case .checkmark: return "Complete"
        case .warning: return "Warning"
        case .emptyTeam: return "Team"
        case .skills: return "Skills"
        case .calendar: return "Calendar"
        }
    }

    /// Template `Image` for tab bars and UIKit chrome.
    @MainActor
    func image(pointSize: CGFloat = 22) -> Image {
        Image(uiImage: BrandIconUIImage.make(self, pointSize: pointSize))
            .renderingMode(.template)
    }
}