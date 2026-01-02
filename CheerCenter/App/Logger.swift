//
//  Logger.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import Foundation
import os.log

/// Centralized logging utility for CheerCenter
/// Provides structured logging with different levels and categories
public struct AppLogger {

    // MARK: - Log Levels

    public enum Level: String, CaseIterable, Comparable {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
        case critical = "CRITICAL"

        private var severity: Int {
            switch self {
            case .debug: return 0
            case .info: return 1
            case .warning: return 2
            case .error: return 3
            case .critical: return 4
            }
        }

        public static func < (lhs: Level, rhs: Level) -> Bool {
            return lhs.severity < rhs.severity
        }

        var osLogType: OSLogType {
            switch self {
            case .debug:
                return .debug
            case .info:
                return .info
            case .warning:
                return .default
            case .error:
                return .error
            case .critical:
                return .fault
            }
        }
    }

    // MARK: - Log Categories

    public enum Category: String, CaseIterable {
        case coreData = "CoreData"
        case network = "Network"
        case ui = "UI"
        case business = "Business"
        case analytics = "Analytics"
        case scoring = "Scoring"
        case test = "Test"
        case performance = "Performance"
        case general = "General"
        case lifecycle = "Lifecycle"

        var subsystem: String {
            return "com.cheercenter.\(rawValue.lowercased())"
        }
    }

    // MARK: - Configuration

    /// Determines if logging is enabled.
    /// In production, this allows critical info/errors to be logged if minimumLevel allows.
    private static var isEnabled: Bool = {
        #if DEBUG
            return true
        #else
            // In production, we enable logging but filter by level
            return true
        #endif
    }()

    /// Sets the minimum log level.
    /// - DEBUG: All levels (.debug and up)
    /// - RELEASE: Only .warning, .error, .critical.
    ///   This ensures DEBUG/INFO logs (which might contain PII or high volume data) are never shipped.
    private static var minimumLevel: Level = {
        #if DEBUG
            return .debug
        #else
            return .warning
        #endif
    }()

    // MARK: - Logging Methods

    /// Log a debug message
    public static func debug(
        _ message: String, category: Category = .general, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        log(
            level: .debug, message: message, category: category, file: file, function: function,
            line: line)
    }

    /// Log an info message
    public static func info(
        _ message: String, category: Category = .general, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        log(
            level: .info, message: message, category: category, file: file, function: function,
            line: line)
    }

    /// Log a warning message
    public static func warning(
        _ message: String, category: Category = .general, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        log(
            level: .warning, message: message, category: category, file: file, function: function,
            line: line)
    }

    /// Log an error message
    public static func error(
        _ message: String, category: Category = .general, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        log(
            level: .error, message: message, category: category, file: file, function: function,
            line: line)
    }

    /// Log a critical message
    public static func critical(
        _ message: String, category: Category = .general, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        log(
            level: .critical, message: message, category: category, file: file, function: function,
            line: line)
    }

    /// Log an error with additional context
    public static func error(
        _ error: Error, context: String? = nil, category: Category = .general, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        if let context = context {
            log(
                level: .error, message: "\(context): \(error.localizedDescription)",
                category: category, file: file, function: function, line: line)
        } else {
            log(
                level: .error, message: error.localizedDescription, category: category, file: file,
                function: function, line: line)
        }
    }

    // MARK: - Private Implementation

    private static func log(
        level: Level, message: String, category: Category, file: String, function: String, line: Int
    ) {
        // Correctly compare levels using Comparable implementation
        guard isEnabled && level >= minimumLevel else { return }

        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let timestamp = DateFormatter.logTimestamp.string(from: Date())
        let formattedMessage =
            "[\(timestamp)] [\(level.rawValue)] [\(category.rawValue)] \(fileName):\(line) \(function) - \(message)"

        // Use OSLog for structured logging
        let osLog = OSLog(subsystem: category.subsystem, category: category.rawValue)

        // PII SAFETY ENFORCEMENT:
        // 1. In DEBUG builds, use %{public}@ to see full logs for development.
        // 2. In RELEASE builds, use %{private}@. This marks the entire message string as private.
        //    The OS will redact this content in standard logs (showing <private>).
        //    Additionally, 'minimumLevel' is set to .warning in Release, so .debug/.info logs are dropped entirely.
        //
        // WARNING: Do not change this to public in Release. Do not log PII (Names, Emails, IDs) in .warning/.error levels.

        #if DEBUG
            os_log("%{public}@", log: osLog, type: level.osLogType, formattedMessage)
        #else
            // In Release, force private logging to prevent PII leakage.
            os_log("%{private}@", log: osLog, type: level.osLogType, formattedMessage)
        #endif
    }
}

