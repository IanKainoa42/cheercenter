//
//  SectionsSidebarView+ListRow.swift
//  CheerCenter
//
//  Extracted row view for SectionsSidebarView
//

import SwiftUI

struct SectionRowView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void

    @EnvironmentObject private var skillViewModel: SkillViewModel

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                // Section number indicator
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.accentColor : Color.gray.opacity(0.2))
                        .frame(width: 32, height: 32)

                    Text("\(sectionNumber)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(isSelected ? .white : .primary)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
            skills: [skill1, skill2],
            isSelected: false,
            onTap: {},
            onDelete: {}
        )
        .previewLayout(.sizeThatFits)
        .padding()
    }
}
