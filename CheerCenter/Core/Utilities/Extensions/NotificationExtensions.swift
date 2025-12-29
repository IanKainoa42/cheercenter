//
//  NotificationExtensions.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Notification Extensions

extension Notification.Name {
    public static let athleteDataChanged = Notification.Name("athleteDataChanged")
    public static let teamDataChanged = Notification.Name("teamDataChanged")
    public static let routineDataChanged = Notification.Name("routineDataChanged")
    public static let skillDataChanged = Notification.Name("skillDataChanged")
    public static let stuntGroupDataChanged = Notification.Name("stuntGroupDataChanged")
    public static let skillAssignmentChanged = Notification.Name("skillAssignmentChanged")
    public static let practiceSessionDataChanged = Notification.Name("practiceSessionDataChanged")
}
