import SwiftUI

// MARK: - Run Thru Type Selection View

struct RunThruTypeSelectionView: View {
    @Binding var runThruType: RunThruType
    let availableSections: [String]
    @Binding var selectedSections: Set<String>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Session Type")
                .font(.title2)
                .fontWeight(.semibold)

            Picker("Session Type", selection: $runThruType) {
                ForEach(RunThruType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type as RunThruType)
                }
            }
            .pickerStyle(.segmented)

            if runThruType == .sectionsSelect {
                SectionSelectionView(
                    availableSections: availableSections,
                    selectedSections: $selectedSections
                )
            }
        }
        .padding(AppConfiguration.UI.largePadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

// MARK: - Section Selection View

struct SectionSelectionView: View {
    let availableSections: [String]
    @Binding var selectedSections: Set<String>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Select Sections")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if availableSections.isEmpty {
                CompactEmptyStateView(message: "No sections in this routine yet.", style: .plain)
            } else {
                let columns = [GridItem(.flexible()), GridItem(.flexible())]
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(availableSections, id: \.self) { section in
                        Button(action: {
                            if selectedSections.contains(section) {
                                selectedSections.remove(section)
                            } else {
                                selectedSections.insert(section)
                            }
                        }) {
                            HStack {
                                Text(section)
                                    .foregroundColor(.primary)
                                Spacer()
                                let isSelected = selectedSections.contains(section)
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(isSelected ? AppConfiguration.Colors.primary : .gray)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                            .padding(.vertical, 8)
                            .padding(.horizontal, 12)
                            .background(
                                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                                    .fill(Color(.secondarySystemBackground))
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(selectedSections.contains(section) ? [.isButton, .isSelected] : [.isButton])
                        .accessibilityLabel(section)
                        .accessibilityHint("Include or exclude this section from the practice session")
                    }
                }
            }
        }
    }
}
