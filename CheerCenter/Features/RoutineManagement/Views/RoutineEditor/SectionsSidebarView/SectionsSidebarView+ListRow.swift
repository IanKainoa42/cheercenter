//
//  SectionsSidebarView+ListRow.swift
//  CheerCenter
//
//  Extracted row view for SectionsSidebarView
//

import SwiftUI

struct SectionRowView: View {
    let sectionNumber: Int16
    let sectionName: String
    let skills: [Skill]
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    let onSkillDropped: ((SkillTransferData) -> Void)?

    @EnvironmentObject private var skillViewModel: SkillViewModel
    @State private var isDropTargeted = false

    init(
        sectionNumber: Int16,
        sectionName: String,
        skills: [Skill],
        isSelected: Bool,
        onTap: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onSkillDropped: ((SkillTransferData) -> Void)? = nil
    ) {
        self.sectionNumber = sectionNumber
        self.sectionName = sectionName
        self.skills = skills
        self.isSelected = isSelected
        self.onTap = onTap
        self.onDelete = onDelete
        self.onSkillDropped = onSkillDropped
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Section number indicator
                ZStack {
                    Circle()
                        .fill(
                            isDropTargeted
                                ? Color.green
                                : (isSelected ? Color.accentColor : Color.gray.opacity(0.2))
                        )
                        .frame(width: 32, height: 32)
                        .scaleEffect(isDropTargeted ? 1.2 : 1.0)
                        .animation(.spring(response: 0.3), value: isDropTargeted)

                    Text("\(sectionNumber)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor((isSelected || isDropTargeted) ? .white : .primary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(sectionName)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text("Routine Part")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(
                        isDropTargeted
                            ? Color.green.opacity(0.2)
                            : (isSelected ? Color.accentColor.opacity(0.1) : Color.clear))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dropDestination(for: SkillTransferData.self) { items, _ in
            guard let transferData = items.first,
                let onSkillDropped = onSkillDropped
            else { return false }
            onSkillDropped(transferData)
            return true
        } isTargeted: { targeted in
            isDropTargeted = targeted
        }
    }
}

// MARK: - Preview

struct SectionRowView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext

        // Create a few sample skills in-memory
        let skill1 = Skill(context: context)
        skill1.id = UUID()
        skill1.name = "Lib"
        skill1.sectionOrder = 1

        let skill2 = Skill(context: context)
        skill2.id = UUID()
        skill2.name = "Back Handspring"
        skill2.sectionOrder = 1

        return SectionRowView(
            sectionNumber: 1,
            sectionName: "Section 1",
            skills: [skill1, skill2],
            isSelected: false,
            onTap: {},
            onDelete: {}
        )
        .previewLayout(.sizeThatFits)
        .padding()
    }
}
