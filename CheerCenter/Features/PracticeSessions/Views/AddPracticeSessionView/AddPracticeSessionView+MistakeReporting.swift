import CoreData
import SwiftUI

// MARK: - DEPRECATED
// This component is no longer used. Replaced by AddPracticeSessionViewSimpleMistakes.
// Kept for reference but not actively maintained.

struct AddPracticeSessionViewMistakeReporting: View {
    let allSkills: [Skill]
    @Binding var attendanceStatuses: [Athlete: AttendanceStatus]
    let onAdd: (MistakeReport) -> Void

    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedSkill: Skill?
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?

    private var availableAthletes: [Athlete] {
        // If a skill is selected, only show athletes assigned to that specific skill
        if let skill = selectedSkill {
            let athletesSet = skill.athletes as? Set<Athlete>
            let athletes = athletesSet?.compactMap { $0 } ?? []
            return athletes.filter { athlete in
                attendanceStatuses[athlete] == .present
            }
        }

        // Otherwise, show all present athletes from any skill
        return allSkills.compactMap { skill in
            skill.athletes as? Set<Athlete>
        }.flatMap { athletes in
            athletes
        }.filter { athlete in
            attendanceStatuses[athlete] == .present
        }.unique(by: \.objectID)
    }

    private var availableStuntGroups: [StuntGroup] {
        // If a skill is selected, only show stunt groups assigned to that specific skill
        if let skill = selectedSkill {
            let groupsSet = skill.stuntGroups as? Set<StuntGroup>
            return groupsSet?.compactMap { $0 } ?? []
        }

        // Otherwise, show all stunt groups from any skill
        return allSkills.compactMap { skill in
            skill.stuntGroups as? Set<StuntGroup>
        }.flatMap { groups in
            groups
        }.unique(by: \.objectID)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Report Mistakes")
                .font(.subheadline)
                .fontWeight(.medium)

            LegacyMistakeTypeSelector(selectedMistakeType: $selectedMistakeType)

            if selectedMistakeType != nil {
                SkillSelector(
                    allSkills: allSkills,
                    selectedMistakeType: $selectedMistakeType,
                    selectedSkill: $selectedSkill
                )
            }

            if selectedSkill != nil {
                AthleteStuntGroupSelector(
                    selectedAthlete: $selectedAthlete,
                    selectedStuntGroup: $selectedStuntGroup,
                    availableAthletes: availableAthletes,
                    availableStuntGroups: availableStuntGroups,
                    selectedSkill: selectedSkill
                )
                .onChange(of: selectedSkill) { _, _ in
                    // Clear athlete/group selection when skill changes
                    selectedAthlete = nil
                    selectedStuntGroup = nil
                }
            }

            if canAddMistake {
                Button("Add Mistake") {
                    addMistake()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canAddMistake)
            }
        }
    }

    private var canAddMistake: Bool {
        selectedMistakeType != nil && selectedSkill != nil
            && (selectedAthlete != nil || selectedStuntGroup != nil)
    }

    private func addMistake() {
        guard let mistakeType = selectedMistakeType,
            let skill = selectedSkill
        else { return }

        let mistake = MistakeReport(
            skill: skill,
            mistakeType: mistakeType,
            athlete: selectedAthlete,
            stuntGroup: selectedStuntGroup
        )
        onAdd(mistake)

        resetSelection()
    }

    private func resetSelection() {
        selectedMistakeType = nil
        selectedSkill = nil
        selectedAthlete = nil
        selectedStuntGroup = nil
    }
}

struct AthleteStuntGroupSelector: View {
    @Binding var selectedAthlete: Athlete?
    @Binding var selectedStuntGroup: StuntGroup?
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let selectedSkill: Skill?

    private var skillType: SkillType {
        guard let skill = selectedSkill else { return .other }
        return SkillType.type(for: skill)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Athlete/Group")
                .font(.subheadline)
                .fontWeight(.medium)

            // Only show athlete picker for tumbling, jumping, dancing skills
            if skillType == .tumbling || skillType == .jumping || skillType == .dancing {
                Picker("Athlete", selection: $selectedAthlete) {
                    Text("Choose athlete...").tag(nil as Athlete?)
                    ForEach(availableAthletes, id: \.objectID) { athlete in
                        Text(athlete.name ?? "Unknown")
                            .tag(athlete as Athlete?)
                    }
                }
                .pickerStyle(MenuPickerStyle())
            }

            // Only show stunt group picker for stunting skills
            if skillType == .stunting {
                Picker("Stunt Group", selection: $selectedStuntGroup) {
                    Text("Choose group...").tag(nil as StuntGroup?)
                    ForEach(availableStuntGroups, id: \.objectID) { group in
                        Text(group.name ?? "Unknown")
                            .tag(group as StuntGroup?)
                    }
                }
                .pickerStyle(MenuPickerStyle())
            }
        }
    }
}

extension Array {
    func unique<T: Hashable>(by keyPath: KeyPath<Element, T>) -> [Element] {
        var seen = Set<T>()
        return filter { seen.insert($0[keyPath: keyPath]).inserted }
    }
}
