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
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
