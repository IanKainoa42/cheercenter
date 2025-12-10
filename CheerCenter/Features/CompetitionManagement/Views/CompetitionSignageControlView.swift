//
//  CompetitionSignageControlView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/9/25.
//

import SwiftUI

struct CompetitionSignageControlView: View {
    let competition: Competition
    @EnvironmentObject var yodeckManager: YodeckManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List {
                SwiftUI.Section(header: Text("Status")) {
                    if yodeckManager.isConnected {
                        HStack {
                            Label("Connected", systemImage: "tv.fill")
                                .foregroundColor(.green)
                            Spacer()
                            Text(
                                yodeckManager.availableScreens.first {
                                    $0.id == yodeckManager.selectedScreenId
                                }?.name ?? "Unknown Screen"
                            )
                            .foregroundColor(.secondary)
                        }
                    } else {
                        HStack {
                            Label("Not Connected", systemImage: "tv.slash.fill")
                                .foregroundColor(.red)
                            Spacer()
                            NavigationLink("Connect in Settings", destination: YodeckSettingsView())
                        }
                    }
                }

                SwiftUI.Section(header: Text("Push Content")) {
                    Button(action: {
                        Task { await pushWelcomeMessage() }
                    }) {
                        Label("Show Welcome Message", systemImage: "hand.wave.fill")
                    }
                    .disabled(!yodeckManager.isConnected)

                    Button(action: {
                        Task { await pushSchedule() }
                    }) {
                        Label("Show Schedule", systemImage: "calendar")
                    }
                    .disabled(!yodeckManager.isConnected)

                    Button(action: {
                        Task { await pushResults() }
                    }) {
                        Label("Show Results", systemImage: "list.number")
                    }
                    .disabled(!yodeckManager.isConnected)
                }

                SwiftUI.Section(header: Text("Custom Message")) {
                    TextField("Enter message", text: .constant(""))  // Placeholder for custom message state
                        .disabled(true)  // Not implemented yet
                    Button("Push Custom Message") {
                        // Task { await yodeckManager.pushContent(customMessage) }
                    }
                    .disabled(true)
                }
            }
            .navigationTitle("Signage Control")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func pushWelcomeMessage() async {
        let message = "Welcome to \(competition.name ?? "the Competition")!"
        await yodeckManager.pushContent(message)
    }

    private func pushSchedule() async {
        // Format schedule from competition
        let date = competition.date?.formatted(date: .long, time: .omitted) ?? "Today"
        let message = "Schedule for \(date): Doors open at 8:00 AM."
        await yodeckManager.pushContent(message)
    }

    private func pushResults() async {
        let placement = competition.placement
        let message = "Current Standing: \(placement > 0 ? "\(placement)th Place" : "In Progress")"
        await yodeckManager.pushContent(message)
    }
}
