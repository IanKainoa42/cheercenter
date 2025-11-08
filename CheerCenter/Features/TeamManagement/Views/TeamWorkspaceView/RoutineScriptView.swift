import SwiftUI

struct RoutineScriptView: View {
    @ObservedObject var viewModel: RoutineScriptViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            RoutineDifficultyChecklistView(categories: $viewModel.difficultyCategories, teamLevel: viewModel.teamLevel)

            RoutineScriptCategorySummaryRow(totals: viewModel.totalsByCategory)

            Divider()

            if viewModel.sections.isEmpty {
                RoutineScriptEmptyState {
                    viewModel.addSection()
                }
            } else {
                VStack(spacing: 12) {
                    ForEach($viewModel.sections) { $section in
                        RoutineScriptSectionCard(
                            section: $section,
                            categories: viewModel.categories,
                            onMoveUp: { viewModel.moveSectionUp(section.id) },
                            onMoveDown: { viewModel.moveSectionDown(section.id) },
                            onDelete: { viewModel.removeSection(section.id) },
                            onAddBelow: { viewModel.addSection(after: section.id) }
                        )
                    }
                }
            }

            Button(action: {
                viewModel.addSection()
            }) {
                Label("Add Section", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.gray.opacity(0.08))
        )
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Routine Script")
                    .font(.title3.weight(.semibold))
                Text("Quickly outline each section before editing the routine.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Label {
                Text("\(viewModel.totalPlannedSkills)")
                    .monospacedDigit()
            } icon: {
                Image(systemName: "sum")
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(
                Capsule()
                    .fill(Color.accentColor.opacity(0.15))
            )
            .accessibilityLabel("Planned skills: \(viewModel.totalPlannedSkills)")
        }
    }
}

// MARK: - Difficulty Checklist

private struct RoutineDifficultyChecklistView: View {
    @Binding var categories: [RoutineDifficultyCategoryPlan]
    let teamLevel: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Difficulty Checklist")
                        .font(.headline)
                    Text("Mirror United score sheet drivers before filling sequence details.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            VStack(spacing: 12) {
                ForEach($categories) { $category in
                    RoutineDifficultyCategoryCard(category: $category, teamLevel: teamLevel)
                }
            }
        }
    }
}

