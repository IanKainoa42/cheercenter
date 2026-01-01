import SwiftUI

struct SectionOverviewPanel: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let onSelectSkill: (Skill) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text("Section \(sectionNumber)")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("\(skills.count) Skills")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(UIColor.secondarySystemBackground))

            // Skill List
            if skills.isEmpty {
                Spacer()
                ContentUnavailableView(
                    "No Skills",
                    systemImage: "star.slash",
                    description: Text("This section has no skills yet.")
                )
                Spacer()
            } else {
                List {
                    ForEach(skills, id: \.objectID) { skill in
                        Button {
                            onSelectSkill(skill)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(skill.name ?? "Unnamed Skill")
                                        .font(.headline)
                                        .foregroundColor(.primary)

                                    if let difficulty = skill.difficulty {
                                        Text(difficulty)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(Color(UIColor.tertiaryLabel))
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(Color(UIColor.systemBackground))
    }
}
