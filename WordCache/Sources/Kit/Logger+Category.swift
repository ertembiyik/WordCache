import Foundation
import OSLog

extension Logger {

    private static let subsystem = ProcessInfo.processInfo.processName

    static let `default` = Logger(subsystem: Self.subsystem, category: "default")
    
}
