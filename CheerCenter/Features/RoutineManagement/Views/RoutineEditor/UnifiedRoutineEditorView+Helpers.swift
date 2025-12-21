//
//  UnifiedRoutineEditorView+Helpers.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import SwiftUI
import UIKit

// MARK: - Content and Helpers

extension UnifiedRoutineEditorView {
    var iPhoneContentView: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionSelectorButton(
                            sectionNumber: sectionNumber,
                            skillCount: groupedSkills[sectionNumber]?.count ?? 0,
                            isSelected: selectedSection == sectionNumber
                        ) {
                            selectedSection = sectionNumber
                            selectedSkill = nil
                            selectedSkills.removeAll()
                            inspectorMode = .none
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 8)

            Divider()

            if let section = selectedSection {
                iPhoneSkillsPanel(for: section)
            } else {
                Text("Select a section to view skills")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            if UIDevice.current.userInterfaceIdiom == .phone { showingInspector = true }
        case .move(let targetSection):
            moveSelectedSkillsToSection(targetSection)
        case .delete:
            deleteSelectedSkills()
        case .createSequence:
            // Feature disabled
            break
        }
    }

    func moveSelectedSkillsToSection(_ targetSection: Int16) {
        for skill in selectedSkillsArray { skill.sectionOrder = targetSection }

        do {
            try viewContext.save()
            renumberAllSections()
            selectedSkills.removeAll()
            inspectorMode = .none
        } catch {
            AppLogger.coreData("Error moving skills: \(error.localizedDescription)", level: .error)
        }
    }

    func renumberAllSections() {
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        let currentGroupedSkills = Dictionary(grouping: allSkills) { $0.sectionOrder }
        let sortedSections = currentGroupedSkills.keys.sorted()

        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills { skill.sectionOrder = Int16(newIndex + 1) }
        }

        do {
            try viewContext.save()
        } catch {
            AppLogger.coreData(
                "Error renumbering sections: \(error.localizedDescription)", level: .error)
        }
    }

    func deleteSelectedSkills() {
        for skill in selectedSkillsArray { skillViewModel.deleteSkill(skill, context: viewContext) }
        renumberAllSections()
        selectedSkills.removeAll()
        inspectorMode = .none
    }

    var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))
            emptyHeader
            emptyButtons
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }

    var emptyHeader: some View {
        VStack(spacing: 8) {
            Text("No skills yet")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text("Add skills to build your routine")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    var emptyButtons: some View {
        VStack(spacing: 12) {
            Button(
                action: {
                    selectedSection = 1
                    showingAddSkill = true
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
                    showingBulkAdd = true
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

// MARK: - Panels

extension UnifiedRoutineEditorView {
    var iPadContentColumn: some View {
        let skills: [Skill] = selectedSection.flatMap { groupedSkills[$0] } ?? []
        return VStack(spacing: 0) {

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
                        showingInspector = true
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
                    showingInspector = true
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
    case createSequence
}

// MARK: - iPhone Section Selector

struct SectionSelectorButton: View {
    let sectionNumber: Int16
    let skillCount: Int
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Text("Section \(sectionNumber)")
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
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.1))
            )
            .foregroundColor(isSelected ? .white : .primary)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Section \(sectionNumber) with \(skillCount) skills")
        .accessibilityHint(isSelected ? "Currently selected section" : "Tap to select this section")
    }
}