private struct RoutineDifficultyCategoryCard: View {
    @Binding var category: RoutineDifficultyCategoryPlan
    let teamLevel: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                Circle()
                    .fill(category.type.accentColor.opacity(0.18))
                    .frame(width: 34, height: 34)
                    .overlay(
                        Image(systemName: category.type.iconName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(category.type.accentColor)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.type.displayName)
                        .font(.subheadline.weight(.semibold))
                    Text(category.overview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let driverBinding = Binding($category.participationDriver) {
                DifficultyParticipationDriverView(
                    driver: driverBinding,
                    accentColor: category.type.accentColor,
                    categoryType: category.type,
                    teamLevel: teamLevel
                )
            }

            // Show skill groups for stunts, tosses, pyramid, standing tumbling, running tumbling, and jumps
            if category.type == .stunts || category.type == .tosses || category.type == .pyramid ||
               category.type == .standingTumbling || category.type == .runningTumbling || category.type == .jumps {
                VStack(spacing: 8) {
                    ForEach($category.skillGroups) { $skillGroup in
                        SkillGroupRow(
                            skillGroup: $skillGroup,
                            accentColor: category.type.accentColor,
                            categoryType: category.type,
                            teamLevel: teamLevel
                        )
                    }
                    
                    Button(action: {
                        var updatedCategory = category
                        updatedCategory.skillGroups.append(SkillGroupEntry(skillName: "", groupCount: 0))
                        category = updatedCategory
                    }) {
                        Label("Add Skill", systemImage: "plus.circle")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                // Show regular skill slots for other categories
                VStack(spacing: 8) {
                    ForEach($category.skillSlots) { $slot in
                        DifficultySkillSlotRow(
                            slot: $slot,
                            accentColor: category.type.accentColor,
                            categoryType: category.type,
                            teamLevel: teamLevel
                        )
                    }
                }
            }

            TextField("Add notes (counts, formations, etc.)", text: $category.notes)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

private struct DifficultyParticipationDriverView: View {
    @Binding var driver: DifficultyParticipationDriver
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    @State private var showingSkillPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(driver.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(accentColor)

            Picker("Participation Requirement", selection: $driver.selectedRequirement) {
                ForEach(driver.requirementOptions) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.segmented)

            Button(action: {
                showingSkillPicker = true
            }) {
                HStack {
                    Text(driver.skillName.isEmpty 
                         ? "Select skill for \(driver.selectedRequirement.displayName)"
                         : driver.skillName)
                        .font(.subheadline)
                        .foregroundColor(driver.skillName.isEmpty ? .secondary : .primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showingSkillPicker) {
            RoutineScriptSkillPickerView(
                teamLevel: teamLevel,
                categoryType: categoryType,
                requiredTier: nil, // Participation drivers don't have tier restrictions
                selectedSkillName: $driver.skillName
            )
        }
    }
}

private struct DifficultySkillSlotRow: View {
    @Binding var slot: RoutineDifficultySkillSlot
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    @State private var showingSkillPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(slot.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentColor)
                Spacer()
                Text(slot.requiredTier.label)
                    .font(.caption2.weight(.medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(accentColor.opacity(0.15))
                    )
                if let requirement = slot.requiredParticipation {
                    Text(requirement.displayName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Button(action: {
                showingSkillPicker = true
            }) {
                HStack {
                    Text(slot.skillName.isEmpty 
                         ? "Select skill"
                         : slot.skillName)
                        .font(.subheadline)
                        .foregroundColor(slot.skillName.isEmpty ? .secondary : .primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showingSkillPicker) {
            RoutineScriptSkillPickerView(
                teamLevel: teamLevel,
                categoryType: categoryType,
                requiredTier: slot.requiredTier,
                selectedSkillName: $slot.skillName
            )
        }
    }
}

// MARK: - Summary Row

private struct RoutineScriptCategorySummaryRow: View {
    let totals: [RoutineScriptCategoryTotal]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(totals) { entry in
                    RoutineScriptCategoryPill(entry: entry)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Helpers

private extension RoutineDifficultyCategoryType {
    var iconName: String {
        switch self {
        case .stunts:
            return "figure.2.and.child.holdinghands"
        case .pyramid:
            return "triangle"
        case .tosses:
            return "arrow.triangle.2.circlepath.camera"
        case .standingTumbling:
            return "figure.stand.line.dotted.figure.stand"
        case .runningTumbling:
            return "hare.fill"
        case .jumps:
            return "arrow.up.right"
        }
    }

    var accentColor: Color {
        switch self {
        case .stunts:
            return .purple
        case .pyramid:
            return .pink
        case .tosses:
            return .orange
        case .standingTumbling:
            return .blue
        case .runningTumbling:
            return .teal
        case .jumps:
            return .cyan
        }
    }
}

private extension Binding {
    init?(_ source: Binding<Value?>) {
        guard let wrappedValue = source.wrappedValue else {
            return nil
        }
        self.init(
            get: { source.wrappedValue ?? wrappedValue },
            set: { source.wrappedValue = $0 }
        )
    }
}

private struct RoutineScriptCategoryPill: View {
    let entry: RoutineScriptCategoryTotal

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: entry.category.symbolName)
                    .font(.caption)
                Text(entry.category.shortName)
                    .font(.caption.weight(.medium))
            }
            .foregroundColor(entry.category.accentColor)

            Text("\(entry.total)")
                .font(.headline.monospacedDigit())
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(entry.category.accentColor.opacity(0.15))
        )
    }
}

// MARK: - Skill Group Row (for stunts, tosses, pyramid, standing tumbling, running tumbling, jumps)

/// Row for selecting a skill with group count
/// Skills are selected from dropdown picker (no text input)
/// Picker is filtered by team level and category type
private struct SkillGroupRow: View {
    @Binding var skillGroup: SkillGroupEntry
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    @State private var showingSkillPicker = false
    
    private var quantityLabel: String {
        // Use "Groups" for stunts/tosses/pyramid, "Quantity" for tumbling and jumps
        switch categoryType {
        case .stunts, .tosses, .pyramid:
            return "Groups:"
        case .standingTumbling, .runningTumbling, .jumps:
            return "Quantity:"
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Skill picker button - opens dropdown sheet (no keyboard/text input)
            // Skills are filtered by team level and category type in the picker
            Button(action: {
                showingSkillPicker = true
            }) {
                HStack {
                    Text(skillGroup.skillName.isEmpty ? "Select skill" : skillGroup.skillName)
                        .font(.subheadline)
                        .foregroundColor(skillGroup.skillName.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
            
            Text(quantityLabel)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Stepper(value: $skillGroup.groupCount, in: 0...20) {
                Text("\(skillGroup.groupCount)")
                    .font(.headline.monospacedDigit())
                    .foregroundColor(accentColor)
                    .frame(minWidth: 30)
            }
        }
        .sheet(isPresented: $showingSkillPicker) {
            RoutineScriptSkillPickerView(
                teamLevel: teamLevel,
                categoryType: categoryType,
                requiredTier: nil, // No tier restriction for skill groups
                selectedSkillName: $skillGroup.skillName
            )
        }
    }
}

// MARK: - Pyramid Skill Row (legacy - keeping for backward compatibility)

// MARK: - Section Card

private struct RoutineScriptSectionCard: View {
    @Binding var section: RoutineScriptSection
    let categories: [RoutineScriptCategory]
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onDelete: () -> Void
    let onAddBelow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                TextField("Section name", text: $section.title)
                    .textFieldStyle(.roundedBorder)
                    .font(.subheadline.weight(.semibold))

                Spacer()

                Text("\(section.totalCount) total")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                SectionControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown, onDelete: onDelete, onAddBelow: onAddBelow)
            }

            VStack(spacing: 10) {
                ForEach(categories) { category in
                    RoutineScriptCountRow(
                        category: category,
                        count: Binding(
                            get: { section.counts[category.name] ?? 0 },
                            set: { newValue in
                                var updatedSection = section
                                updatedSection.counts[category.name] = newValue
                                section = updatedSection
                            }
                        )
                    )
                }
            }

            TextField("Add quick notes", text: $section.notes)
                .textFieldStyle(.roundedBorder)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
        )
    }
}

private struct SectionControls: View {
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onDelete: () -> Void
    let onAddBelow: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            ControlButton(systemName: "arrow.up", action: onMoveUp, accessibilityLabel: "Move section up")
            ControlButton(systemName: "arrow.down", action: onMoveDown, accessibilityLabel: "Move section down")
            ControlButton(systemName: "plus", action: onAddBelow, accessibilityLabel: "Insert section below")
            ControlButton(systemName: "trash", action: onDelete, accessibilityLabel: "Delete section", tint: .red)
        }
    }
}

private struct ControlButton: View {
    let systemName: String
    let action: () -> Void
    var accessibilityLabel: String
    var tint: Color = .secondary

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.caption)
                .frame(width: 28, height: 28)
                .foregroundStyle(tint)
                .background(
                    Circle()
                        .fill(Color.secondary.opacity(0.15))
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Count Row

private struct RoutineScriptCountRow: View {
    let category: RoutineScriptCategory
    @Binding var count: Int

    var body: some View {
        Stepper(value: $count, in: 0...64) {
            HStack(spacing: 12) {
                Circle()
                    .fill(category.accentColor.opacity(0.25))
                    .frame(width: 28, height: 28)
                    .overlay(
                        Image(systemName: category.symbolName)
                            .font(.caption2)
                            .foregroundColor(category.accentColor)
                    )

                Text(category.name)
                    .font(.subheadline)

                Spacer()

                Text("\(count)")
                    .font(.headline.monospacedDigit())
                    .foregroundColor(category.accentColor)
            }
        }
        .accessibilityValue("\(count) planned \(category.name) skills")
    }
}

// MARK: - Empty State

private struct RoutineScriptEmptyState: View {
    let onAddSection: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.grid.2x2.dashed")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("No scripted sections yet")
                .font(.headline)
            Text("Use the button below to start outlining your routine by section and category.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onAddSection) {
                Label("Start Script", systemImage: "plus.circle")
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Preview Team"
    let viewModel = RoutineScriptViewModel(team: team)

    return ScrollView {
        RoutineScriptView(viewModel: viewModel)
            .padding()
    }
}
