import CoreData
import SwiftUI

struct EditSkillView: View {
    let skill: Skill
    let onDismiss: (() -> Void)?
    @StateObject private var viewModel: EditSkillViewModel

    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var environmentDismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var showingDeleteConfirmation = false
    @State private var showingSkillSelection = false
    @State private var showingAssignment = false
    @State private var showingMoveMenu = false
    @State private var showingDuplicateConfirmation = false

    init(skill: Skill, onDismiss: (() -> Void)?) {
        self.skill = skill
        self.onDismiss = onDismiss
        self._viewModel = StateObject(wrappedValue: EditSkillViewModel(skill: skill))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Skill info header
                skillInfoHeader(skill: skill)

                // Basic skill info (read-only)
                skillDetailsSection(skill: skill)

                // Assignments section
                assignmentsSection(skill: skill)

                // Performance analytics
                let performanceSummary = skillViewModel.teamPerformanceSummary(for: skill)
                if performanceSummary.hasData {
                    skillPerformanceSection(summary: performanceSummary)
                }

                // Action buttons
                actionButtonsSection(skill: skill)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: $showingSkillSelection) {
            SkillReplacementView(skill: skill)
                .environmentObject(skillViewModel)
        }
        .onChange(of: showingSkillSelection) { _, newValue in
            if !newValue { viewModel.refresh() }
        }
        .alert("Delete Skill", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteSkill()
            }
        } message: {
            Text("Are you sure you want to delete this skill? This action cannot be undone.")
        }
        .sheet(isPresented: $showingAssignment) {
            SkillAssignmentView(
                skill: skill,
                forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
            )
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
        }
        .onChange(of: showingAssignment) { _, newValue in
            if !newValue { viewModel.refresh() }
        }
        .confirmationDialog("Move Skill", isPresented: $showingMoveMenu) {
            ForEach(1...10, id: \.self) { sectionNumber in
                if Int16(sectionNumber) != skill.sectionOrder {
                    Button("Section \(sectionNumber)") {
                        moveSkillToSection(Int16(sectionNumber))
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Select a section to move this skill to")
        }
        .alert("Duplicate Skill", isPresented: $showingDuplicateConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Duplicate") {
                duplicateSkill()
            }
        } message: {
            Text("This will create a copy of '\(skill.name ?? "this skill")' in the same section.")
        }
    }

    private func skillInfoHeader(skill: Skill) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.title2)
                        .fontWeight(.semibold)

                    Text(skill.difficulty ?? "Unknown Difficulty")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                assignmentStatusIndicator(skill: skill)
            }

            if skill.isSequence {
                HStack {
                    Image(systemName: "list.number")
                        .foregroundColor(.blue)
                    Text("Sequence Skill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }

    private func skillDetailsSection(skill: Skill) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("Skill Details")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Name:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(skill.name ?? "Unknown")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                HStack {
                    Text("Difficulty:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                HStack {
                    Text("Section:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Section \(skill.sectionOrder)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                if skill.isSequence {
                    HStack {
                        Text("Type:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Sequence")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }

                // Explicit Category Selection
                HStack {
                    Text("Category:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()

                    Menu {
                        ForEach(
                            SkillCategoryConstants.mainCategories.filter { $0 != "All" }, id: \.self
                        ) { categoryName in
                            Button(categoryName) {
                                updateSkillCategory(to: categoryName)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(skill.category?.name ?? "Uncategorized")
                                .fontWeight(.medium)
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundColor(.accentColor)
                    }
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }

    private func assignmentsSection(skill: Skill) -> some View {
        let isStuntSkill = skillViewModel.isStuntOrTossSkill(skill)
        let hasAssignments =
            isStuntSkill
            ? !(skill.stuntGroups?.allObjects.isEmpty ?? true)
            : !(skill.athletes?.allObjects.isEmpty ?? true)

        return VStack(spacing: 12) {
            HStack {
                Text(isStuntSkill ? "Assigned Stunt Groups" : "Assigned Athletes")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()

                if hasAssignments {
                    let count =
                        isStuntSkill
                        ? (skill.stuntGroups?.count ?? 0)
                        : (skill.athletes?.count ?? 0)
                    Text("\(count)")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor)
                        .cornerRadius(12)
                }
            }

            if hasAssignments {
                if isStuntSkill {
                    stuntGroupsList(skill: skill)
                } else {
                    athletesList(skill: skill)
                }
            } else {
                emptyAssignmentsView(isStuntSkill: isStuntSkill)
            }
        }
        .padding()
        .background(Color.green.opacity(0.05))
        .cornerRadius(12)
    }

    private func athletesList(skill: Skill) -> some View {
        VStack(spacing: 8) {
            ForEach(viewModel.sortedAthletes, id: \.id) { athlete in
                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(.accentColor)
                        .frame(width: 20)

                    Text(athlete.name ?? "Unknown")
                        .font(.subheadline)

                    Spacer()
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func stuntGroupsList(skill: Skill) -> some View {
        VStack(spacing: 12) {
            ForEach(viewModel.sortedStuntGroups, id: \.id) { group in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "person.3.fill")
                            .foregroundColor(.purple)
                        Text(group.name ?? "Unnamed Group")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        if let flyer = group.flyer {
                            athleteRoleRow(role: "Flyer", athlete: flyer)
                        }
                        if let mainBase = group.mainBase {
                            athleteRoleRow(role: "Main Base", athlete: mainBase)
                        }
                        if let sideBase = group.sideBase {
                            athleteRoleRow(role: "Side Base", athlete: sideBase)
                        }
                        if let frontSpot = group.frontSpot {
                            athleteRoleRow(role: "Front Spot", athlete: frontSpot)
                        }
                        if let spotter = group.spotter {
                            athleteRoleRow(role: "Spotter", athlete: spotter)
                        }
                    }
                    .padding(.leading, 24)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(Color.purple.opacity(0.05))
                .cornerRadius(8)
            }
        }
    }

    private func athleteRoleRow(role: String, athlete: Athlete) -> some View {
        HStack {
            Text(role)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)

            Text(athlete.name ?? "Unknown")
                .font(.caption)
        }
    }

    private func emptyAssignmentsView(isStuntSkill: Bool) -> some View {
        HStack {
            Image(systemName: isStuntSkill ? "person.3" : "person")
                .foregroundColor(.secondary)
            Text(isStuntSkill ? "No stunt groups assigned" : "No athletes assigned")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.vertical, 8)
    }

    private func skillPerformanceSection(summary: TeamSkillPerformanceSummary) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("Performance Analytics")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }

            VStack(spacing: 12) {
                // Hit rate
                HStack {
                    Text("Hit Rate:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(Int(summary.hitRate * 100))%")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(
                            summary.hitRate >= 0.8
                                ? .green : summary.hitRate >= 0.6 ? .orange : .red)
                }

                // Attempts
                HStack {
                    Text("Total Attempts:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(summary.totals.attempts)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                // Hits
                HStack {
                    Text("Hits:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(summary.hitCount)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                }

                // Misses
                HStack {
                    Text("Misses:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(summary.missCount)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.red)
                }

                // Average deduction
                HStack {
                    Text("Avg Deduction:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.2f", summary.totals.averageDeduction))
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(
                            summary.totals.averageDeduction < 0.5
                                ? .green : summary.totals.averageDeduction < 1.0 ? .orange : .red)
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.05))
        .cornerRadius(12)
    }

    private func actionButtonsSection(skill: Skill) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("Quick Actions")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }

            VStack(spacing: 12) {
                // Change Skill button
                Button(action: {
                    showingSkillSelection = true
                }) {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("Change Skill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.purple)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }

                // Assignment button
                Button(action: {
                    showingAssignment = true
                }) {
                    HStack {
                        Image(
                            systemName: skillViewModel.isStuntSkill(skill.name ?? "")
                                || skillViewModel.isTossSkill(skill.name ?? "")
                                ? "person.3.fill" : "person.fill")
                        Text(
                            skillViewModel.isStuntSkill(skill.name ?? "")
                                || skillViewModel.isTossSkill(skill.name ?? "")
                                ? "Assign Stunt Groups" : "Assign Athletes")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }

                // Done button
                Button(action: {
                    if let onDismiss = onDismiss {
                        onDismiss()
                    } else {
                        environmentDismiss()
                    }
                }) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Done")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }

                // Additional action buttons
                HStack(spacing: 12) {
                    Button(action: {
                        showingMoveMenu = true
                    }) {
                        HStack {
                            Image(systemName: "arrow.right.square")
                            Text("Move")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }

                    Button(action: {
                        showingDuplicateConfirmation = true
                    }) {
                        HStack {
                            Image(systemName: "doc.on.doc")
                            Text("Duplicate")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                }

                // Delete button (full width)
                Button(action: {
                    showingDeleteConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "trash")
                        Text("Delete Skill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .accessibilityLabel("Delete this skill")
            }
        }
        .padding()
    }

    private func assignmentStatusIndicator(skill: Skill) -> some View {
        let isAssigned =
            !(skill.athletes?.allObjects.isEmpty ?? true)
            || !(skill.stuntGroups?.allObjects.isEmpty ?? true)

        return HStack(spacing: 4) {
            Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundColor(isAssigned ? .green : .orange)

            Text(isAssigned ? "Assigned" : "Unassigned")
                .font(.caption)
                .foregroundColor(isAssigned ? .green : .orange)
        }
    }

    private func deleteSkill() {
        skillViewModel.deleteSkill(
            skill, context: PersistenceController.shared.container.viewContext)
        if let onDismiss = onDismiss {
            onDismiss()
        } else {
            environmentDismiss()
        }
    }

    private func moveSkillToSection(_ sectionNumber: Int16) {
        let skillService = SkillManagementService(context: viewContext)
        skillService.moveSkill(skill, toSectionNumber: sectionNumber)

        // Update the skill's section name to match the new section number
        skill.sectionName = "Section \(sectionNumber)"

        do {
            try viewContext.save()
        } catch {
            AppLogger.error("Error moving skill: \(error.localizedDescription)", category: .ui)
        }
    }

    private func duplicateSkill() {
        let skillService = SkillManagementService(context: viewContext)

        // Create a duplicate with a modified name
        let duplicateName = "\(skill.name ?? "Skill") (Copy)"

        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            guard let routine = skill.routine else {
                AppLogger.error(
                    "Error: Cannot duplicate skill - routine is nil", category: .business)
                return
            }
            _ = skillService.addSkill(
                to: routine,
                name: duplicateName,
                difficulty: skill.difficulty ?? "Level Appropriate",
                sectionName: skill.sectionName ?? "Section 1",
                sectionNumber: skill.sectionOrder,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: (skill.category?.value(forKey: "name") as? String)
            )
        } else {
            guard let routine = skill.routine else {
                AppLogger.error(
                    "Error: Cannot duplicate skill - routine is nil", category: .business)
                return
            }
            _ = skillService.addSkill(
                to: routine,
                name: duplicateName,
                difficulty: skill.difficulty ?? "Level Appropriate",
                sectionName: skill.sectionName ?? "Section 1",
                sectionNumber: skill.sectionOrder,
                categoryName: (skill.category?.value(forKey: "name") as? String)
            )
        }

        do {
            try viewContext.save()
        } catch {
            AppLogger.error("Error duplicating skill: \(error.localizedDescription)", category: .ui)
        }
    }

    private func updateSkillCategory(to categoryName: String) {
        let skillService = SkillManagementService(context: viewContext)
        skillService.updateSkill(skill, categoryName: categoryName)

        do {
            try viewContext.save()
            viewModel.refresh()
        } catch {
            AppLogger.error(
                "Error updating skill category: \(error.localizedDescription)", category: .ui)
        }
    }

    #Preview {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Back Handspring"
        skill.difficulty = "Level Appropriate"
        skill.sectionOrder = 1

        let skillViewModel = SkillViewModel()
        let stuntGroupViewModel = StuntGroupViewModel()

        return EditSkillView(skill: skill, onDismiss: nil)
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
    }

}
