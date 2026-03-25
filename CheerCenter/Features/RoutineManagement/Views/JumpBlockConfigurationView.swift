import CheerRulesKit
import SwiftUI

/// View for configuring jump blocks in a routine
/// Allows coaches to select block type and individual jumps
struct JumpBlockConfigurationView: View {
    @Binding var configuration: JumpBlockConfiguration
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 16) {
            // Block Type Picker
            blockTypePicker

            Divider()

            // Jump Selectors
            jumpSelectors

            // Score Preview
            scorePreview

            // Warning if no variety
            if let warning = configuration.warningMessage {
                warningBanner(warning)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(colorScheme == .dark ? AppConfiguration.Colors.secondaryBackground : AppConfiguration.Colors.background)
                .shadow(
                    color: AppConfiguration.UI.Shadow.color,
                    radius: AppConfiguration.UI.Shadow.largeRadius,
                    x: AppConfiguration.UI.Shadow.largeX,
                    y: AppConfiguration.UI.Shadow.largeY
                )
        )
    }

    // MARK: - Block Type Picker

    private var blockTypePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Jump Configuration")
                .font(.headline)
                .foregroundColor(.primary)

            Picker("Block Type", selection: $configuration.blockType) {
                ForEach(JumpBlockType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: configuration.blockType) { _, newType in
                // Reset jump3 when switching to doubleOnly
                if newType == .doubleOnly {
                    configuration.jump3 = nil
                } else if configuration.jump3 == nil {
                    configuration.jump3 = ""
                }
            }

            Text(configuration.blockType.description)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Jump Selectors

    private var jumpSelectors: some View {
        VStack(spacing: 12) {
            jumpPicker(label: "Jump 1", selection: $configuration.jump1)
            jumpPicker(label: "Jump 2", selection: $configuration.jump2)

            if configuration.blockType != .doubleOnly {
                jumpPicker(
                    label: configuration.blockType == .doublePlusSingle ? "Single Jump" : "Jump 3",
                    selection: Binding(
                        get: { configuration.jump3 ?? "" },
                        set: { configuration.jump3 = $0 }
                    )
                )
            }
        }
    }

    private func jumpPicker(label: String, selection: Binding<String>) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)

            Picker(label, selection: selection) {
                Text("Unassigned").tag("")
                ForEach(JumpOptions.standardJumps, id: \.self) { jump in
                    Text(jump).tag(jump)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Score Preview

    private var scorePreview: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Expected Score")
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%.1f", configuration.expectedScore))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(scoreColor)

                    Text("/ 2.0")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Variety indicator
            if configuration.totalJumps >= 2 {
                varietyIndicator
            }
        }
        .padding(.top, 8)
    }

    private var varietyIndicator: some View {
        HStack(spacing: 4) {
            Image(
                systemName: configuration.hasVariety
                    ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
            )
            .foregroundColor(configuration.hasVariety ? .green : .orange)

            Text(configuration.hasVariety ? "Variety ✓" : "No Variety")
                .font(.caption)
                .foregroundColor(configuration.hasVariety ? .green : .orange)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(
                    configuration.hasVariety ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
        )
    }

    private var scoreColor: Color {
        switch configuration.expectedScore {
        case 2.0:
            return .green
        case 1.5:
            return .orange
        default:
            return .red
        }
    }

    // MARK: - Warning Banner

    private func warningBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "lightbulb.fill")
                .foregroundColor(.orange)

            Text(message)
                .font(.caption)
                .foregroundColor(.orange)

            Spacer()
        }
        .padding(AppConfiguration.UI.smallPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(Color.orange.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Preview

#if DEBUG
    #Preview("Jump Block Configuration") {
        struct PreviewWrapper: View {
            @State private var config = JumpBlockConfiguration(
                blockType: .triple,
                jump1: "Toe Touch",
                jump2: "Pike Jump",
                jump3: "Toe Touch"
            )

            var body: some View {
                ScrollView {
                    JumpBlockConfigurationView(configuration: $config)
                        .padding()
                }
            }
        }

        return PreviewWrapper()
    }

    #Preview("No Variety Warning") {
        struct PreviewWrapper: View {
            @State private var config = JumpBlockConfiguration(
                blockType: .triple,
                jump1: "Toe Touch",
                jump2: "Toe Touch",
                jump3: "Toe Touch"
            )

            var body: some View {
                ScrollView {
                    JumpBlockConfigurationView(configuration: $config)
                        .padding()
                }
            }
        }

        return PreviewWrapper()
    }
#endif
