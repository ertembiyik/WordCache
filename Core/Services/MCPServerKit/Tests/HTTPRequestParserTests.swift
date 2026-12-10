import CustomDump
import Foundation
import Testing
@testable import MCPServerKit

@Suite(.timeLimit(.minutes(1)))
struct HTTPRequestParserTests {

    @Test
    func `A request is read once its head and the whole body have arrived`() {
        let head = "POST /mcp?x=1 HTTP/1.1\r\nHost: 127.0.0.1:28645\r\nContent-Type: application/json\r\nContent-Length: 13\r\n\r\n"
        let body = #"{"jsonrpc":2}"#
        let next = "GET /mcp HTTP/1.1\r\n"

        expectNoDifference(HTTPRequestParser.parse(Data(head.utf8)), .incomplete)
        expectNoDifference(HTTPRequestParser.parse(Data((head + body.dropLast()).utf8)), .incomplete)
        expectNoDifference(
            HTTPRequestParser.parse(Data((head + body + next).utf8)),
            .request(
                method: "POST",
                path: "/mcp",
                headers: ["host": "127.0.0.1:28645", "content-type": "application/json", "content-length": "13"],
                body: Data(body.utf8),
                length: head.utf8.count + body.utf8.count,
            ),
        )
    }

    @Test
    func `What isn't a request this server takes is rejected with a status`() {
        expectNoDifference(HTTPRequestParser.parse(Data("hello\r\n\r\n".utf8)), .rejected(status: 400))
        expectNoDifference(
            HTTPRequestParser.parse(Data("POST /mcp HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n".utf8)),
            .rejected(status: 411),
        )
        expectNoDifference(
            HTTPRequestParser.parse(Data("POST /mcp HTTP/1.1\r\nContent-Length: 99999999\r\n\r\n".utf8)),
            .rejected(status: 413),
        )
        expectNoDifference(
            HTTPRequestParser.parse(Data(repeating: 0x41, count: HTTPRequestParser.maximumHeadLength + 1)),
            .rejected(status: 431),
        )
    }

}
