import SwiftUI

struct ConflictWarningView: View {
    let message: String
    
    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.caption)
                .foregroundColor(.orange)
        }
        .padding(.horizontal, AppConfiguration.UI.smallPadding)
        .padding(.vertical, 4)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }
}
