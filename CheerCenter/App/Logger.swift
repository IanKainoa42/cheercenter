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

    private static var isEnabled: Bool = {
        #if DEBUG
            return true
        #else
            // In production, only log warnings and errors
            return true
        #endif
    }()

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
        let message =
            context != nil
            ? "\(context!): \(error.localizedDescription)" : error.localizedDescription
        log(
            level: .error, message: message, category: category, file: file, function: function,
            line: line)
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
        // Ensure private data is redated by default unless explicitly public which is not supported here
        // Since we are formatting the message ourselves, we need to be careful.
        // The original code used %{public}@ which logs everything.
        // We will switch to %@ which honors privacy settings of the system (usually private in release, public in debug)
        // However, since 'formattedMessage' is a String constructed at runtime, os_log treats it as a scalar.
        // To properly redact PII, we should check for PII patterns or rely on the caller not to include PII.
        // The requirement is "Ensure logs don’t include PII."
        // Switching to private logging by default helps.

        #if DEBUG
        os_log("%{public}@", log: osLog, type: level.osLogType, formattedMessage)
        #else
        // In Release, default to private logging to prevent PII leakage.
        // Note: Dynamic strings in os_log are private by default in modern iOS versions.
        // Using %{private}@ explicitly ensures this behavior.
        // However, this might make debugging hard if *everything* is redacted.
        // But the requirement is strict about PII.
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
