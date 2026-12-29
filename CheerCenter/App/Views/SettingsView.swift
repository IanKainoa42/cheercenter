//
//  SettingsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

/// Simple app settings for quick configuration tweaks.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @AppStorage("OnboardingResetPending") private var onboardingResetPending = false
    @AppStorage("OnboardingPresenting") private var onboardingPresenting = false
    @State private var showGlossary = false

#if DEBUG
    @AppStorage("ShowDebugOptions") private var showDebugOptions = false
    private var isDebugMenuEnabled: Bool {
        AppConfiguration.Debug.isDebugMenuEnabled
    }
#endif
#if DEBUG
    private var isDebugModeAvailable: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != nil || showDebugOptions
    }
#else
    private var isDebugModeAvailable: Bool {
        false
    }
#endif

    var body: some View {
        SwiftUI.Form {
            SwiftUI.Section {
                Toggle("Show onboarding now", isOn: $onboardingResetPending)
                    .disabled(onboardingPresenting)
                    .accessibilityHint("Resets onboarding flow on next app launch")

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

            SwiftUI.Section {
                Button {
                    showGlossary = true
                } label: {
                    BrandIconLabel(title: "Score Abbreviation Glossary", icon: .scoresheet)
                }
            } header: {
                Text("Help & Reference")
            }

            #if DEBUG
                if isDebugMenuEnabled {
                    SwiftUI.Section {
                        NavigationLink {
                            BrandIconCatalogView()
                        } label: {
                            Label {
                                Text("Brand icon catalog")
                            } icon: {
                                BrandIconView(icon: .document, size: 18)
                            }
                        }

                        Button("Seed Data") {
                            Task {
                                do {
                                    let seeder = SeedingService(context: viewContext)
                                    _ = try await seeder.performSeeding()
                                    AppLogger.ui("Seeding completed successfully", level: .info)
                                } catch {
                                    AppLogger.error(
                                        "Seeding failed: \(error.localizedDescription)",
                                        category: .ui)
                                }
                            }
                        }
                    } header: {
                        Text("Debug")
                    }
                }
            #endif
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    dismiss()
                }
                .fontWeight(.bold)
            }
        }
        .sheet(isPresented: $showGlossary) {
            GlossaryView()
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
