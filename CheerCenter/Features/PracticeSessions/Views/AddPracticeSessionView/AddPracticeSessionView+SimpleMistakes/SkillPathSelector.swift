//
//  SkillPathSelector.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Selector for choosing a skill and optionally an athlete or stunt group
struct SkillPathSelector: View {
    let allSkills: [Skill]
    let mistakeType: PerformanceStatus?
    @Binding var selectedSkill: Skill?
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedStuntGroup: StuntGroup?
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var filteredSkills: [Skill] = []
    @State private var availableAthletes: [Athlete] = []
    @State private var availableStuntGroups: [StuntGroup] = []

    private func updateFilteredSkills() {
        guard let mistakeType = mistakeType else {
            filteredSkills = allSkills
            return
        }
        let applicableTypes = mistakeType.applicableSkillTypes
        filteredSkills = allSkills.filter { skill in
            let skillType = SkillType.type(for: skill)
            return applicableTypes.contains(skillType)
        }
    }

    private func updateAvailableAthletes() {
        guard let skill = selectedSkill,
            let athletesSet = skill.athletes as? Set<Athlete>
        else {
            availableAthletes = []
            return
        }
        availableAthletes = Array(athletesSet)
            .filter { attendanceStatuses[$0] == .present }
            .sorted { (AthleteNameFormatter.fullName(for: $0)) < (AthleteNameFormatter.fullName(for: $1)) }
    }

    private func updateAvailableStuntGroups() {
        guard let skill = selectedSkill,
            let groupsSet = skill.stuntGroups as? Set<StuntGroup>
        else {
            availableStuntGroups = []
            return
        }
        availableStuntGroups = Array(groupsSet)
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var skillType: SkillType? {
        guard let skill = selectedSkill else { return nil }
        return SkillType.type(for: skill)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Skill:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Skill", selection: $selectedSkill) {
                Label("Choose skill...", systemImage: "figure.run").tag(nil as Skill?)
                ForEach(filteredSkills, id: \.objectID) { skill in
                    Text(skill.name ?? "Unknown").tag(skill as Skill?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedSkill) { _, _ in
                // Clear athlete/group when skill changes
                selectedAthlete = nil
                selectedStuntGroup = nil
                updateAvailableAthletes()
                updateAvailableStuntGroups()
            }

            if let skillType = skillType {
                if skillType == .tumbling || skillType == .jumping || skillType == .dancing {
                    Text("Select Athlete:")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Picker("Athlete", selection: $selectedAthlete) {
                        Label("Choose athlete...", systemImage: "person.badge.plus").tag(nil as Athlete?)
                        ForEach(availableAthletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.fullName(for: athlete)).tag(athlete as Athlete?)
                        }
                    }
                    .pickerStyle(.menu)
                } else if skillType == .stunting {
                    Text("Select Stunt Group:")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Picker("Stunt Group", selection: $selectedStuntGroup) {
                        Label("Choose group...", systemImage: "person.3").tag(nil as StuntGroup?)
                        ForEach(availableStuntGroups, id: \.objectID) { group in
                            Text(group.name ?? "Unknown").tag(group as StuntGroup?)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
        .onAppear {
            updateFilteredSkills()
            updateAvailableAthletes()
            updateAvailableStuntGroups()
        }
        .onChange(of: mistakeType) { _, _ in
            updateFilteredSkills()
        }
        .onChange(of: allSkills) { _, _ in
            updateFilteredSkills()
            updateAvailableAthletes()
            updateAvailableStuntGroups()
        }
        .onChange(of: attendanceStatuses) { _, _ in
            updateAvailableAthletes()
        }
    }
}
