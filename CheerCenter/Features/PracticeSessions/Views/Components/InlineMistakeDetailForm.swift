import SwiftUI

struct InlineMistakeDetailForm: View {
    let mistake: PartialMistakeReport
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let allSkills: [Skill]?  // Optional: needed for generic mistakes to get all stunt groups
    let onSave: (PerformanceStatus?, Athlete?, StuntGroup?) -> Void
    let onDelete: () -> Void
    let onCollapse: () -> Void

    init(
        mistake: PartialMistakeReport,
        attendanceStatuses: [Athlete: AttendanceStatus],
        allSkills: [Skill]? = nil,
        onSave: @escaping (PerformanceStatus?, Athlete?, StuntGroup?) -> Void,
        onDelete: @escaping () -> Void,
        onCollapse: @escaping () -> Void
    ) {
        self.mistake = mistake
        self.attendanceStatuses = attendanceStatuses
        self.allSkills = allSkills
        self.onSave = onSave
        self.onDelete = onDelete
        self.onCollapse = onCollapse
    }

    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?

    private var skillType: SkillType? {
        guard let skill = mistake.skill else { return nil }
        return SkillType.type(for: skill)
    }

    private var availableMistakeTypes: [PerformanceStatus] {
        // If we have a skill, filter by applicable types
        if let skillType = skillType {
            return PerformanceStatus.allCases.filter { status in
                status != .hit && status != .notAttempted
                    && status.applicableSkillTypes.contains(skillType)
            }
        }
        // Otherwise show all mistake types
        return PerformanceStatus.allCases.filter { status in
            status != .hit && status != .notAttempted
        }
    }

    private var availableAthletes: [Athlete] {
        // If skill is set, filter to athletes assigned to that skill
        if let skill = mistake.skill,
            let athletesSet = skill.athletes as? Set<Athlete>
        {
            return Array(athletesSet)
                .filter { attendanceStatuses[$0] == .present }
                .sorted { ($0.name ?? "") < ($1.name ?? "") }
        }
        // Otherwise return empty (athlete selection requires skill or will be set via athlete-first path)
        return []
    }

    private var availableStuntGroups: [StuntGroup] {
        // If skill is set, filter to stunt groups assigned to that skill
        if let skill = mistake.skill,
            let groupsSet = skill.stuntGroups as? Set<StuntGroup>
        {
            return Array(groupsSet)
                .sorted { ($0.name ?? "") < ($1.name ?? "") }
        }
        // Otherwise return all stunt groups from all skills (for generic building falls)
        guard let allSkills = allSkills else { return [] }
        let allGroupsSet = Set(
            allSkills.compactMap { skill in
                skill.stuntGroups as? Set<StuntGroup>
            }.flatMap { $0 })
        return Array(allGroupsSet)
            .filter { group in
                // Only show groups where all members are present
                let members = getStuntGroupMembers(group)
                return members.allSatisfy { athlete in
                    attendanceStatuses[athlete] == .present
                }
            }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Add Details")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)

                Spacer()

                Button(action: onCollapse) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.green)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 8)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }

            // Mistake type buttons
            Text("Type:")
                .font(.caption)
                .foregroundColor(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(availableMistakeTypes, id: \.self) { type in
                        Button(action: {
                            selectedMistakeType = type
                            save()
                        }) {
                            Text(type.rawValue)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    selectedMistakeType == type
                                        ? Color.blue : Color.gray.opacity(0.2)
                                )
                                .foregroundColor(selectedMistakeType == type ? .white : .primary)
                                .cornerRadius(16)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Athlete/Group selector
            if let skillType = skillType {
                if skillType == .tumbling || skillType == .jumping || skillType == .dancing {
                    athleteSelector
                } else if skillType == .stunting {
                    stuntGroupSelector
                }
            } else {
                // No skill selected - show both options
                if !availableAthletes.isEmpty {
                    athleteSelector
                }
                if !availableStuntGroups.isEmpty {
                    stuntGroupSelector
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .padding(.top, 4)
        .onAppear {
            selectedMistakeType = mistake.mistakeType
            selectedAthlete = mistake.athlete
            selectedStuntGroup = mistake.stuntGroup
        }
    }

    private var athleteSelector: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Athlete:")
                .font(.caption)
                .foregroundColor(.secondary)

            Picker("Select Athlete", selection: $selectedAthlete) {
                Text("Choose...").tag(nil as Athlete?)
                ForEach(availableAthletes) { athlete in
                    Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedAthlete) { _, _ in
                save()
            }
        }
    }

    private var stuntGroupSelector: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Group:")
                .font(.caption)
                .foregroundColor(.secondary)

            Picker("Select Group", selection: $selectedStuntGroup) {
                Text("Choose...").tag(nil as StuntGroup?)
                ForEach(availableStuntGroups) { group in
                    Text(group.name ?? "Unknown").tag(group as StuntGroup?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedStuntGroup) { _, _ in
                save()
            }
        }
    }

    private func save() {
        onSave(selectedMistakeType, selectedAthlete, selectedStuntGroup)
    }
}
