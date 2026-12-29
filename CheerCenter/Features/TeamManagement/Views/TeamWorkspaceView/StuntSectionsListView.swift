import SwiftUI

/// A view that displays routine sections as a matrix of skills and stunt groups.
struct StuntSectionsListView: View {
    let sections: [(name: String, skills: [Skill])]
    let stuntGroups: [StuntGroup]
    let teamSize: Int
    let onAddSection: () -> Void
    let onAddSkill: (Int16) -> Void
    let onAddGroup: () -> Void

    // These are passed down from the parent view (StuntsTab)
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
                // Header with add section button
                HStack {
                    Text("Routine Sections")
                        .font(.headline)
                    Spacer()
                    Button(action: onAddSection) {
                        HStack(spacing: AppConfiguration.UI.smallPadding) {
                            BrandIconView(icon: .plus, size: 16, tint: BrandIconColor.onBrandFill)
                                .accessibilityHidden(true)
                            Text("New Section")
                        }
                        .font(.subheadline)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal, AppConfiguration.UI.cardPadding)

                // Conditional content based on data availability
                if sections.isEmpty {
                    // Empty state when no sections exist
                    EmptyStateView(
                        brandIcon: .document,
                        title: "No Sections",
                        message: "Create a section to start organizing your routine",
                        actionTitle: "Create Section",
                        action: onAddSection
                    )
                    .padding(.top, AppConfiguration.UI.largePadding * 1.67)
                } else if stuntGroups.isEmpty {
                    // Empty state when no stunt groups exist
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Stunt Groups",
                        message: "Create stunt groups to assign to skills",
                        actionTitle: "Create Group",
                        action: onAddGroup
                    )
                    .padding(.top, AppConfiguration.UI.largePadding * 1.67)
                } else {
                    // Main content: instructions and the list of section matrices
                    Text("Tap a circle to assign or unassign a stunt group to a skill.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, AppConfiguration.UI.cardPadding)

                    ForEach(Array(sections.enumerated()), id: \.offset) { index, section in
                        let sectionOrder = section.skills.first?.sectionOrder ?? Int16(index)
                        let stunts = section.skills.filter { isStunt($0) }
                        let pyramids = section.skills.filter { isPyramid($0) }
                        let tosses = section.skills.filter { isToss($0) }
                        
                        if !stunts.isEmpty {
                            SectionMatrixView(
                                sectionName: "\(section.name) - Stunts",
                                skills: stunts,
                                groups: stuntGroups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                teamSize: teamSize
                            ) {
                                onAddSkill(sectionOrder)
                            }
                        }
                        
                        if !pyramids.isEmpty {
                            SectionMatrixView(
                                sectionName: "\(section.name) - Pyramids",
                                skills: pyramids,
                                groups: stuntGroups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                teamSize: teamSize
                            ) {
                                onAddSkill(sectionOrder)
                            }
                        }
                        
                        if !tosses.isEmpty {
                            SectionMatrixView(
                                sectionName: "\(section.name) - Tosses",
                                skills: tosses,
                                groups: stuntGroups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                teamSize: teamSize
                            ) {
                                onAddSkill(sectionOrder)
                            }
                        }
                        
                        // Fallback for skills that didn't match any category (should be rare if isStuntOrTossSkill works well)
                        let others = section.skills.filter { !isStunt($0) && !isPyramid($0) && !isToss($0) }
                        if !others.isEmpty {
                             SectionMatrixView(
                                sectionName: "\(section.name) - Other",
                                skills: others,
                                groups: stuntGroups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                teamSize: teamSize
                            ) {
                                onAddSkill(sectionOrder)
                             }
                        }
                    }
                }
            }
            .padding(.vertical, AppConfiguration.UI.mediumPadding)
        }
    }
    
    // MARK: - Helpers
    
    private func isPyramid(_ skill: Skill) -> Bool {
        let name = (skill.name ?? "").lowercased()
        let categoryName = (skill.category?.name ?? "").lowercased()
        return name.contains("pyramid") || categoryName.contains("pyramid")
    }

    private func isToss(_ skill: Skill) -> Bool {
        skillViewModel.isTossSkill(skill.name ?? "") || (skill.category?.name ?? "").localizedCaseInsensitiveContains("toss")
    }

    private func isStunt(_ skill: Skill) -> Bool {
        // If it's a stunt/toss skill but not pyramid and not toss, assume it's a stunt
        skillViewModel.isStuntOrTossSkill(skill) && !isPyramid(skill) && !isToss(skill)
    }
}
