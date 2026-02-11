import CoreData
import Foundation
import SwiftUI

/// A view that displays a reported mistake with details and removal option
/// A view that displays a reported mistake with details and removal option
struct AddPracticeSessionViewMistakeRow: View {
    let mistake: PartialMistakeReport
    @Binding var isExpanded: Bool
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let allSkills: [Skill]?  // Optional: needed for generic mistakes
    let onRemove: () -> Void
    let onUpdate: (PartialMistakeReport) -> Void

    private var isComplete: Bool {
        mistake.toMistakeReport() != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            rowContent

            if isExpanded {
                InlineMistakeDetailForm(
                    mistake: mistake,
                    attendanceStatuses: attendanceStatuses,
                    allSkills: allSkills,
                    onSave: { type, athlete, group, skill in
                        var updated = mistake
                        updated.mistakeType = type
                        updated.athlete = athlete
                        updated.stuntGroup = group
                        updated.skill = skill
                        onUpdate(updated)
                    },
                    onDelete: onRemove
                ) { isExpanded = false }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isExpanded)
    }

    private var rowContent: some View {
        Button(action: { isExpanded.toggle() }) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        if let mistakeType = mistake.mistakeType {
                            Text(mistakeType.rawValue)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        } else {
                            Text("Mistake")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }

                        if !isComplete {
                            Text("•")
                                .foregroundColor(.orange)
                            Text("Incomplete")
                                .font(.caption2)
                                .foregroundColor(.orange)
                                .fontWeight(.medium)
                        }
                    }
                    
                    Text(mistake.displayDescription)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if let athlete = mistake.athlete {
                        Text(AthleteNameFormatter.shortName(for: athlete))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else if let group = mistake.stuntGroup {
                        Text(group.name ?? "Group")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    if let completeMistake = mistake.toMistakeReport() {
                        Text("\(completeMistake.deduction, specifier: "%.2f") pts")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                    } else {
                        Text("-")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Button(action: onRemove) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                            .font(.title3)
                    }
                    .accessibilityLabel("Remove mistake")
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .fill(
                        isComplete
                            ? Color(UIColor.tertiarySystemBackground) : Color.orange.opacity(0.1)
                    )
            )
        }
    }
}

#Preview("Mistake Row - Complete") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    var partial = PartialMistakeReport(skill: skill, timestamp: Date())
    partial.mistakeType = .athleteFall

    return AddPracticeSessionViewMistakeRow(
        mistake: partial,
        isExpanded: .constant(false),
        attendanceStatuses: [:],
        allSkills: nil,
        onRemove: {},
        onUpdate: { _ in }
    )
    .environment(\.managedObjectContext, context)
    .padding()
}

#Preview("Mistake Row - Incomplete") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    let partial = PartialMistakeReport(skill: skill, timestamp: Date())

    return AddPracticeSessionViewMistakeRow(
        mistake: partial,
        isExpanded: .constant(false),
        attendanceStatuses: [:],
        allSkills: nil,
        onRemove: {},
        onUpdate: { _ in }
    )
    .environment(\.managedObjectContext, context)
    .padding()
}
