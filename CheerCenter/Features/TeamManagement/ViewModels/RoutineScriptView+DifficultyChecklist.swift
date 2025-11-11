import SwiftUI

struct RoutineDifficultyChecklistView: View {
    @Binding var categories: [RoutineDifficultyCategoryPlan]
    let forcePersistence: () -> Void
    let teamLevel: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            checklistHeader

            VStack(spacing: 12) {
                ForEach(categories) { category in
                    RoutineDifficultyCategoryCard(
                        category: Binding(
                            get: {
                                categories.first(where: { $0.id == category.id }) ?? category
                            },
                            set: { newValue in
                                if let index = categories.firstIndex(where: { $0.id == category.id }) {
                                    categories[index] = newValue
                                }
                            }
                        ),
                        forcePersistence: forcePersistence,
                        teamLevel: teamLevel
                    )
                }
            }
        }
    }

    private var checklistHeader: some View {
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
    }
}