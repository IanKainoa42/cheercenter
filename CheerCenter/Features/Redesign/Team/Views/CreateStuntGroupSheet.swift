import SwiftUI

struct CreateStuntGroupSheet: View {
    let athletes: [Athlete]
    let onCreate: (String, Athlete?, Athlete?, Athlete?, Athlete?, Athlete?) -> Void
    let onCancel: () -> Void

    @State private var groupName = ""
    @State private var flyer: Athlete?
    @State private var mainBase: Athlete?
    @State private var sideBase: Athlete?
    @State private var frontSpot: Athlete?
    @State private var spotter: Athlete?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
                .background(RedesignColors.textTertiary)
            ScrollView {
                VStack(spacing: 0) {
                    nameField
                    Divider()
                        .background(RedesignColors.textTertiary)
                        .padding(.leading, 16)
                    positionsSection
                }
            }
            Divider()
                .background(RedesignColors.textTertiary)
            createButton
        }
        .background(RedesignColors.cardBackground)
        .interactiveDismissDisabled(!groupName.isEmpty || flyer != nil || mainBase != nil || sideBase != nil || frontSpot != nil || spotter != nil)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button("Cancel") {
                onCancel()
            }
            .foregroundColor(RedesignColors.stunts)

            Spacer()

            Text("New Stunt Group")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(RedesignColors.textPrimary)

            Spacer()

            // Balance the Cancel button
            Text("Cancel")
                .foregroundColor(.clear)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Name Field

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Group Name")
                .overlineStyle()
                .foregroundColor(RedesignColors.textSecondary)
                .kerning(0.5)
                .padding(.horizontal, 16)
                .padding(.top, 20)

            TextField("e.g. Group 1", text: $groupName)
                .font(.system(size: 16))
                .foregroundColor(RedesignColors.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(RedesignColors.background)
                .autocorrectionDisabled()
        }
        .padding(.bottom, 20)
    }

    // MARK: - Positions Section

    private var positionsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Positions")
                .overlineStyle()
                .foregroundColor(RedesignColors.textSecondary)
                .kerning(0.5)
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 8)

            VStack(spacing: 0) {
                positionPicker(label: "Flyer", selection: $flyer)
                Divider().background(RedesignColors.textTertiary).padding(.leading, 16)
                positionPicker(label: "Main Base", selection: $mainBase)
                Divider().background(RedesignColors.textTertiary).padding(.leading, 16)
                positionPicker(label: "Side Base", selection: $sideBase)
                Divider().background(RedesignColors.textTertiary).padding(.leading, 16)
                positionPicker(label: "Front Spot", selection: $frontSpot)
                Divider().background(RedesignColors.textTertiary).padding(.leading, 16)
                positionPicker(label: "Spotter", selection: $spotter)
            }
            .padding(.bottom, 8)
        }
    }

    // MARK: - Create Button

    private var createButton: some View {
        Button {
            onCreate(groupName, flyer, mainBase, sideBase, frontSpot, spotter)
        } label: {
            Text("Create Group")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(RedesignColors.stunts)
                .cornerRadius(12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    // MARK: - Position Picker

    private func positionPicker(label: String, selection: Binding<Athlete?>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 16))
                .foregroundColor(RedesignColors.textSecondary)
            Spacer()
            Menu {
                Button("None") { selection.wrappedValue = nil }
                ForEach(athletes) { athlete in
                    Button(athlete.displayName) { selection.wrappedValue = athlete }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(selection.wrappedValue?.displayName ?? "None")
                        .font(.system(size: 16))
                        .foregroundColor(
                            selection.wrappedValue != nil
                                ? RedesignColors.textPrimary
                                : RedesignColors.textTertiary
                        )
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11))
                        .foregroundColor(RedesignColors.textTertiary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
