import CoreData
import SwiftUI

// MARK: - Section Matrix View

struct SectionMatrixView: View {
    let sectionName: String
    let skills: [Skill]
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onAddSkill: () -> Void

    // Stats are recalculated when assignments change
    @State private var assignedCount: Int = 0
    @State private var totalCount: Int = 0

    private func recalculateStats() {
        let stats = calculateMatrixAssignmentStats(skills: skills, groups: groups)
        assignedCount = stats.assigned
        totalCount = stats.total
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sectionName)
                    .font(.headline)

                Spacer()

                HStack(spacing: 4) {
                    Image(
                        systemName: assignedCount == totalCount
                            ? "checkmark.circle.fill" : "exclamationmark.circle"
                    )
                    .foregroundColor(assignedCount == totalCount ? .green : .orange)
                    Text("\(assignedCount)/\(totalCount) Assigned")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.trailing, 8)

                Button(action: onAddSkill) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill")
                    }
                    .font(.caption)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)

            if skills.isEmpty {
                EmptyStateView(
                    systemImage: "star.circle",
                    title: "No Skills",
                    message: "Add skills to this section",
                    actionTitle: "Add Skill"
                ) {
                    onAddSkill()
                }
                .padding()
            } else {
                ScrollView([.horizontal, .vertical]) {
                    VStack(alignment: .leading, spacing: 8) {
                        StuntMatrixHeaderRow(groups: groups)

                        ForEach(skills, id: \.objectID) { skill in
                            StuntMatrixSkillRow(
                                skill: skill,
                                groups: groups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                onToggleAssignment: nil
                            )
                        }
                    }
                    .padding()
                }
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(UIColor.secondarySystemBackground))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .onAppear {
            recalculateStats()
        }
        .onChange(of: skills.count) { _ in
            recalculateStats()
        }
        .onReceive(NotificationCenter.default.publisher(for: .skillAssignmentChanged)) { _ in
            // #region agent log
            let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
            let logEntry = "{\"location\":\"SectionMatrixView:onReceive(skillAssignmentChanged)\",\"message\":\"Refreshing stats\",\"data\":{\"sectionName\":\"\(sectionName)\",\"oldAssigned\":\(assignedCount),\"oldTotal\":\(totalCount)},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H8\"}\n"
            if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
            // #endregion
            recalculateStats()
        }
    }
}
