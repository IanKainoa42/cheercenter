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
            RoundedRectangle(
                cornerRadius: AppConfiguration.UI.largeCornerRadius, style: .continuous
            )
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
    let team: Team
    let viewModel: RoutineScriptViewModel

    init() {
        let context = PersistenceController.preview.container.viewContext
        let t = Team(context: context)
        t.id = UUID()
        t.name = "Preview Team"
        self.team = t
        self.viewModel = RoutineScriptViewModel(team: t)
    }

    var body: some View {
        ScrollView {
            RoutineScriptView(viewModel: viewModel)
                .padding()
        }
    }
}
