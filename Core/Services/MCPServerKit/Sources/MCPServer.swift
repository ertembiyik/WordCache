public import Foundation
import LearningKit
import MCP
public import Observation
import OSLog
import SQLiteData

/// The Mac app's MCP server: while it is on and the app is open, AI apps on this Mac can reach the tools at
/// `http://127.0.0.1:<port>/mcp`. Off until the person turns it on; the choice is kept for the next launch.
@MainActor
@Observable
public final class MCPServer {

    public enum State: Equatable, Sendable {
        case stopped
        case starting
        case running(port: Int)
        /// None of the ports could be listened on.
        case failed
    }

    /// The first port tried; the next nine follow when another app has it.
    public static let defaultPort = 28_645

    @ObservationIgnored public var confirmPackAction: PackAction.Confirmation = { _ in false }

    private static let portAttempts = 10

    private static let enabledKey = "mcp.serverEnabled"

    public private(set) var state = State.stopped

    public private(set) var isEnabled: Bool

    @ObservationIgnored private let vocabulary: Vocabulary

    @ObservationIgnored private let database: any DatabaseReader

    @ObservationIgnored private let defaults: UserDefaults

    /// What is listening while `state` is `.running`.
    @ObservationIgnored private var running: (listener: LoopbackListener, router: SessionRouter)?

    /// The start under way; turning the server off or on again replaces it, and a replaced start is dropped.
    @ObservationIgnored private var starting: Task<Void, Never>?

    init(vocabulary: Vocabulary, database: any DatabaseReader, defaults: UserDefaults = .standard) {
        self.vocabulary = vocabulary
        self.database = database
        self.defaults = defaults
        self.isEnabled = defaults.bool(forKey: Self.enabledKey)
    }

    /// Where a client connects, while the server runs.
    public var endpoint: URL? {
        guard case .running(let port) = self.state else {
            return nil
        }

        return URL(string: "http://127.0.0.1:\(port)\(SessionRouter.path)")
    }

    /// Call once at launch: starts the server if the person left it on.
    public func startIfEnabled() {
        if self.isEnabled {
            self.start()
        }
    }

    public func setEnabled(_ isEnabled: Bool) {
        guard isEnabled != self.isEnabled else {
            return
        }

        self.isEnabled = isEnabled
        self.defaults.set(isEnabled, forKey: Self.enabledKey)
        if isEnabled {
            self.start()
        } else {
            self.stop()
        }
    }

    private func start() {
        self.stop()
        self.state = .starting
        let tools = WordTools(
            vocabulary: self.vocabulary,
            database: self.database,
            translate: OnDeviceTranslator.translate,
            translationLanguages: WordTools.languages(translatingTo:),
        )
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        self.starting = Task {
            // The router checks each request's Host against the port, which is only known once a port is free.
            let router = LateRouter()
            do {
                let listener = try await LoopbackListener.start(
                    preferredPort: UInt16(Self.defaultPort),
                    attempts: Self.portAttempts,
                ) { request in
                    await router.handle(request)
                }
                let sessions = SessionRouter(
                    catalog: WordToolCatalog(tools: tools, confirm: self.confirmPackAction),
                    version: version,
                    port: listener.port,
                )
                await router.set(sessions)
                guard !Task.isCancelled else {
                    listener.stop()
                    return
                }

                self.running = (listener, sessions)
                self.state = .running(port: Int(listener.port))
                Logger.mcp.notice("The MCP server is listening on 127.0.0.1:\(listener.port, privacy: .public)")
            } catch {
                guard !Task.isCancelled else {
                    return
                }

                self.state = .failed
                Logger.mcp.error("The MCP server couldn't start: \(error, privacy: .public)")
            }
        }
    }

    private func stop() {
        self.starting?.cancel()
        self.starting = nil
        self.state = .stopped
        guard let running = self.running else {
            return
        }

        self.running = nil
        running.listener.stop()
        Task {
            await running.router.closeAll()
        }
    }

}

/// Holds the session router from the moment the listener's port is known; a request that arrives before is turned away.
private actor LateRouter {

    private var router: SessionRouter?

    func set(_ router: SessionRouter) {
        self.router = router
    }

    func handle(_ request: HTTPRequest) async -> HTTPResponse {
        guard let router = self.router else {
            return .error(statusCode: 503, .internalError("The server is starting"))
        }

        return await router.handle(request)
    }

}
