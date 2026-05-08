import SwiftUI

struct AthleteSummaryView: View {
    let rosteredAthleteCount: Int
    let teamSize: Int

    private var showsConfiguredSize: Bool {
        teamSize > rosteredAthleteCount
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(showsConfiguredSize ? "Athlete Profiles" : "Total Athletes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fontWeight(.medium)

                Text("\(rosteredAthleteCount)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                if showsConfiguredSize {
                    Text("Team size: \(teamSize)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Image(systemName: "person.3.fill")
                .font(.largeTitle)
                .foregroundStyle(AppConfiguration.Colors.primary.opacity(0.2))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            showsConfiguredSize
                ? "Athlete Profiles: \(rosteredAthleteCount), Team size: \(teamSize)"
                : "Total Athletes: \(rosteredAthleteCount)"
        )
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

            AthleteSummaryView(rosteredAthleteCount: 8, teamSize: 24)
                .padding()
        }
    }
#endif
