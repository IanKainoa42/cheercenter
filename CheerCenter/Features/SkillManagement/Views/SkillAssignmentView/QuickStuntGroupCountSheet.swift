//
//  QuickStuntGroupCountSheet.swift
//  CheerCenter
//
//  Created by Codex on 3/12/26.
//

import SwiftUI

struct QuickStuntGroupCountSheet: View {
    let skillName: String
    let maximumCount: Int
    let onApply: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedCount: Int
    private let initialCount: Int

    init(
        skillName: String,
        currentCount: Int,
        maximumCount: Int,
        onApply: @escaping (Int) -> Void
    ) {
        self.skillName = skillName
        self.maximumCount = maximumCount
        self.onApply = onApply
        let safeCount = min(currentCount, maximumCount)
        self.initialCount = safeCount
        _selectedCount = State(initialValue: safeCount)
    }

    private var hasChanges: Bool {
        selectedCount != initialCount
    }

    var body: some View {
        NavigationStack {
            Form {
                SwiftUI.Section {
                    Stepper(value: $selectedCount, in: 0...maximumCount) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(selectedCount) full group\(selectedCount == 1 ? "" : "s")")
                                .font(.headline)
                            Text("\(selectedCount * 4) athletes assumed")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("Groups Throwing \(skillName)")
                } footer: {
                    Text("CheerCenter will create generic athletes as needed so you can fill in real names later.")
                }

                SwiftUI.Section {
                    Label("Max based on team size: \(maximumCount) groups", systemImage: "person.3.sequence.fill")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Set Group Count")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        onApply(selectedCount)
                    }
                    .fontWeight(.bold)
                    .disabled(!hasChanges)
                }
            }
            .interactiveDismissDisabled()
        }
    }
}
