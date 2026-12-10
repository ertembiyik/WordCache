import Foundation
import MCP
import OSLog

/// Gives each MCP client its own session: an `initialize` request starts one (an SDK server on its own transport),
/// and every later request finds it by the `MCP-Session-Id` header. Idle sessions are closed, and so is the
/// longest-idle one when there are too many.
actor SessionRouter {

    private struct Session {
        let server: Server
        let transport: StatefulHTTPServerTransport
        var lastUsedAt: Date
    }

    private struct FixedSessionID: SessionIDGenerator {
        let id: String

        func generateSessionID() -> String {
            self.id
        }
    }

    static let path = "/mcp"

    private static let maximumSessions = 16

    private static let idleTimeout: TimeInterval = 60 * 60

    private let catalog: WordToolCatalog

    private let version: String

    /// The DNS-rebinding defence: a request whose Host or Origin isn't this Mac's loopback address gets a 403.
    private let origin: OriginValidator

    private var sessions = [String: Session]()

    init(catalog: WordToolCatalog, version: String, port: UInt16) {
        self.catalog = catalog
        self.version = version
        self.origin = OriginValidator.localhost(port: Int(port))
    }

    func handle(_ request: HTTPRequest) async -> HTTPResponse {
        guard request.path == Self.path else {
            return .error(statusCode: 404, .invalidRequest("Not Found: the MCP endpoint is \(Self.path)"))
        }

        let sessionID = request.header(HTTPHeaderName.sessionID)
        let isInitialize = request.method.uppercased() == "POST"
            && request.body.flatMap(JSONRPCMessage.method(of:)) == Initialize.name
        let context = HTTPValidationContext(
            httpMethod: request.method.uppercased(),
            sessionID: sessionID,
            isInitializationRequest: isInitialize,
            supportedProtocolVersions: Version.supported,
        )
        if let refusal = self.origin.validate(request, context: context) {
            Logger.mcp
                .notice("Refused a request from origin \(request.header(HTTPHeaderName.origin) ?? "none", privacy: .public)")
            return refusal
        }

        if let sessionID, var session = self.sessions[sessionID] {
            session.lastUsedAt = Date()
            self.sessions[sessionID] = session
            let response = await session.transport.handleRequest(request)
            if request.method.uppercased() == "DELETE", response.statusCode == 200 {
                await self.close(sessionID)
            }
            return response
        }

        if isInitialize {
            return await self.startSession(with: request)
        }

        if sessionID != nil {
            return .error(statusCode: 404, .invalidRequest("Not Found: the session has ended; initialize again"))
        }

        return .error(statusCode: 400, .invalidRequest("Bad Request: send initialize first, then \(HTTPHeaderName.sessionID)"))
    }

    func closeAll() async {
        for id in Array(self.sessions.keys) {
            await self.close(id)
        }
    }

    // MARK: Sessions

    private func startSession(with request: HTTPRequest) async -> HTTPResponse {
        await self.makeRoom()

        let id = UUID().uuidString
        let transport = StatefulHTTPServerTransport(sessionIDGenerator: FixedSessionID(id: id))
        let server = Server(
            name: "wordcache",
            version: self.version,
            title: "WordCache",
            instructions: WordToolCatalog.instructions,
            capabilities: Server.Capabilities(tools: .init(listChanged: false)),
        )
        let catalog = self.catalog
        await server.withMethodHandler(ListTools.self) { _ in
            ListTools.Result(tools: WordToolCatalog.definitions)
        }
        await server.withMethodHandler(CallTool.self) { parameters in
            try await catalog.call(parameters)
        }

        do {
            try await server.start(transport: transport)
        } catch {
            await transport.disconnect()
            return .error(statusCode: 500, .internalError("The session couldn't start: \(error.localizedDescription)"))
        }

        self.sessions[id] = Session(server: server, transport: transport, lastUsedAt: Date())
        let response = await transport.handleRequest(request)
        if case .error = response {
            await self.close(id)
        }
        return response
    }

    /// Closes sessions nobody has used for an hour, then the longest-idle ones until one more fits.
    private func makeRoom() async {
        let now = Date()
        for (id, session) in self.sessions where now.timeIntervalSince(session.lastUsedAt) > Self.idleTimeout {
            await self.close(id)
        }
        while self.sessions.count >= Self.maximumSessions,
              let oldest = self.sessions.min(by: { $0.value.lastUsedAt < $1.value.lastUsedAt }) {
            await self.close(oldest.key)
        }
    }

    private func close(_ id: String) async {
        guard let session = self.sessions.removeValue(forKey: id) else {
            return
        }

        await session.server.stop()
        await session.transport.disconnect()
    }

}
