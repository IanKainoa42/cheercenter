//
//  TestConfig.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/29/25.
//

import Foundation

/// Global configuration for test mode detection
/// This flag is true when the app is running under XCTest
public let kIsRunningTests: Bool = {
    // Check for XCTest environment variable (most reliable method)
    if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
        return true
    }
    
    // Fallback: Check if XCTestCase class exists
    if NSClassFromString("XCTestCase") != nil {
        return true
    }
    
    return false
}()

/// Helper to print test mode status (useful for debugging)
public func logTestModeStatus() {
    if kIsRunningTests {
        print("🧪 Running in TEST mode - UI and FetchRequests are disabled")
    } else {
        print("🚀 Running in PRODUCTION mode - Full UI enabled")
    }
}
