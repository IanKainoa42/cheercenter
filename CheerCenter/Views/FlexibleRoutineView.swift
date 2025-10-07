//
//  FlexibleRoutineView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

/// New flexible routine view that groups skills by section metadata instead of using Section entities
struct FlexibleRoutineView: View {
    let routine: Routine
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    @Environment(\.managedObjectContext)
    private var viewContext
    
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    @State private var showingEditSkill = false
    @State private var showingBulkAssignment = false
    @State private var showingAthleteAssignment = false
    @State private var selectedSkill: Skill?
    @State private var skillToEdit: Skill?
    @State private var skillToAssign: Skill?
    @State private var selectedSkills: [Skill] = []
    @State private var isMultiSelectMode = false
    @State private var selectedSectionNumber: Int16 = 0
    @State private var showingSectionManagement = false
    @State private var refreshTrigger = false
    
    // Performance optimization: debounce UI updates
    private let uiDebouncer = Debouncer.shared
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }
    
    private var groupedSkills: [Int16: [Skill]] {
        // Always recalculate to ensure data is fresh when skills change
        // The @FetchRequest will trigger view updates when Core Data changes
        // The refreshTrigger ensures we also update when relationships change
        _ = refreshTrigger // This forces the view to recalculate when refreshTrigger changes
        return Dictionary(grouping: skills) { skill in
            skill.sectionOrder
        }
    }
    
    private var sectionOrder: [Int16] {
        groupedSkills.keys.sorted()
    }
    
    private var routineContentView: some View {
        VStack(spacing: 0) {
            routineSummaryHeader
            skillsListView
        }
    }
    
    private var skillsListView: some View {
        List {
            ForEach(sectionOrder, id: \.self) { sectionNumber in
                sectionView(for: sectionNumber)
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func sectionView(for sectionNumber: Int16) -> some View {
        SwiftUI.Section(header: sectionHeaderView(for: sectionNumber)) {
            ForEach(groupedSkills[sectionNumber] ?? [], id: \.objectID) { skill in
                skillRowView(for: skill)
            }
            .onDelete { indexSet in
                deleteSkills(at: indexSet, in: sectionNumber)
            }
        }
    }
    
    private func sectionHeaderView(for sectionNumber: Int16) -> some View {
        EnhancedSectionHeaderView(
            sectionNumber: sectionNumber,
            skills: groupedSkills[sectionNumber] ?? [],
            skillViewModel: skillViewModel,
            onAddSkill: {
                selectedSectionNumber = sectionNumber
                showingAddSkill = true
            }
        )
    }
    
    private func skillRowView(for skill: Skill) -> some View {
        EnhancedSkillRowView(
            skill: skill,
            isMultiSelectMode: isMultiSelectMode,
            isSelected: selectedSkills.contains(skill),
            onEdit: {
                skillToEdit = skill
                showingEditSkill = true
            },
            onAssignAthletes: {
                skillToAssign = skill
                showingAthleteAssignment = true
            },
            onToggleSelection: {
                toggleSkillSelection(skill)
            }
        )
        .environmentObject(skillViewModel)
        .contextMenu {
            SectionMoveMenu(skill: skill, availableSections: sectionOrder, onMove: { skill, section in
                // Delay the action to avoid context menu interaction warnings
                DispatchQueue.main.async {
                    moveSkillToSection(skill, to: section)
                }
            })
        }
    }
    
    private func toggleSkillSelection(_ skill: Skill) {
        uiDebouncer.debounce {
            if selectedSkills.contains(skill) {
                selectedSkills.removeAll { $0 == skill }
            } else {
                selectedSkills.append(skill)
            }
        }
    }
    
    /// Refreshes the view when skill assignments change
    private func refreshView() {
        refreshTrigger.toggle()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if skills.isEmpty {
                emptyStateView
            } else {
                routineContentView
            }
        }
        .navigationTitle("Routine")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { routineToolbar }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(routine: routine, sectionName: "Section \(selectedSectionNumber)", sectionNumber: selectedSectionNumber)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAdd) {
            BulkAddSkillsView(routine: routine, sectionName: "Section \(selectedSectionNumber)", sectionNumber: selectedSectionNumber)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAssignment) {
            if !selectedSkills.isEmpty {
                MultiSkillAssignmentView(skills: selectedSkills)
                    .environmentObject(skillViewModel)
                    .onDisappear {
                        isMultiSelectMode = false
                        selectedSkills.removeAll()
                        refreshView()
                    }
            }
        }
        .sheet(isPresented: $showingEditSkill) {
            if let skill = skillToEdit {
                EditSkillView(skill: skill, onDismiss: {
                    showingEditSkill = false
                })
                    .environmentObject(skillViewModel)
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close", action: { showingEditSkill = false })
                    .buttonStyle(.bordered)
                }
            }
        }
        .sheet(isPresented: $showingAthleteAssignment) { athleteAssignmentSheet }
        .sheet(isPresented: $showingSectionManagement) {
            SectionManagementView(routine: routine)
        }
        .onChange(of: showingEditSkill) { newValue in
            if !newValue {
                // Clean up when edit sheet closes
                skillToEdit = nil
            }
        }
        .onChange(of: showingAthleteAssignment) { newValue in
            if !newValue {
                // Clean up when athlete assignment sheet closes
                skillToAssign = nil
            }
        }
        .onAppear {
            refreshView()
        }
    }
    
    private func deleteSkills(at indexSet: IndexSet, in sectionNumber: Int16) {
        guard let sectionSkills = groupedSkills[sectionNumber] else { return }
        
        for index in indexSet {
            let skill = sectionSkills[index]
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
    }
    
    private func moveSkillToSection(_ skill: Skill, to sectionNumber: Int16) {
        skill.sectionOrder = sectionNumber
        
        do {
            try viewContext.save()
            refreshView()
        } catch {
            print("Error moving skill to section: \(error)")
        }
    }
    
    // MARK: - Computed Properties
    
    private var totalSkills: Int { skills.count }
    private var totalSkillInstances: Int { 
        skillViewModel.getTotalSkillInstances(for: Array(skills))
    }
    private var assignedSkills: Int { 
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count 
    }
    private var uniqueSections: Int {
        Set(skills.map { $0.sectionOrder }).count
    }
    
    // MARK: - View Components
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))
            emptyStateHeader
            emptyStateButtons
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }

    private var emptyStateHeader: some View {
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

    private var emptyStateButtons: some View {
        VStack(spacing: 12) {
            Button(
                action: {
                    selectedSectionNumber = 0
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
                    selectedSectionNumber = 0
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
    
    private var routineSummaryHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Routine Summary")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("\(uniqueSections) sections • \(totalSkills) skills • \(totalSkillInstances) attempts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Progress indicator
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(assignedSkills)/\(totalSkills)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text("assigned")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress bar
            ProgressView(value: Double(assignedSkills), total: Double(totalSkills))
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.secondarySystemBackground))
        )
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - Toolbar Content

extension FlexibleRoutineView {
    @ToolbarContentBuilder private var routineToolbar: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu(
                content: {
                    Button("Add Skill", action: {
                        selectedSectionNumber = 0
                        showingAddSkill = true
                    })
                    Button("Bulk Add Skills", action: {
                        selectedSectionNumber = 0
                        showingBulkAdd = true
                    })
                    Button("Bulk Assign Athletes", action: {
                        isMultiSelectMode = true
                    })
                    Button("Manage Sections", action: {
                        showingSectionManagement = true
                    })
                    Divider()
                    Button("Routine Scoring", action: {
                        // Navigate to scoring view
                    })
                },
                label: {
                    Image(systemName: "ellipsis.circle")
                }
            )
        }

        if isMultiSelectMode {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel", action: {
                    isMultiSelectMode = false
                    selectedSkills.removeAll()
                })
            }
        }

        if isMultiSelectMode && !selectedSkills.isEmpty {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Assign (\(selectedSkills.count))", action: {
                    showingBulkAssignment = true
                })
                .buttonStyle(.borderedProminent)
            }
        }
    }
}

// MARK: - Sheets

private extension FlexibleRoutineView {
    @ViewBuilder var athleteAssignmentSheet: some View {
        if let skill = skillToAssign {
            SkillAssignmentView(skill: skill)
                .environmentObject(skillViewModel)
                .environmentObject(StuntGroupViewModel())
                .onDisappear { refreshView() }
        } else {
            VStack {
                Text("No skill selected")
                    .font(.title2)
                    .padding()
                Button("Close", action: { showingAthleteAssignment = false })
                    .buttonStyle(.bordered)
            }
        }
    }
}
