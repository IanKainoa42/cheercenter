//
//  YodeckSettingsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/9/25.
//

import SwiftUI

struct YodeckSettingsView: View {
    @EnvironmentObject var yodeckManager: YodeckManager
    @Environment(\.dismiss) var dismiss
    @State private var apiKeyInput: String = ""
    @State private var isEditingKey = false

    var body: some View {
        NavigationStack {
            Form(content: {
                SwiftUI.Section("Authentication") {
                    if yodeckManager.isConnected && !isEditingKey {
                        HStack {
                            Text("Status")
                            Spacer()
                            Label("Connected", systemImage: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        }
                        Button("Change API Key") {
                            isEditingKey = true
                            apiKeyInput = ""  // Clear for security or keep hidden
                        }
                    } else {
                        SecureField("Yodeck API Key", text: $apiKeyInput)
                        Button("Connect") {
                            Task {
                                await yodeckManager.setApiKey(apiKeyInput)
                                if yodeckManager.isConnected {
                                    isEditingKey = false
                                }
                            }
                        }
                        .disabled(apiKeyInput.isEmpty)

                        if let error = yodeckManager.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }

                if yodeckManager.isConnected {
                    SwiftUI.Section("Select Screen") {
                        if yodeckManager.isScanning {
                            ProgressView("Scanning for screens...")
                        } else if yodeckManager.availableScreens.isEmpty {
                            Text("No screens found")
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(yodeckManager.availableScreens) { screen in
                                Button(action: {
                                    yodeckManager.selectScreen(screen)
                                }) {
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(screen.name)
                                                .font(.headline)
                                            Text(screen.status.rawValue.capitalized)
                                                .font(.caption)
                                                .foregroundColor(statusColor(for: screen.status))
                                        }
                                        Spacer()
                                        if yodeckManager.selectedScreenId == screen.id {
                                            Image(systemName: "checkmark")
                                                .foregroundColor(.blue)
                                        }
                                    }
                                }
                                .foregroundStyle(.primary)
                            }
                        }

                        Button("Refresh Screens") {
                            Task {
                                await yodeckManager.refreshScreens()
                            }
                        }
                    }

                    SwiftUI.Section {
                        Button("Disconnect", role: .destructive) {
                            yodeckManager.disconnect()
                            isEditingKey = false
                            apiKeyInput = ""
                        }
                    }
                }

                SwiftUI.Section(
                    footer: Text(
                        "Yodeck integration requires an API key from your Yodeck account. Digital signage features will update the selected screen."
                    )
                ) {
                    EmptyView()
                }
            })
            .navigationTitle("Digital Signage")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func statusColor(for status: YodeckScreen.ScreenStatus) -> Color {
        switch status {
        case .online: return .green
        case .offline: return .red
        case .downloading: return .orange
        case .unknown: return .gray
        }
    }
}

#Preview {
    YodeckSettingsView()
        .environmentObject(YodeckManager())
}
