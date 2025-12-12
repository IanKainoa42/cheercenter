//
//  YodeckService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/9/25.
//

import Foundation

enum YodeckError: Error, LocalizedError {
    case invalidURL
    case networkError(Error)
    case invalidResponse
    case unauthorized
    case serverError(Int)
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL constructed."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid response from server."
        case .unauthorized:
            return "Unauthorized. Please check your API key."
        case .serverError(let code):
            return "Server returned error code: \(code)"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        }
    }
}

actor YodeckService {
    private let baseURL = "https://app.yodeck.com/api/v2"
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - API Calls

    /// Validates an API Key by attempting to fetch basic account info or screens
    func validateApiKey(_ apiKey: String) async throws -> Bool {
        // We'll try to fetch screens with limit 1 as a validation check
        let endpoint = "/screens/?limit=1"
        let request = try createRequest(endpoint: endpoint, method: "GET", apiKey: apiKey)

        let (_, response) = try await session.data(for: request)

        if let httpResponse = response as? HTTPURLResponse {
            return httpResponse.statusCode == 200
        }
        return false
    }

    /// Fetches all available screens
    func fetchScreens(apiKey: String) async throws -> [YodeckScreen] {
        let endpoint = "/screens/"
        let request = try createRequest(endpoint: endpoint, method: "GET", apiKey: apiKey)

        let (data, response) = try await session.data(for: request)

        try validateResponse(response)

        do {
            // Check if the API returns a list directly or nested in 'data'
            // Based on common REST patterns, specialized handling might be needed.
            // Assuming simplified list for this implementation based on typical JSON responses.
            // If Yodeck returns pagination wrapper, we decoders accordingly.

            // Note: Adjusting decoding strategy based on inspected or documentation response format.
            // For now, attempting to decode a list or a wrapped list.

            let decoder = JSONDecoder()
            // Try decoding as list
            if let screens = try? decoder.decode([YodeckScreen].self, from: data) {
                return screens
            }
            // Try decoding as wrapped response
            let wrapper = try decoder.decode(YodeckScreenListResponse.self, from: data)
            return wrapper.data
        } catch {
            throw YodeckError.decodingError(error)
        }
    }

    /// Updates a text widget content
    func updateWidget(id: String, content: String, apiKey: String) async throws {
        let endpoint = "/widgets/\(id)/"
        var request = try createRequest(endpoint: endpoint, method: "PUT", apiKey: apiKey)

        let body: [String: Any] = [
            "content": content
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response) = try await session.data(for: request)
        try validateResponse(response)
    }

    // MARK: - Helpers

    private func createRequest(endpoint: String, method: String, apiKey: String) throws
        -> URLRequest
    {
        guard let url = URL(string: baseURL + endpoint) else {
            throw YodeckError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method

        // Yodeck uses "Token <label>:<token>" format.
        // We sanitize the input in case the user pasted the full header value "Token label:token"
        // or included extra whitespace.
        var formattedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        // Remove "Token " prefix if present (case insensitive check)
        if formattedKey.lowercased().hasPrefix("token ") {
            formattedKey = String(formattedKey.dropFirst(6)).trimmingCharacters(
                in: .whitespacesAndNewlines)
        }

        request.addValue("Token \(formattedKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("application/json", forHTTPHeaderField: "Accept")

        return request
    }

    private func validateResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw YodeckError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            return
        case 401, 403:
            throw YodeckError.unauthorized
        default:
            throw YodeckError.serverError(httpResponse.statusCode)
        }
    }
}
extension String {
    func trimmingCharacters(in set: CharacterSet) -> String {
        return (self as NSString).trimmingCharacters(in: set)
    }
}
