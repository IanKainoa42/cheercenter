//
//  StuntGroupPathSelector.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Selector for choosing a stunt group and optionally a skill
struct StuntGroupPathSelector: View {
    let allSkills: [Skill]
    @Binding var selectedStuntGroup: StuntGroup?
    @Binding var selectedSkill: Skill?
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var availableStuntGroups: [StuntGroup] = []
    @State private var availableSkills: [Skill] = []

    private func updateAvailableStuntGroups() {
        // Get all stunt groups from stunting skills
        let groupsSet = Set(
            allSkills
                .filter { SkillType.type(for: $0) == .stunting }
                .compactMap { $0.stuntGroups as? Set<StuntGroup> }
                .flatMap { $0 })

        availableStuntGroups = Array(groupsSet)
            .filter { group in
                // Only show groups where all members are present
                let members = getStuntGroupMembers(group)
                return members.allSatisfy { athlete in
                    attendanceStatuses[athlete] == .present
                }
            }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private func updateAvailableSkills() {
        guard let group = selectedStuntGroup else {
            availableSkills = []
            return
        }
        availableSkills = allSkills.filter { skill in
            guard let groupsSet = skill.stuntGroups as? Set<StuntGroup> else { return false }
            return groupsSet.contains(group)
        }
        .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
            .onChange(of: selectedStuntGroup) { _, _ in
                selectedSkill = nil
                updateAvailableSkills()
            }

            if selectedStuntGroup != nil {
                Text("Select Skill (optional):")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Picker("Skill", selection: $selectedSkill) {
                    Label("None (Generic Mistake)", systemImage: "xmark.circle").tag(nil as Skill?)
                    ForEach(availableSkills, id: \.objectID) { skill in
                        Text(skill.name ?? "Unknown").tag(skill as Skill?)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .onAppear {
            updateAvailableStuntGroups()
            updateAvailableSkills()
        }
        .onChange(of: allSkills) { _, _ in
            updateAvailableStuntGroups()
            updateAvailableSkills()
        }
        .onChange(of: attendanceStatuses) { _, _ in
            updateAvailableStuntGroups()
        }
    }
}
