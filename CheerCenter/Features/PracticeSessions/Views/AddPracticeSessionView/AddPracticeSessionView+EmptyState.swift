import SwiftUI

struct AddPracticeSessionViewEmptyState: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            
            Text("No Routine Found")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("This team doesn't have a routine set up yet. Please create a routine before recording practice sessions.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

#Preview("Empty State") {
    AddPracticeSessionViewEmptyState()
        .padding()
}

