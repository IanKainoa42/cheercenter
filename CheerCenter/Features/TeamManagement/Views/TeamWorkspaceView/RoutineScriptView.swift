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
            
            #if DEBUG
            // Temporary development feature: Auto-fill routine
            Button(action: {
                Task {
                    isAutoFilling = true
                    await viewModel.autoFillRoutine()
                    isAutoFilling = false
                }
            }) {
                HStack {
                    if isAutoFilling {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                    Text(isAutoFilling ? "Auto-filling..." : "Auto-Fill Routine (Dev)")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            .disabled(isAutoFilling)
            .padding(.top, 8)
            #endif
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
