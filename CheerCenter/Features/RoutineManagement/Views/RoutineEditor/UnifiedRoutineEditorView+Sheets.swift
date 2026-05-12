//
//  UnifiedRoutineEditorView+Sheets.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation
import SwiftUI
import SwiftIanKit

// MARK: - View Modifiers for Type-Checker Optimization

/// Encapsulates sheet presentation logic to reduce type-checker complexity
struct SheetModifiers: ViewModifier {
    @Binding var activeSheet: UnifiedRoutineEditorView.ActiveSheet?
    @Binding var selectedSection: Int16?
    let sectionOrder: [Int16]
    let groupedSkills: [Int16: [Skill]]
    let routine: Routine
    let skillViewModel: SkillViewModel
    let stuntGroupViewModel: StuntGroupViewModel

    func body(content: Content) -> some View {
        content
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .addSkill:
                    if let section = selectedSection {
                        UnifiedSkillPickerView(
                            routine: routine,
                            sectionName: "Section \(section)",
                            sectionNumber: section,
                            selectionMode: .single
                        )
                        .environmentObject(skillViewModel)
                        .environmentObject(stuntGroupViewModel)
                    }
                case .bulkAdd:
                    if let section = selectedSection {
                        UnifiedSkillPickerView(
                            routine: routine,
                            sectionName: "Section \(section)",
                            sectionNumber: section,
                            selectionMode: .multi
                        )
                        .environmentObject(skillViewModel)
                        .environmentObject(stuntGroupViewModel)
                    }
                case .routineScoring:
                    if let team = routine.team {
                        NavigationStack {
                            RoutineScoringView(team: team, isPresentedAsSheet: true)
                                .environmentObject(skillViewModel)
                        }
                    }
                case .sectionManagement:
                    NavigationStack {
                        SectionsSidebarView(
                            routine: routine,
                            sectionOrder: sectionOrder,
                            groupedSkills: groupedSkills,
                            selectedSection: $selectedSection
                        ) { section in
                            selectedSection = section
                            activeSheet = nil
                        }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { activeSheet = nil }
                                    .fontWeight(.bold)
                            }
                        }
                    }
                case .sectionManagement:
                    NavigationStack {
                        SectionsSidebarView(
                            routine: routine,
                            sectionOrder: sectionOrder,
                            groupedSkills: groupedSkills,
                            selectedSection: $selectedSection
                        ) { section in
                            selectedSection = section
                            activeSheet = nil
                        }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { activeSheet = nil }
                                    .fontWeight(.bold)
                            }
                        }
                    }
                case .legend:
                    RoutineVisualLegendView()
                case .inspector:
                    SkillInspectorPanel(
                        mode: inspectorMode,
                        selectedSkill: selectedSkill,
                        selectedSkills: Array(selectedSkills),
                        skillViewModel: skillViewModel,
                        onModeChanged: { newMode in inspectorMode = newMode },
                        onSkillUpdated: { activeSheet = nil },
                        onDismiss: {
                            // Clear selection state and dismiss inspector
                            selectedSkill = nil
                            selectedSkills.removeAll()
                            inspectorMode = .none
                            activeSheet = nil
                        }
                    )
                }
            }
    }
}

/// Encapsulates lifecycle event handlers to reduce type-checker complexity
struct LifecycleModifiers: ViewModifier {
    @Binding var isInitialLoad: Bool
    let skillsCount: Int
    let selectedSkills: Set<Skill>
    let sectionOrder: [Int16]
    @Binding var selectedSection: Int16?
    @Binding var refreshTrigger: UUID
    let uiDebouncer: Debouncer
    let updateCachedProperties: () -> Void

    func body(content: Content) -> some View {
        content
            .onAppear {
                // Delay initial load to prevent blocking gesture recognition
                if isInitialLoad {
                    isInitialLoad = false
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 50_000_000)  // 50ms delay
                        updateCachedProperties()
                    }
                }
            }
            .onChange(of: skillsCount) { _, _ in
                // Debounce rapid changes to prevent gesture blocking
                uiDebouncer.debounce {
                    Task { @MainActor in
                        updateCachedProperties()
                    }
                }
            }
            .onChange(of: selectedSkills) { _, _ in
                // Debounce rapid selection changes
                uiDebouncer.debounce {
                    Task { @MainActor in
                        updateCachedProperties()
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .skillAssignmentChanged)) { _ in
                // Force refresh when skill assignments change
                refreshTrigger = UUID()
                uiDebouncer.debounce {
                    Task { @MainActor in
                        updateCachedProperties()
                    }
                }
            }
            .onAppear {
                // Select first section by default
                if selectedSection == nil && !sectionOrder.isEmpty {
                    selectedSection = sectionOrder.first
                }
            }
            .onChange(of: sectionOrder) { _, newOrder in
                if selectedSection == nil && !newOrder.isEmpty {
                    selectedSection = newOrder.first
                }
            }
    }
}
