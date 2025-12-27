//
//  NotificationExtensions.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Notification Extensions

extension Notification.Name {
    static let athleteDataChanged = Notification.Name("athleteDataChanged")
    static let teamDataChanged = Notification.Name("teamDataChanged")
    static let routineDataChanged = Notification.Name("routineDataChanged")
    static let skillDataChanged = Notification.Name("skillDataChanged")
    static let stuntGroupDataChanged = Notification.Name("stuntGroupDataChanged")
    static let skillAssignmentChanged = Notification.Name("skillAssignmentChanged")
    static let practiceSessionDataChanged = Notification.Name("practiceSessionDataChanged")
}
