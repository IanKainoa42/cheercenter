import CoreData
import SwiftUI

struct LiveRoutineControlBoardView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = LiveRoutineTrackerViewModel()

    let routine: Routine
    let attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    let onComplete: ([MistakeReport]) -> Void

    private var sections: [Section] {
        (routine.sections?.allObjects as? [Section] ?? [])
            .sorted { ($0.order ?? 0) < ($1.order ?? 0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            Divider()

            // Full-screen skills grid
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16, pinnedViews: []) {
                    ForEach(sections) { section in
                        SectionSkillsView(
                            section: section,
                            viewModel: viewModel,
                            attendanceStatuses: attendanceStatuses
                        )
                    }
                }
                .padding()
            }
        }
    }

    private var header: some View {
        HStack {
            Text("Live Routine Tracker")
                .font(.headline)

            Spacer()

            Text("\(viewModel.partialMistakes.count) mistakes")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button("Done") {
                let completed = viewModel.completedMistakes()
                onComplete(completed)
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

// MARK: - Section Skills View

struct SectionSkillsView: View {
    let section: Section
    @ObservedObject var viewModel: LiveRoutineTrackerViewModel
    let attendanceStatuses: [NSManagedObjectID: AttendanceStatus]

    private var skills: [NSManagedObject] {
        (section.skills?.allObjects as? [NSManagedObject] ?? [])
            .sorted { skill1, skill2 in
                let name1 = skill1.value(forKey: "name") as? String ?? ""
                let name2 = skill2.value(forKey: "name") as? String ?? ""
                return name1 < name2
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section header
            Text(section.name ?? "Unknown Section")
                .font(.title3)
                .fontWeight(.semibold)

            // Skills with inline detail forms
            ForEach(skills, id: \.objectID) { skill in
                VStack(spacing: 0) {
                    // Skill button
                    SkillButtonRow(
                        skill: skill,
                        mistakeCount: viewModel.mistakeCount(for: skill),
                        isExpanded: viewModel.isSkillExpanded(skill),
                        onTap: {
                            viewModel.skillTapped(skill)
                        }
                    )

                    // Inline detail form (expands when tapped)
                    if viewModel.isSkillExpanded(skill),
                        let latestMistake = viewModel.latestMistake(for: skill)
                    {
                        InlineDetailForm(
                            mistake: latestMistake,
                            attendanceStatuses: attendanceStatuses,
                            onSave: { type, athlete, group in
                                viewModel.updateMistake(
                                    latestMistake, type: type, athlete: athlete, group: group)
                            },
                            onDelete: {
                                viewModel.deleteMistake(latestMistake)
                            }
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: viewModel.isSkillExpanded(skill))
            }
        }
    }
}

// MARK: - Skill Button Row

struct SkillButtonRow: View {
    let skill: NSManagedObject
    let mistakeCount: Int
    let isExpanded: Bool
    let onTap: () -> Void

    private var skillName: String {
        skill.value(forKey: "name") as? String ?? "Unknown"
    }

    private var backgroundColor: Color {
        if isExpanded {
            return Color.green.opacity(0.2)
        } else if mistakeCount > 0 {
            return Color.orange.opacity(0.2)
        } else {
            return Color.blue.opacity(0.1)
        }
    }

    private var borderColor: Color {
        if isExpanded {
            return Color.green
        } else if mistakeCount > 0 {
            return Color.orange
        } else {
            return Color.blue.opacity(0.3)
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(skillName)
                    .font(.body)
                    .fontWeight(.medium)

                Spacer()

                if mistakeCount > 0 {
                    Text("❌\(mistakeCount)")
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(12)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(backgroundColor)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(borderColor, lineWidth: isExpanded ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Inline Detail Form

struct InlineDetailForm: View {
    let mistake: PartialMistakeReport
    let attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    let onSave: (PerformanceStatus, Athlete?, StuntGroup?) -> Void
    let onDelete: () -> Void

    @State private var selectedMistakeType: PerformanceStatus?
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?

    private var skillType: SkillType {
        SkillType.type(for: mistake.skill)
    }

    private var availableMistakeTypes: [PerformanceStatus] {
        PerformanceStatus.allCases.filter { status in
            status != .hit && status != .notAttempted
                && status.applicableSkillTypes.contains(skillType)
        }
    }

    private var availableAthletes: [Athlete] {
        guard let athletesSet = mistake.skill.value(forKey: "athletes") as? NSSet else {
            return []
        }
        return (athletesSet.allObjects as? [Athlete] ?? [])
            .filter { attendanceStatuses[$0.objectID] == .present }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var availableStuntGroups: [StuntGroup] {
        guard let groupsSet = mistake.skill.value(forKey: "stuntGroups") as? NSSet else {
            return []
        }
        return (groupsSet.allObjects as? [StuntGroup] ?? [])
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
                            saveIfComplete()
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
            if skillType == .tumbling || skillType == .jumping || skillType == .dancing {
                athleteSelector
            } else if skillType == .stunting {
                stuntGroupSelector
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
            .onChange(of: selectedAthlete) { _ in
                saveIfComplete()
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
            .onChange(of: selectedStuntGroup) { _ in
                saveIfComplete()
            }
        }
    }

    private func saveIfComplete() {
        if let type = selectedMistakeType,
            selectedAthlete != nil || selectedStuntGroup != nil
        {
            onSave(type, selectedAthlete, selectedStuntGroup)
        }
    }
}
