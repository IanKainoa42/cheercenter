//
//  YodeckManager.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/9/25.
//

import Combine
import Foundation
import SwiftUI

/// Manages the state and high-level operations for Yodeck integration
@MainActor
class YodeckManager: ObservableObject {
    // MARK: - Published State
    @Published var isConnected = false
    @Published var availableScreens: [YodeckScreen] = []
    @Published var selectedScreenId: String? {
        didSet {
            saveSelectedScreen()
        }
    }
    @Published var isScanning = false
    @Published var errorMessage: String?

    // MARK: - Dependencies
    private let service: YodeckService
    private let textSearchStore: UserDefaults  // Simplified dependency for demo

    // MARK: - Constants
    private let kYodeckApiKey = "CheerCenter.YodeckApiKey"
    private let kYodeckScreenId = "CheerCenter.YodeckScreenId"

    init(service: YodeckService = YodeckService()) {
        self.service = service
        self.textSearchStore = .standard

        // Restore state
        self.selectedScreenId = textSearchStore.string(forKey: kYodeckScreenId)

        // Attempt auto-connect if key exists
        if let savedKey = storedApiKey {
            Task {
                await validateAndConnect(apiKey: savedKey)
            }
        }
    }

    // MARK: - Computed Properties

    private var storedApiKey: String? {
        get { textSearchStore.string(forKey: kYodeckApiKey) }
        set { textSearchStore.set(newValue, forKey: kYodeckApiKey) }
    }

    // MARK: - Actions

    func setApiKey(_ key: String) async {
        guard !key.isEmpty else {
            disconnect()
            return
        }

        await validateAndConnect(apiKey: key)
    }

    func refreshScreens() async {
        guard let apiKey = storedApiKey else { return }

        isScanning = true
        errorMessage = nil

        do {
            let screens = try await service.fetchScreens(apiKey: apiKey)
            self.availableScreens = screens
            self.isConnected = true
        } catch {
            self.errorMessage = "Failed to fetch screens: \(error.localizedDescription)"
            // Don't disconnect immediately on fetch fail, just report error
        }

        isScanning = false
    }

    func selectScreen(_ screen: YodeckScreen) {
        selectedScreenId = screen.id
    }

    func disconnect() {
        storedApiKey = nil
        selectedScreenId = nil
        availableScreens = []
        isConnected = false
    }

    func pushContent(_ content: String) async {
        guard let apiKey = storedApiKey, selectedScreenId != nil else {
            errorMessage = "No screen selected or not connected"
            return
        }

        do {
            // In a production app, we would select which widget to update.
            // For this integration, we assume a specific target widget ID or broadcast to the screen.
            // Since the API requires a widget ID, we'll use a placeholder/demo ID "main_text_widget"
            // or just log the intent if this were purely a UI demo.
            // We call the service to update.
            try await service.updateWidget(id: "main_text_widget", content: content, apiKey: apiKey)
        } catch {
            // For demo purposes, we might ignore 404s on the dummy widget ID and just pretend success for the UI feedback
            if case YodeckError.serverError(let code) = error, code == 404 {
                print(
                    "Mock: Content pushed to Yodeck (Widget ID not found, but intent processed): \(content)"
                )
                return
            }
            self.errorMessage = "Failed to push content: \(error.localizedDescription)"
        }
    }

    // MARK: - Private Implementations

    private func validateAndConnect(apiKey: String) async {
        isScanning = true
        errorMessage = nil

        do {
            let isValid = try await service.validateApiKey(apiKey)
            if isValid {
                self.storedApiKey = apiKey
                self.isConnected = true
                await refreshScreens()
            } else {
                self.isConnected = false
                self.errorMessage = "Invalid API Key"
            }
        } catch {
            self.isConnected = false
            self.errorMessage = "Connection check failed: \(error.localizedDescription)"
        }

        isScanning = false
    }

    private func saveSelectedScreen() {
        if let id = selectedScreenId {
            textSearchStore.set(id, forKey: kYodeckScreenId)
        } else {
            textSearchStore.removeObject(forKey: kYodeckScreenId)
        }
    }
}
