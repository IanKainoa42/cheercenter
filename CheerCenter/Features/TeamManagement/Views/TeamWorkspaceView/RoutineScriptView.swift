import SwiftUI

struct RoutineScriptView: View {
    @ObservedObject var viewModel: RoutineScriptViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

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