// MARK: - Extensions

extension DateFormatter {
    static let logTimestamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
}

// MARK: - Convenience Extensions

extension AppLogger {
    /// Log Core Data operations
    public static func coreData(
        _ message: String, level: Level = .info, file: String = #file, function: String = #function,
        line: Int = #line
    ) {
        switch level {
        case .debug: debug(message, category: .coreData, file: file, function: function, line: line)
        case .info: info(message, category: .coreData, file: file, function: function, line: line)
        case .warning:
            warning(message, category: .coreData, file: file, function: function, line: line)
        case .error: error(message, category: .coreData, file: file, function: function, line: line)
        case .critical:
            critical(message, category: .coreData, file: file, function: function, line: line)
        }
    }

    /// Log UI events
    public static func ui(
        _ message: String, level: Level = .info, file: String = #file, function: String = #function,
        line: Int = #line
    ) {
        switch level {
        case .debug: debug(message, category: .ui, file: file, function: function, line: line)
        case .info: info(message, category: .ui, file: file, function: function, line: line)
        case .warning: warning(message, category: .ui, file: file, function: function, line: line)
        case .error: error(message, category: .ui, file: file, function: function, line: line)
        case .critical: critical(message, category: .ui, file: file, function: function, line: line)
        }
    }

    /// Log business logic events
    public static func business(
        _ message: String, level: Level = .info, file: String = #file, function: String = #function,
        line: Int = #line
    ) {
        switch level {
        case .debug: debug(message, category: .business, file: file, function: function, line: line)
        case .info: info(message, category: .business, file: file, function: function, line: line)
        case .warning:
            warning(message, category: .business, file: file, function: function, line: line)
        case .error: error(message, category: .business, file: file, function: function, line: line)
        case .critical:
            critical(message, category: .business, file: file, function: function, line: line)
        }
    }

    /// Log scoring events
    public static func scoring(
        _ message: String, level: Level = .info, file: String = #file, function: String = #function,
        line: Int = #line
    ) {
        switch level {
        case .debug: debug(message, category: .scoring, file: file, function: function, line: line)
        case .info: info(message, category: .scoring, file: file, function: function, line: line)
        case .warning:
            warning(message, category: .scoring, file: file, function: function, line: line)
        case .error: error(message, category: .scoring, file: file, function: function, line: line)
        case .critical:
            critical(message, category: .scoring, file: file, function: function, line: line)
        }
    }

    /// Log test-related events
    public static func test(
        _ message: String, level: Level = .info, file: String = #file, function: String = #function,
        line: Int = #line
    ) {
        switch level {
        case .debug: debug(message, category: .test, file: file, function: function, line: line)
        case .info: info(message, category: .test, file: file, function: function, line: line)
        case .warning: warning(message, category: .test, file: file, function: function, line: line)
        case .error: error(message, category: .test, file: file, function: function, line: line)
        case .critical:
            critical(message, category: .test, file: file, function: function, line: line)
        }
    }

    /// Log performance measurements
    public static func performance(
        _ message: String, level: Level = .debug, file: String = #file,
        function: String = #function, line: Int = #line
    ) {
        switch level {
        case .debug:
            debug(message, category: .performance, file: file, function: function, line: line)
        case .info:
            info(message, category: .performance, file: file, function: function, line: line)
        case .warning:
            warning(message, category: .performance, file: file, function: function, line: line)
        case .error:
            error(message, category: .performance, file: file, function: function, line: line)
        case .critical:
            critical(message, category: .performance, file: file, function: function, line: line)
        }
    }

    /// Log lifecycle events
    public static func lifecycle(
        _ message: String, level: Level = .info, file: String = #file, function: String = #function,
        line: Int = #line
    ) {
        switch level {
        case .debug:
            debug(message, category: .lifecycle, file: file, function: function, line: line)
        case .info: info(message, category: .lifecycle, file: file, function: function, line: line)
        case .warning:
            warning(message, category: .lifecycle, file: file, function: function, line: line)
        case .error:
            error(message, category: .lifecycle, file: file, function: function, line: line)
        case .critical:
            critical(message, category: .lifecycle, file: file, function: function, line: line)
        }
    }
}
