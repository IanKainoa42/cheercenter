import SwiftUI

struct TeamFormFields: View {
    @Binding var name: String
    @Binding var selectedLevel: Int
    let availableLevels: [Int]
    let focusBinding: FocusState<Bool>.Binding
    var onSubmit: (() -> Void)? = nil

    var body: some View {
        Section("Team Information") {
            TextField("Team Name", text: $name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused(focusBinding)
                .submitLabel(.done)
                .onSubmit {
                    onSubmit?()
                }
                .accessibilityLabel("Team Name")

            Picker("Team Level", selection: $selectedLevel) {
                ForEach(availableLevels, id: \.self) { level in
                    Text("Level \(level)")
                        .tag(level)
                }
            }
            .pickerStyle(.segmented)
        }
    }
}

#Preview {
    struct PreviewContainer: View {
        @State private var name = ""
        @State private var level = 1
        @FocusState private var isFocused: Bool

        var body: some View {
            Form {
                TeamFormFields(
                    name: $name,
                    selectedLevel: $level,
                    availableLevels: Array(1...7),
                    focusBinding: $isFocused
                )
            }
            .onAppear { isFocused = true }
        }
    }

    return PreviewContainer()
}
