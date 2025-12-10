//
//  YodeckModels.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/9/25.
//

import Foundation

/// Represents a screen/player in the Yodeck system
struct YodeckScreen: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let status: ScreenStatus

    enum ScreenStatus: String, Codable {
        case online
        case offline
        case downloading
        case unknown
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case status = "status"
    }
}

/// Represents a widget/content item that can be updated
struct YodeckWidget: Identifiable, Codable {
    let id: String
    let name: String
    let type: String
}

/// Response wrapper for list of screens
struct YodeckScreenListResponse: Codable {
    let data: [YodeckScreen]
}
