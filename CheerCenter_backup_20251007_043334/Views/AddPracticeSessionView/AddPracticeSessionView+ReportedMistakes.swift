import SwiftUI

struct AddPracticeSessionViewReportedMistakes: View {
    let reportedMistakes: [MistakeReport]
    let onRemove: (MistakeReport) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Reported Mistakes")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if !reportedMistakes.isEmpty {
                    Text("\(reportedMistakes.count) mistake\(reportedMistakes.count == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            if reportedMistakes.isEmpty {
                Text("No mistakes reported yet. All skills are considered hits unless reported.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(reportedMistakes) { mistake in
                        AddPracticeSessionViewMistakeRow(mistake: mistake) {
                            onRemove(mistake)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

#Preview("Reported Mistakes") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    let m1 = MistakeReport(skill: skill, mistakeType: .athleteFall, athlete: nil)
    let m2 = MistakeReport(skill: skill, mistakeType: .buildingBobble, athlete: nil)
    return AddPracticeSessionViewReportedMistakes(reportedMistakes: [m1, m2], onRemove: { _ in })
        .environment(\.managedObjectContext, context)
        .padding()
}

