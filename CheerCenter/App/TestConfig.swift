//
//  TestConfig.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/29/25.
//

import Foundation

/// Global configuration for test mode detection
/// This flag is true when the app is running under XCTest
public struct TestConfig {
    public static let isRunningTests: Bool = {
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
    
    /// Convenience alias for backward compatibility
    public static var kIsRunningTests: Bool {
        isRunningTests
    }
    
    /// Helper to log test mode status (useful for debugging)
    public static func logTestModeStatus() {
        if kIsRunningTests {
            Logger.test("Running in TEST mode - UI and FetchRequests are disabled")
        } else {
            Logger.test("Running in PRODUCTION mode - Full UI enabled")
        }
    }
}
