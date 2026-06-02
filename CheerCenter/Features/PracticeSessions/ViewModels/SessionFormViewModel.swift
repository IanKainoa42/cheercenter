//
//  SessionFormViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import Combine
import CoreData
import Foundation
import SwiftUI

/// Manages form state and validation for creating practice sessions
@MainActor
final class SessionFormViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var runThruType: RunThruType = .fullOut
    @Published var selectedSections: Set<String> = []
    @Published var attendanceStatuses: [Athlete: AttendanceStatus] = [:]
    @Published var reportedMistakes: [PartialMistakeReport] = []
    @Published var excludedSkills: [Athlete: Set<Skill>] = [:]
    @Published var selectedSkills: Set<Skill> = []
    @Published var attemptedStuntGroups: [Skill: Set<StuntGroup>] = [:]

    // Cached Sorted Data for Performance
    @Published private(set) var teamAthletes: [Athlete] = []
    @Published private(set) var allRoutineSkills: [Skill] = []
    @Published private(set) var allStuntGroups: [StuntGroup] = []
    @Published private(set) var availableSections: [String] = []

    // MARK: - Constants

    private static let maxFocusLength = 100
    private static let maxNotesLength = 500

    // MARK: - Dependencies

    private weak var team: Team?

    // MARK: - Computed Properties

    var isFormValid: Bool {
        validateForm().isEmpty
    }

    var hasUnsavedChanges: Bool {
        !focus.isEmpty || !notes.isEmpty || !reportedMistakes.isEmpty
    }

    // MARK: - Initialization

    init(team: Team? = nil) {
        self.team = team
        updateCaches()
    }

    // MARK: - Public Methods

    func setTeam(_ team: Team) {
        self.team = team
        updateCaches()
    }

    func updateCaches() {
        guard let team = self.team else {
            self.teamAthletes = []
            self.allRoutineSkills = []
            self.allStuntGroups = []
            self.availableSections = []
            return
        }

        self.teamAthletes = (team.athletes as? Set<Athlete> ?? []).sorted {
            $0.name ?? "" < $1.name ?? ""
        }

        self.allRoutineSkills = (team.routine?.skills as? Set<Skill> ?? []).sorted {
            $0.name ?? "" < $1.name ?? ""
        }

        self.allStuntGroups = (team.stuntGroups as? Set<StuntGroup> ?? []).sorted {
            $0.name ?? "" < $1.name ?? ""
        }

        // ⚡ Bolt: Use .lazy.compactMap to avoid multiple intermediate array allocations
        // and evaluate operations lazily before creating the final Set.
        let names = self.allRoutineSkills.lazy.compactMap { skill -> String? in
            let trimmed = skill.sectionName?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            return (trimmed?.isEmpty == false) ? trimmed : nil
        }

        self.availableSections = Set(names).sorted()
    }

    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""

        // Reset form-specific state
        runThruType = .fullOut
        selectedSections.removeAll()
        attendanceStatuses.removeAll()
        reportedMistakes.removeAll()
        excludedSkills.removeAll()

        // Initialize selectedSkills to all skills for Full Out
        selectedSkills = Set(allRoutineSkills)

        initializeAttendanceStatuses()
    }

    func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        runThruType = .fullOut
        selectedSections.removeAll()
        attendanceStatuses.removeAll()
        reportedMistakes.removeAll()
        excludedSkills.removeAll()
        selectedSkills.removeAll()
        attemptedStuntGroups.removeAll()
    }

    /// Validates the current form data.
    /// - Returns: An array of validation error messages, empty if valid.
    func validateForm() -> [String] {
        var errors: [String] = []

        if focus.count > Self.maxFocusLength {
            errors.append("Focus cannot exceed \(Self.maxFocusLength) characters")
        }

        if notes.count > Self.maxNotesLength {
            errors.append("Notes cannot exceed \(Self.maxNotesLength) characters")
        }

        return errors
    }

    func initializeAttendanceStatuses() {
        var updated: [Athlete: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete] == nil {
                updated[athlete] = AttendanceStatus.present
            }
        }
        attendanceStatuses = updated
    }

    // MARK: - Mistake Management

    func removeMistake(_ mistake: PartialMistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
    }

    func canAddMistake(_ newMistake: PartialMistakeReport) -> Bool {
        !reportedMistakes.contains { existingMistake in
            // Compare by ID if both have skills, or by objectID if both skills are non-nil
            let skillsMatch: Bool
            if let existingSkill = existingMistake.skill, let newSkill = newMistake.skill {
                skillsMatch = existingSkill.objectID == newSkill.objectID
            } else {
                // Both nil or one nil - only match if both nil
                skillsMatch = existingMistake.skill == nil && newMistake.skill == nil
            }

            return skillsMatch
                && existingMistake.athlete?.objectID == newMistake.athlete?.objectID
                && existingMistake.stuntGroup?.objectID == newMistake.stuntGroup?.objectID
                && existingMistake.mistakeType == newMistake.mistakeType
        }
    }
}
