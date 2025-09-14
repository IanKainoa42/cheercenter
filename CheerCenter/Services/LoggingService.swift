import Foundation
import os.log

/// Centralized logging service for the CheerCenter app
class LoggingService {
    static let shared = LoggingService()
    
    private let logger = Logger(subsystem: "com.cheercenter.app", category: "general")
    private let coreDataLogger = Logger(subsystem: "com.cheercenter.app", category: "coredata")
    private let networkLogger = Logger(subsystem: "com.cheercenter.app", category: "network")
    private let uiLogger = Logger(subsystem: "com.cheercenter.app", category: "ui")
    private let errorLogger = Logger(subsystem: "com.cheercenter.app", category: "error")
    
    private init() {}
    
    // MARK: - General Logging
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        logger.info("\(fileName):\(line) \(function) - \(message)")
    }
    
    func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        logger.debug("\(fileName):\(line) \(function) - \(message)")
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        logger.warning("\(fileName):\(line) \(function) - \(message)")
    }
    
    func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        errorLogger.error("\(fileName):\(line) \(function) - \(message)")
    }
    
    // MARK: - Category-Specific Logging
    
    func coreDataInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        coreDataLogger.info("\(fileName):\(line) \(function) - \(message)")
    }
    
    func coreDataError(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let errorMessage = error != nil ? "\(message) - Error: \(error!.localizedDescription)" : message
        coreDataLogger.error("\(fileName):\(line) \(function) - \(errorMessage)")
    }
    
    func networkInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        networkLogger.info("\(fileName):\(line) \(function) - \(message)")
    }
    
    func networkError(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let errorMessage = error != nil ? "\(message) - Error: \(error!.localizedDescription)" : message
        networkLogger.error("\(fileName):\(line) \(function) - \(errorMessage)")
    }
    
    func uiInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        uiLogger.info("\(fileName):\(line) \(function) - \(message)")
    }
    
    func uiError(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let errorMessage = error != nil ? "\(message) - Error: \(error!.localizedDescription)" : message
        uiLogger.error("\(fileName):\(line) \(function) - \(errorMessage)")
    }
    
    // MARK: - Performance Logging
    
    func logPerformance<T>(_ operation: String, block: () throws -> T) rethrows -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = try block()
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        
        if timeElapsed > 1.0 {
            warning("Slow operation: \(operation) took \(String(format: "%.2f", timeElapsed)) seconds")
        } else {
            debug("Operation: \(operation) took \(String(format: "%.3f", timeElapsed)) seconds")
        }
        
        return result
    }
    
    func logAsyncPerformance<T>(_ operation: String, block: () async throws -> T) async rethrows -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = try await block()
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        
        if timeElapsed > 1.0 {
            warning("Slow async operation: \(operation) took \(String(format: "%.2f", timeElapsed)) seconds")
        } else {
            debug("Async operation: \(operation) took \(String(format: "%.3f", timeElapsed)) seconds")
        }
        
        return result
    }
    
    // MARK: - User Action Logging
    
    func logUserAction(_ action: String, details: [String: Any] = [:]) {
        let detailsString = details.isEmpty ? "" : " - Details: \(details)"
        info("User Action: \(action)\(detailsString)")
    }
    
    func logDataOperation(_ operation: String, entityType: String, success: Bool, details: [String: Any] = [:]) {
        let status = success ? "SUCCESS" : "FAILED"
        let detailsString = details.isEmpty ? "" : " - Details: \(details)"
        coreDataInfo("Data Operation: \(operation) \(entityType) - \(status)\(detailsString)")
    }
    
    // MARK: - Error Logging with Context
    
    func logError(_ error: Error, context: String, additionalInfo: [String: Any] = [:]) {
        let infoString = additionalInfo.isEmpty ? "" : " - Additional Info: \(additionalInfo)"
        self.error("Error in \(context): \(error.localizedDescription)\(infoString)")
    }
    
    func logValidationError(_ field: String, message: String, value: Any? = nil) {
        let valueString = value != nil ? " - Value: \(value!)" : ""
        warning("Validation Error - Field: \(field), Message: \(message)\(valueString)")
    }
}

/// Convenience logging functions for easy use throughout the app
func logInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggingService.shared.info(message, file: file, function: function, line: line)
}

func logDebug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggingService.shared.debug(message, file: file, function: function, line: line)
}

func logWarning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggingService.shared.warning(message, file: file, function: function, line: line)
}

func logError(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggingService.shared.error(message, file: file, function: function, line: line)
}

func logCoreDataInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggingService.shared.coreDataInfo(message, file: file, function: function, line: line)
}

func logCoreDataError(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
    LoggingService.shared.coreDataError(message, error: error, file: file, function: function, line: line)
}

func logUserAction(_ action: String, details: [String: Any] = [:]) {
    LoggingService.shared.logUserAction(action, details: details)
}

func logDataOperation(_ operation: String, entityType: String, success: Bool, details: [String: Any] = [:]) {
    LoggingService.shared.logDataOperation(operation, entityType: entityType, success: success, details: details)
}
