//
//  SettingsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

/// Simple app settings for quick configuration tweaks.
struct SettingsView: View {
    @AppStorage("OnboardingResetPending") private var onboardingResetPending = false
    @AppStorage("OnboardingPresenting") private var onboardingPresenting = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SwiftUI.Form {
            SwiftUI.Section {
                Toggle("Show onboarding now", isOn: $onboardingResetPending)
                    .disabled(onboardingPresenting)

                Text(
                    onboardingPresenting
                        ? "Finish onboarding to use this."
                        : "Turn this on to show the welcome screen immediately."
                )
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("Onboarding")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    dismiss()
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
