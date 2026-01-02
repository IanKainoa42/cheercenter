import CoreData
import SwiftUI

// MARK: - Skills Attempted Section

struct AddPracticeSessionViewSkillsAttempted: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var isExpanded = false

    private var selectedCount: Int {
        selectedSkills.count
    }

    private var stuntingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .stunting }
    }

    private var tumblingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .tumbling }
    }

    private var jumpingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .jumping }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text("What skills are attempted?")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Text("\(selectedCount) selected")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Quick Action Buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    QuickActionButton(
                        title: "Full Out",
                        action: { selectFullOut() }
                    )

                    QuickActionButton(
                        title: "Stunts",
                        action: { selectStunts() }
                    )

                    QuickActionButton(
                        title: "Tumbling",
                        action: { selectTumbling() }
                    )

                    QuickActionButton(
                        title: "Jumps",
                        action: { addJumps() }
                    )
                }
                .padding(.vertical, 4)
            }

            // Expandable Detail View
            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    // Skill Tree View with integrated athlete/stunt group details
                    SkillTreeView(
                        allSkills: allSkills,
                        selectedSkills: $selectedSkills,
                        attemptedStuntGroups: $attemptedStuntGroups,
                        attendanceStatuses: attendanceStatuses
                    )
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Expand/Collapse Button
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text(isExpanded ? "Hide Details" : "Show Details")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.blue)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }

    // MARK: - Quick Actions

    private func selectFullOut() {
        selectedSkills = Set(allSkills)
    }

    private func selectStunts() {
        selectedSkills = Set(stuntingSkills)
    }

    private func selectTumbling() {
        selectedSkills = Set(tumblingSkills)
    }

    private func addJumps() {
        let jumpSet = Set(jumpingSkills)
        selectedSkills.formUnion(jumpSet)
    }
}

// MARK: - Quick Action Button

struct QuickActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
        }
    }
}

// MARK: - Skill Tree View

