import SwiftUI

struct RoutineScriptView: View {
    @ObservedObject var viewModel: RoutineScriptViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            RoutineScriptHeader(totalPlannedSkills: viewModel.totalPlannedSkills)

            RoutineDifficultyChecklistView(
                categories: $viewModel.difficultyCategories,
                forcePersistence: { viewModel.forcePersistence() },
                teamLevel: viewModel.teamLevel
            )

            RoutineScriptCategorySummaryRow(totals: viewModel.totalsByCategory)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius, style: .continuous)
                .fill(Color.gray.opacity(0.08))
        )
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Preview

#Preview {
    RoutineScriptViewPreview()
}

private struct RoutineScriptViewPreview: View {
    var body: some View {
        let context = PersistenceController.preview.container.viewContext
        let team = {
            let t = Team(context: context)
            t.id = UUID()
            t.name = "Preview Team"
            return t
        }()
        let viewModel = RoutineScriptViewModel(team: team)

        ScrollView {
            RoutineScriptView(viewModel: viewModel)
                .padding()
        }
    }
}
