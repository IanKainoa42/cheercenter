import CoreData
import SwiftUI

struct InlineMistakeDetailForm: View {
    let mistake: PartialMistakeReport
    let attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    let onSave: (PerformanceStatus?, Athlete?, StuntGroup?) -> Void
    let onDelete: () -> Void
    let onCollapse: () -> Void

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
        guard let athletesSet = mistake.skill.athletes as? Set<Athlete> else {
            return []
        }
        return Array(athletesSet)
            .filter { attendanceStatuses[$0.objectID] == .present }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var availableStuntGroups: [StuntGroup] {
        guard let groupsSet = mistake.skill.stuntGroups as? Set<StuntGroup> else {
            return []
        }
        return Array(groupsSet)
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
            .onChange(of: selectedStuntGroup) { _ in
                save()
            }
        }
    }

    private func save() {
        onSave(selectedMistakeType, selectedAthlete, selectedStuntGroup)
    }
}
