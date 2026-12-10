import Foundation
import MessageUI
import OSLog
import UIKit

/// The feedback email: the app and device it comes from in the body, and this launch's log attached. Nothing is sent
/// until the person presses Send in the system's mail sheet.
enum FeedbackMail {

    static let address = "spotmap@ertembiyik.com"

    private static let subject = "WordCache Feedback"

    private nonisolated static let subsystem = "com.ertembiyik.WordCache"

    static var canCompose: Bool {
        MFMailComposeViewController.canSendMail()
    }

    static var body: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        let device = UIDevice.current
        let utc = Date.now.formatted(
            .iso8601.year().month().day().dateSeparator(.dash).time(includingFractionalSeconds: false)
        )
        let lines = [
            "---",
            "Version: WordCache \(version) (\(build))",
            "System: \(device.systemName) \(device.systemVersion) on \(Self.modelIdentifier())",
            "UTC Time: \(utc)",
            "Language/Region: \(Locale.current.identifier) - \(Locale.preferredLanguages.first ?? "?")",
            "Timezone: \(TimeZone.current.identifier)",
            "---",
        ]
        return "\n\n\n" + lines.joined(separator: "\n")
    }

    /// For a device with no account in Mail: another mail app may take it, without the log.
    static var mailtoURL: URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = Self.address
        components.queryItems = [
            URLQueryItem(name: "subject", value: Self.subject),
            URLQueryItem(name: "body", value: Self.body),
        ]
        return components.url
    }

    static func composer(log: Data) -> MFMailComposeViewController {
        let mail = MFMailComposeViewController()
        mail.setToRecipients([Self.address])
        mail.setSubject(Self.subject)
        mail.setMessageBody(Self.body, isHTML: false)
        mail.addAttachmentData(log, mimeType: "text/plain", fileName: "WordCacheLog.txt")
        return mail
    }

    /// What the app has logged since it was launched.
    @concurrent
    nonisolated static func runLog() async -> Data {
        let launch = Self.launchDate()
        var lines = ["WordCache log since launch at \(launch?.formatted(.iso8601) ?? "an unknown time")"]
        do {
            let store = try OSLogStore(scope: .currentProcessIdentifier)
            let entries = try store.getEntries(
                at: launch.map { store.position(date: $0) } ?? store.position(timeIntervalSinceLatestBoot: 0),
                matching: NSPredicate(format: "subsystem == %@", Self.subsystem),
            )
            lines += entries.compactMap { $0 as? OSLogEntryLog }.map { entry in
                "\(entry.date.formatted(.iso8601)) [\(entry.category)] \(entry.composedMessage)"
            }
            if lines.count == 1 {
                lines.append("Nothing logged.")
            }
        } catch {
            lines.append("The log couldn't be read: \(error.localizedDescription)")
        }
        return Data(lines.joined(separator: "\n").utf8)
    }

    private static func modelIdentifier() -> String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }

        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    private nonisolated static func launchDate() -> Date? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&name, u_int(name.count), &info, &size, nil, 0) == 0 else {
            return nil
        }

        let start = info.kp_proc.p_un.__p_starttime
        return Date(timeIntervalSince1970: TimeInterval(start.tv_sec) + TimeInterval(start.tv_usec) / 1_000_000)
    }

}
