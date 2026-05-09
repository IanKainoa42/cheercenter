import Combine
import CoreData
import Foundation
import SwiftUI
import SwiftIanKit

// MARK: - Content and Helpers

extension UnifiedRoutineEditorView {
    var iPhoneContentView: some View {
        RoutineTreeView(
            routine: routine,
            sectionOrder: sectionOrder,
            groupedSkills: groupedSkills,
            expandedSections: $expandedSections,
            selectedSkills: $selectedSkills,
            isMultiSelectMode: $isMultiSelectMode,
            scoringEngine: scoringEngine,
            isRoutineFullySetup: isRoutineFullySetup,
            onSkillSelected: { skill in
                if isMultiSelectMode {
                    toggleSkillSelection(skill)
                } else {
                    selectedSkill = skill
                    selectedSkills = [skill]
                    inspectorMode = .edit
                    activeSheet = .inspector
                }
            },
            onBulkAction: { action in handleBulkAction(action) }
        )
        .onAppear {
            if expandedSections.isEmpty, let firstSection = sectionOrder.first {
                expandedSections = [firstSection]
            }
        }
    }

    func toggleSkillSelection(_ skill: Skill) {
        #if DEBUG
            AppLogger.ui(
                "toggleSkillSelection called for skill: \(skill.name ?? "Unknown")", level: .debug)
        #endif
        uiDebouncer.debounce {
            if selectedSkills.contains(skill) {
                selectedSkills.remove(skill)
            } else {
                selectedSkills.insert(skill)
            }

            if selectedSkills.isEmpty {
                inspectorMode = .none
                selectedSkill = nil
            } else if selectedSkills.count == 1 {
                inspectorMode = .edit
                selectedSkill = skill
            } else {
                inspectorMode = .bulk
                selectedSkill = nil
            }
        }
    }

    func handleBulkAction(_ action: BulkAction) {
        switch action {
        case .assign:
            inspectorMode = .bulk
            activeSheet = .inspector  // Sheet will show on iPhone, ignored on iPad split view
        case .move(let targetSection):
            moveSelectedSkillsToSection(targetSection)
        case .delete:
            showingBulkDeleteConfirmation = true
        }
    }

    func moveSelectedSkillsToSection(_ targetSection: Int16) {
        for skill in selectedSkillsArray { skill.sectionOrder = targetSection }

        do {
            try viewContext.save()
            // Post notification to trigger UI refresh
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
            selectedSkills.removeAll()
            inspectorMode = .none
        } catch {
            AppLogger.coreData("Error moving skills: \(error.localizedDescription)", level: .error)
        }
    }

    func deleteSelectedSkills() {
        for skill in selectedSkillsArray { skillViewModel.deleteSkill(skill, context: viewContext) }
        // Post notification to trigger UI refresh
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        selectedSkills.removeAll()
        inspectorMode = .none
    }

    var emptyStateView: some View {
        EmptyStateView(
            systemImage: "star.circle",
            title: "No skills yet",
            message: "Add skills to build your routine"
        ) {
            VStack(spacing: 12) {
                Button(
                    action: {
                        selectedSection = 1
                        activeSheet = .addSkill
                    },
                    label: {
                        Label("Add First Skill", systemImage: "plus.square.on.square")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                    }
                )
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)

                Button(
                    action: {
                        selectedSection = 1
                        activeSheet = .bulkAdd
                    },
                    label: {
                        Label("Bulk Add Skills", systemImage: "plus.rectangle.on.rectangle")
                            .font(.subheadline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                    }
                )
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }
        }
    }
}

// MARK: - Panels

extension UnifiedRoutineEditorView {
    var iPadContentColumn: some View {
        let skills: [Skill] = selectedSection.flatMap { groupedSkills[$0] } ?? []
        return NavigationStack {
            SkillsListPanel(
                routine: routine,
                selectedSection: selectedSection,
                skills: skills,
                selectedSkills: $selectedSkills,
                isMultiSelectMode: $isMultiSelectMode,
                onSkillSelected: { skill in
                    if isMultiSelectMode {
                        toggleSkillSelection(skill)
                    } else {
                        selectedSkill = skill
                        selectedSkills = [skill]
                        inspectorMode = .edit
                        activeSheet = .inspector
                    }
                },
                onBulkAction: { action in handleBulkAction(action) },
                scoringEngine: scoringEngine,
                isRoutineFullySetup: isRoutineFullySetup
            )
        }
    }

    func iPhoneSkillsPanel(for section: Int16) -> some View {
        SkillsListPanel(
            routine: routine,
            selectedSection: section,
            skills: groupedSkills[section] ?? [],
            selectedSkills: $selectedSkills,
            isMultiSelectMode: $isMultiSelectMode,
            onSkillSelected: { skill in
                if isMultiSelectMode {
                    toggleSkillSelection(skill)
                } else {
                    selectedSkill = skill
                    selectedSkills = [skill]
                    inspectorMode = .edit
                    activeSheet = .inspector
                }
            },
            onBulkAction: { action in handleBulkAction(action) },
            scoringEngine: scoringEngine,
            isRoutineFullySetup: isRoutineFullySetup
        )
    }
}

// MARK: - Supporting Types

enum BulkAction {
    case assign
    case move(Int16)
    case delete
}

// MARK: - iPhone Section Selector

struct SectionSelectorButton: View {
    let sectionNumber: Int16
    var sectionName: String? = nil
    let skillCount: Int
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Text(sectionName ?? "Section \(sectionNumber)")
                    .font(.headline)
                    .fontWeight(.semibold)

                HStack(spacing: 8) {
                    Label("\(skillCount)", systemImage: "star.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if skillCount > 0 {
                        Text("skills")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.1))
            )
            .foregroundColor(isSelected ? .white : .primary)
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(sectionName ?? "Section \(sectionNumber)") with \(skillCount) skills")
        .accessibilityHint(isSelected ? "Currently selected section" : "Tap to select this section")
    }
}
