import Foundation
import MCP
import Network
import OSLog

/// A small HTTP/1.1 server that only this Mac can reach: it listens on the loopback interface alone and hands each
/// request to `handler`. Requests on one connection are answered in order; a streamed answer is sent in chunks.
final class LoopbackListener: Sendable {

    typealias Handler = @Sendable (HTTPRequest) async -> HTTPResponse

    enum Failure: Error {
        case noFreePort
    }

    let port: UInt16

    private let listener: NWListener

    private let connections = OSAllocatedUnfairLock(initialState: [ObjectIdentifier: NWConnection]())

    private static let queue = DispatchQueue(label: "com.ertembiyik.WordCache.mcp")

    private init(listener: NWListener, port: UInt16) {
        self.listener = listener
        self.port = port
    }

    /// Listens on `preferredPort`, or on the first free one of the `attempts` ports from there.
    static func start(preferredPort: UInt16, attempts: Int, handler: @escaping Handler) async throws -> LoopbackListener {
        for offset in 0..<attempts {
            let port = preferredPort + UInt16(offset)
            do {
                return try await Self.start(port: port, handler: handler)
            } catch {
                Logger.mcp.notice("Port \(port, privacy: .public) is taken: \(error, privacy: .public)")
            }
        }
        throw Failure.noFreePort
    }

    private static func start(port: UInt16, handler: @escaping Handler) async throws -> LoopbackListener {
        guard let endpointPort = NWEndpoint.Port(rawValue: port) else {
            throw Failure.noFreePort
        }

        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: endpointPort)
        parameters.acceptLocalOnly = true
        parameters.allowLocalEndpointReuse = true
        let listener = try NWListener(using: parameters)
        let loopback = LoopbackListener(listener: listener, port: port)

        listener.newConnectionHandler = { [weak loopback] connection in
            loopback?.accept(connection, handler: handler)
        }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            // The listener reports ready or failed once; later states (cancelled on stop) have nobody waiting.
            let waiting = OSAllocatedUnfairLock<CheckedContinuation<Void, any Error>?>(initialState: continuation)
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    waiting.withLock { $0.take() }?.resume()

                case .failed(let error), .waiting(let error):
                    listener.cancel()
                    waiting.withLock { $0.take() }?.resume(throwing: error)

                default:
                    break
                }
            }
            listener.start(queue: Self.queue)
        }
        return loopback
    }

    func stop() {
        self.listener.cancel()
        for connection in self.connections.withLock({ $0.values }) {
            connection.cancel()
        }
    }

    // MARK: Connections

    private func accept(_ connection: NWConnection, handler: @escaping Handler) {
        let id = ObjectIdentifier(connection)
        self.connections.withLock { $0[id] = connection }
        connection.start(queue: Self.queue)
        Task {
            await Self.serve(connection, handler: handler)
            connection.cancel()
            self.connections.withLock { $0[id] = nil }
        }
    }

    private static func serve(_ connection: NWConnection, handler: Handler) async {
        var buffer = Data()
        do {
            while true {
                switch HTTPRequestParser.parse(buffer) {
                case .incomplete:
                    guard let received = try await Self.receive(from: connection) else {
                        return
                    }

                    buffer.append(received)

                case .rejected(let status):
                    try await Self.send(
                        HTTPResponseWriter.head(status: status, headers: ["Connection": "close"], contentLength: 0),
                        on: connection,
                    )
                    return

                case .request(let method, let path, let headers, let body, let length):
                    buffer = Data(buffer.dropFirst(length))
                    let request = HTTPRequest(method: method, headers: headers, body: body.isEmpty ? nil : body, path: path)
                    try await Self.respond(with: await handler(request), on: connection)
                    if headers["connection"]?.lowercased() == "close" {
                        return
                    }
                }
            }
        } catch {
            Logger.mcp.debug("A connection ended: \(error, privacy: .public)")
        }
    }

    private static func respond(with response: HTTPResponse, on connection: NWConnection) async throws {
        guard case .stream(let stream, let headers) = response else {
            let body = response.bodyData ?? Data()
            var message = HTTPResponseWriter.head(
                status: response.statusCode,
                headers: response.headers,
                contentLength: body.count,
            )
            message.append(body)
            try await Self.send(message, on: connection)
            return
        }

        try await Self.send(
            HTTPResponseWriter.head(status: response.statusCode, headers: headers, contentLength: nil),
            on: connection,
        )
        for try await piece in stream where !piece.isEmpty {
            try await Self.send(HTTPResponseWriter.chunk(piece), on: connection)
        }
        try await Self.send(HTTPResponseWriter.lastChunk, on: connection)
    }

    /// The next bytes, or nil once the client has closed its side.
    private static func receive(from connection: NWConnection) async throws -> Data? {
        try await withCheckedThrowingContinuation { continuation in
            connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, isComplete, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let data, !data.isEmpty {
                    continuation.resume(returning: data)
                } else if isComplete {
                    continuation.resume(returning: nil)
                } else {
                    continuation.resume(returning: Data())
                }
            }
        }
    }

    private static func send(_ data: Data, on connection: NWConnection) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            })
        }
    }

}
