import SwiftUI

struct LevelBadge: View {
    let level: Int
    var font: Font = .caption.weight(.semibold)
    var horizontalPadding: CGFloat = 10
    var verticalPadding: CGFloat = 4

    var body: some View {
        Text("Level \(level)")
            .font(font)
            .foregroundColor(AppConfiguration.Colors.primary)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(AppConfiguration.Colors.primary.opacity(0.12))
            .clipShape(Capsule())
    }
}

#Preview {
    VStack(spacing: 16) {
        LevelBadge(level: 3)
        LevelBadge(level: 4, font: .callout.weight(.semibold), horizontalPadding: 12, verticalPadding: 6)
    }
    .padding()
}
