import Foundation
import MCP

/// Reads one HTTP/1.1 request from the bytes a connection has delivered so far. Only what an MCP client sends is
/// understood: a request line, headers, and a body whose length the headers give.
enum HTTPRequestParser {

    enum Outcome: Equatable {
        /// More bytes are needed.
        case incomplete
        case request(method: String, path: String, headers: [String: String], body: Data, length: Int)
        /// Not a request this server takes; the status says why.
        case rejected(status: Int)
    }

    static let maximumHeadLength = 16 * 1024

    /// A tool call is a few hundred bytes; a megabyte is room to spare and still nothing to hold in memory.
    static let maximumBodyLength = 1024 * 1024

    private static let headEnd = Data("\r\n\r\n".utf8)

    static func parse(_ buffer: Data) -> Outcome {
        guard let end = buffer.range(of: Self.headEnd) else {
            return buffer.count > Self.maximumHeadLength ? .rejected(status: 431) : .incomplete
        }
        guard end.lowerBound - buffer.startIndex <= Self.maximumHeadLength else {
            return .rejected(status: 431)
        }

        let lines = String(decoding: buffer[buffer.startIndex..<end.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
        let requestLine = lines[0].split(separator: " ")
        guard requestLine.count == 3, requestLine[2].hasPrefix("HTTP/1.") else {
            return .rejected(status: 400)
        }

        var headers = [String: String]()
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else {
                return .rejected(status: 400)
            }

            let name = line[..<colon].lowercased()
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            headers[name] = headers[name].map { "\($0), \(value)" } ?? value
        }

        guard headers["transfer-encoding"] == nil else {
            return .rejected(status: 411)
        }

        var bodyLength = 0
        if let length = headers["content-length"] {
            guard let parsed = Int(length), parsed >= 0 else {
                return .rejected(status: 400)
            }
            guard parsed <= Self.maximumBodyLength else {
                return .rejected(status: 413)
            }

            bodyLength = parsed
        }

        let bodyStart = end.upperBound
        guard buffer.endIndex - bodyStart >= bodyLength else {
            return .incomplete
        }

        let target = String(requestLine[1])
        return .request(
            method: String(requestLine[0]),
            path: String(target.prefix { $0 != "?" }),
            headers: headers,
            body: Data(buffer[bodyStart..<bodyStart + bodyLength]),
            length: bodyStart + bodyLength - buffer.startIndex,
        )
    }

}
