import CoreData
import SwiftUI

struct AddPracticeSessionViewReportedMistakes: View {
    let reportedMistakes: [PartialMistakeReport]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let allSkills: [Skill]?  // Optional: needed for generic mistakes
    let onRemove: (PartialMistakeReport) -> Void
    let onUpdate: (PartialMistakeReport) -> Void

    @State private var expandedMistakeID: UUID?

    private var totalDeduction: Double {
        // Only count complete mistakes for deduction
        reportedMistakes.compactMap { $0.toMistakeReport() }.reduce(0) { $0 + $1.deduction }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Reported Mistakes")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                if !reportedMistakes.isEmpty {
                    Text("Total: \(totalDeduction, specifier: "%.2f") pts")
                        .font(.caption)
                        .foregroundColor(.red)
                        .fontWeight(.semibold)
                }
            }

            if reportedMistakes.isEmpty {
                Text("No mistakes reported")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(reportedMistakes) { mistake in
                    AddPracticeSessionViewMistakeRow(
                        mistake: mistake,
                        isExpanded: Binding(
                            get: { expandedMistakeID == mistake.id },
                            set: { isExpanded in
                                if isExpanded {
                                    expandedMistakeID = mistake.id
                                } else if expandedMistakeID == mistake.id {
                                    expandedMistakeID = nil
                                }
                            }
                        ),
                        attendanceStatuses: attendanceStatuses,
                        allSkills: allSkills,
                        onRemove: { onRemove(mistake) },
                        onUpdate: { updatedMistake in
                            onUpdate(updatedMistake)
                        }
                    )
                }
            }
        }
    }
}
