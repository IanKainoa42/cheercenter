import SwiftUI

struct RoutineScriptView: View {
    @ObservedObject var viewModel: RoutineScriptViewModel
    @State private var isAutoFilling = false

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
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.gray.opacity(0.08))
        )
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Preview

#Preview {
    RoutineScriptView_Preview()
}

private struct RoutineScriptView_Preview: View {
    var body: some View {
        let context = PersistenceController.preview.container.viewContext
        let team = Team(context: context)
        let _ = {
            team.id = UUID()
            team.name = "Preview Team"
        }()
        let viewModel = RoutineScriptViewModel(team: team)

        ScrollView {
            RoutineScriptView(viewModel: viewModel)
                .padding()
        }
    }
}
