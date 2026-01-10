//
//  AthletePathSelector.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Selector for choosing an athlete and optionally a skill
struct AthletePathSelector: View {
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedSkill: Skill?

    @State private var availableAthletes: [Athlete] = []
    @State private var availableSkills: [Skill] = []

    private func updateAvailableAthletes() {
        // Get all athletes from all skills who are present
        let athletesSet = Set(
            allSkills.compactMap { skill in
                skill.athletes as? Set<Athlete>
            }.flatMap { $0 })

        availableAthletes = Array(athletesSet)
            .filter { attendanceStatuses[$0] == .present }
            .sorted { (AthleteNameFormatter.fullName(for: $0)) < (AthleteNameFormatter.fullName(for: $1)) }
    }

    private func updateAvailableSkills() {
        guard let athlete = selectedAthlete else {
            availableSkills = []
            return
        }
        availableSkills = allSkills.filter { skill in
            guard let athletesSet = skill.athletes as? Set<Athlete> else { return false }
            return athletesSet.contains(athlete)
        }
        .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
            .onChange(of: selectedAthlete) { _, _ in
                selectedSkill = nil
                updateAvailableSkills()
            }

            if selectedAthlete != nil {
                Text("Select Skill:")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Picker("Skill", selection: $selectedSkill) {
                    Label("Choose skill...", systemImage: "figure.run").tag(nil as Skill?)
                    ForEach(availableSkills, id: \.objectID) { skill in
                        Text(skill.name ?? "Unknown").tag(skill as Skill?)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .onAppear {
            updateAvailableAthletes()
            updateAvailableSkills()
        }
        .onChange(of: allSkills) { _, _ in
            updateAvailableAthletes()
            updateAvailableSkills()
        }
        .onChange(of: attendanceStatuses) { _, _ in
            updateAvailableAthletes()
        }
    }
}