struct SkillTreeView: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var expandedSections: Set<String> = []
    @State private var expandedSkills: Set<Skill> = []
    @State private var expandedStuntGroups: Set<StuntGroup> = []

    private var groupedSkills: [(name: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: allSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.map { (key, value) in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(groupedSkills, id: \.name) { group in
                VStack(alignment: .leading, spacing: 0) {
                    // Section Header
                    HStack {
                        Button(action: { toggleSectionExpansion(group.name) }) {
                            HStack(spacing: 4) {
                                Image(
                                    systemName: expandedSections.contains(group.name)
                                        ? "chevron.down" : "chevron.right"
                                )
                                .font(.caption)
                                .foregroundColor(.secondary)
                                Text(group.name)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .buttonStyle(PlainButtonStyle())

                        Spacer()

                        Button(action: { toggleSection(group.skills) }) {
                            Text(isSectionSelected(group.skills) ? "Deselect" : "Select")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(Color.gray.opacity(0.1))

                    // Skills in Section (only show if expanded)
                    if expandedSections.contains(group.name) {
                        ForEach(group.skills, id: \.objectID) { skill in
                            ExpandableSkillRowView(
                                skill: skill,
                                isSelected: selectedSkills.contains(skill),
                                isExpanded: expandedSkills.contains(skill),
                                expandedStuntGroups: $expandedStuntGroups,
                                attemptedStuntGroups: Binding(
                                    get: { attemptedStuntGroups[skill] ?? [] },
                                    set: { newSet in
                                        if newSet.isEmpty {
                                            attemptedStuntGroups.removeValue(forKey: skill)
                                            // Optional: Deselect skill if no groups selected?
                                            // For now, keep skill selected to allow "partial" attempts or empty attempts if valid
                                        } else {
                                            attemptedStuntGroups[skill] = newSet
                                        }
                                    }
                                ),
                                attendanceStatuses: attendanceStatuses,
                                onToggleSelection: { toggleSelection(for: skill) },
                                onToggleExpansion: { toggleSkillExpansion(skill) }
                            )

                            Divider()
                        }
                    }
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }

    private func toggleSelection(for skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
    }

    private func toggleSection(_ skills: [Skill]) {
        let allSelected = skills.allSatisfy { selectedSkills.contains($0) }
        if allSelected {
            for skill in skills {
                selectedSkills.remove(skill)
            }
        } else {
            for skill in skills {
                selectedSkills.insert(skill)
            }
        }
    }

    private func isSectionSelected(_ skills: [Skill]) -> Bool {
        skills.allSatisfy { selectedSkills.contains($0) }
    }

    private func toggleSectionExpansion(_ sectionName: String) {
        if expandedSections.contains(sectionName) {
            expandedSections.remove(sectionName)
        } else {
            expandedSections.insert(sectionName)
        }
    }

    private func toggleSkillExpansion(_ skill: Skill) {
        if expandedSkills.contains(skill) {
            expandedSkills.remove(skill)
        } else {
            expandedSkills.insert(skill)
        }
    }
}

// MARK: - Expandable Skill Row View

struct ExpandableSkillRowView: View {
    let skill: Skill
    let isSelected: Bool
    let isExpanded: Bool
    @Binding var expandedStuntGroups: Set<StuntGroup>
    @Binding var attemptedStuntGroups: Set<StuntGroup>
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onToggleSelection: () -> Void
    let onToggleExpansion: () -> Void

    private var skillType: SkillType {
        SkillType.type(for: skill)
    }

    private var stuntGroups: [StuntGroup] {
        guard let groupsSet = skill.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(groupsSet).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var athletes: [Athlete] {
        guard let athletesSet = skill.athletes as? Set<Athlete> else { return [] }
        return Array(athletesSet).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var hasChildren: Bool {
        if skillType == .stunting {
            return !stuntGroups.isEmpty
        } else {
            return !athletes.isEmpty
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Skill Row
            HStack(spacing: 8) {
                // Expansion chevron (only if has children)
                if hasChildren {
                    Button(action: onToggleExpansion) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(width: 20)
                    }
                    .buttonStyle(PlainButtonStyle())
                } else {
                    Spacer()
                        .frame(width: 20)
                }

                // Skill name
                Text(skill.name ?? "Unnamed Skill")
                    .font(.subheadline)

                Spacer()

                // Selection indicator
                Button(action: onToggleSelection) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.blue)
                    } else {
                        Image(systemName: "circle")
                            .foregroundColor(.gray)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .contentShape(Rectangle())

            // Expanded content
            if isExpanded {
                if skillType == .stunting {
                    // Show stunt groups
                    ForEach(stuntGroups, id: \.objectID) { group in
                        ExpandableStuntGroupRowView(
                            stuntGroup: group,
                            isExpanded: expandedStuntGroups.contains(group),
                            isSelected: isSelected && attemptedStuntGroups.contains(group),
                            onToggleExpansion: {
                                if expandedStuntGroups.contains(group) {
                                    expandedStuntGroups.remove(group)
                                } else {
                                    expandedStuntGroups.insert(group)
                                }
                            },
                            onToggleSelection: {
                                if attemptedStuntGroups.contains(group) {
                                    attemptedStuntGroups.remove(group)
                                } else {
                                    attemptedStuntGroups.insert(group)
                                    // Ensure skill is selected if a group is selected
                                    if !isSelected {
                                        onToggleSelection()
                                    }
                                }
                            }
                        )
                        .padding(.leading, 28)
                    }
                } else {
                    // Show athletes directly
                    ForEach(athletes, id: \.objectID) { athlete in
                        SkillAthleteRowView(athlete: athlete)
                            .padding(.leading, 28)
                    }
                }
            }
        }
    }
}

// MARK: - Expandable Stunt Group Row View

struct ExpandableStuntGroupRowView: View {
    let stuntGroup: StuntGroup
    let isExpanded: Bool
    let isSelected: Bool
    let onToggleExpansion: () -> Void
    let onToggleSelection: () -> Void

    private var members: [Athlete] {
        getStuntGroupMembers(stuntGroup)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Stunt Group Row
            HStack(spacing: 8) {
                Button(action: onToggleExpansion) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                }
                .buttonStyle(PlainButtonStyle())

                // Group Selection Toggle
                Button(action: onToggleSelection) {
                    if isSelected {
                        Image(systemName: "checkmark.square.fill")
                            .foregroundColor(.blue)
                    } else {
                        Image(systemName: "square")
                            .foregroundColor(.gray)
                    }
                }
                .buttonStyle(PlainButtonStyle())

                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("\(members.count) athletes")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .background(Color.gray.opacity(0.05))
            .contentShape(Rectangle())

            // Expanded athletes
            if isExpanded {
                ForEach(members, id: \.objectID) { athlete in
                    SkillAthleteRowView(athlete: athlete)
                        .padding(.leading, 28)
                }
            }
        }
    }
}

// MARK: - Skill Athlete Row View

struct SkillAthleteRowView: View {
    let athlete: Athlete

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "person.fill")
                .font(.caption2)
                .foregroundColor(.secondary)
                .frame(width: 20)

            Text(athlete.name ?? "Unnamed Athlete")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 4)
    }
}

// MARK: - Stunt Group Detail View

struct StuntGroupDetailView: View {
    let stuntingSkills: [Skill]
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    let attendanceStatuses: [Athlete: AttendanceStatus]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Which stunt groups attempted each skill?")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)

            ForEach(stuntingSkills, id: \.objectID) { skill in
                SkillStuntGroupSelector(
                    skill: skill,
                    attemptedGroups: Binding(
                        get: { attemptedStuntGroups[skill] ?? [] },
                        set: { attemptedStuntGroups[skill] = $0.isEmpty ? nil : $0 }
                    ),
                    attendanceStatuses: attendanceStatuses
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}

// MARK: - Skill Stunt Group Selector

struct SkillStuntGroupSelector: View {
    let skill: Skill
    @Binding var attemptedGroups: Set<StuntGroup>
    let attendanceStatuses: [Athlete: AttendanceStatus]

    private var allGroups: [StuntGroup] {
        guard let groupsSet = skill.stuntGroups as? Set<StuntGroup> else {
            return []
        }
        return Array(groupsSet)
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private func isGroupAvailable(_ group: StuntGroup) -> Bool {
        let members = getStuntGroupMembers(group)
        return members.allSatisfy { athlete in
            attendanceStatuses[athlete] == .present
        }
    }

    private func getUnavailableMembers(_ group: StuntGroup) -> [Athlete] {
        let members = getStuntGroupMembers(group)
        return members.filter { athlete in
            attendanceStatuses[athlete] != .present
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(skill.name ?? "Unknown Skill")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                // Summary counts
                let attemptedCount = allGroups.filter { attemptedGroups.contains($0) }.count
                let availableCount = allGroups.filter { isGroupAvailable($0) }.count
                Text("\(attemptedCount)/\(availableCount) attempting")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if allGroups.isEmpty {
                Text("No stunt groups assigned to this skill")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(allGroups, id: \.objectID) { group in
                    let isAvailable = isGroupAvailable(group)
                    let isAttempting = attemptedGroups.contains(group)
                    let unavailableMembers = getUnavailableMembers(group)

                    HStack(spacing: 12) {
                        Toggle(
                            isOn: Binding(
                                get: { isAttempting },
                                set: { isSelected in
                                    if isSelected {
                                        attemptedGroups.insert(group)
                                    } else {
                                        attemptedGroups.remove(group)
                                    }
                                }
                            )
                        ) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.name ?? "Unknown Group")
                                    .font(.caption)
                                    .fontWeight(isAttempting ? .semibold : .regular)

                                if !isAvailable && !unavailableMembers.isEmpty {
                                    let memberNames =
                                        unavailableMembers
                                        .compactMap { $0.name }
                                        .joined(separator: ", ")
                                    Text("Missing: \(memberNames)")
                                        .font(.caption2)
                                        .foregroundColor(.red)
                                }
                            }
                        }
                        .disabled(!isAvailable)
                        .opacity(isAvailable ? 1.0 : 0.6)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}
