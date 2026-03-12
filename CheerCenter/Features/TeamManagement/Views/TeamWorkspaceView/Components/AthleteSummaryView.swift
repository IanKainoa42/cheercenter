import SwiftUI

struct AthleteSummaryView: View {
    let athleteCount: Int

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Athletes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fontWeight(.medium)

                Text("\(athleteCount)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }

            Spacer()

            Image(systemName: "person.3.fill")
                .font(.largeTitle)
                .foregroundStyle(AppConfiguration.Colors.primary.opacity(0.2))
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(AppConfiguration.Colors.secondaryBackground)
                .shadow(
                    color: AppConfiguration.UI.Shadow.color,
                    radius: AppConfiguration.UI.Shadow.radius,
                    x: AppConfiguration.UI.Shadow.x,
                    y: AppConfiguration.UI.Shadow.y
                )
        )
    }
}

#if DEBUG
    #Preview {
        ZStack {
            AppConfiguration.Colors.secondaryBackground
                .ignoresSafeArea()

            AthleteSummaryView(athleteCount: 24)
                .padding()
        }
    }
#endif
