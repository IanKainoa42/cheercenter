import SwiftUI

struct AddPracticeSessionViewScoringPreview: View {
    let score: Double
    let guidance: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Scoring Preview")
                .font(.subheadline)
                .fontWeight(.medium)
            Text("Score: \(score, specifier: "%.2f")")
            Text(guidance)
                .foregroundColor(.secondary)
        }
    }
}
