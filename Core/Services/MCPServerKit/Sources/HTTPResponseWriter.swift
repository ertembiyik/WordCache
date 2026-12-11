import Foundation

/// The bytes of an HTTP/1.1 response: its head, and the framing of a body sent in pieces.
enum HTTPResponseWriter {

    static func head(status: Int, headers: [String: String], contentLength: Int?) -> Data {
        var lines = ["HTTP/1.1 \(status) \(Self.reason(status))"]
        var headers = headers
        if let contentLength {
            headers["Content-Length"] = String(contentLength)
        } else {
            headers["Transfer-Encoding"] = "chunked"
        }
        for (name, value) in headers.sorted(by: { $0.key < $1.key }) {
            lines.append("\(name): \(value)")
        }
        return Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
    }

    static func chunk(_ data: Data) -> Data {
        var chunk = Data("\(String(data.count, radix: 16))\r\n".utf8)
        chunk.append(data)
        chunk.append(Data("\r\n".utf8))
        return chunk
    }

    static let lastChunk = Data("0\r\n\r\n".utf8)

    private static func reason(_ status: Int) -> String {
        switch status {
        case 200:
            "OK"
        case 202:
            "Accepted"
        case 400:
            "Bad Request"
        case 403:
            "Forbidden"
        case 404:
            "Not Found"
        case 405:
            "Method Not Allowed"
        case 406:
            "Not Acceptable"
        case 411:
            "Length Required"
        case 413:
            "Content Too Large"
        case 415:
            "Unsupported Media Type"
        case 421:
            "Misdirected Request"
        case 431:
            "Request Header Fields Too Large"
        default:
            status < 500 ? "Client Error" : "Internal Server Error"
        }
    }

}
