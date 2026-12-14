public import Foundation
public import WordModelKit

public struct PackClient: Sendable {
    public enum UploadFailure: Error, Equatable {
        case rejected(Int)
        case invalidReceipt
    }

    public struct Receipt: Codable, Sendable {
        public let id: String
        public let url: URL
        public let deleteToken: String
    }

    private let request: @Sendable (URLRequest) async throws -> (Data, Int)

    public init(session: URLSession = .shared) {
        self.request = { request in
            let (bytes, response) = try await session.bytes(for: request)
            guard let response = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }
            var data = Data()
            for try await byte in bytes {
                guard data.count < WordPackDocument.byteLimit else {
                    throw WordPackDocument.Failure.oversized
                }
                data.append(byte)
            }
            return (data, response.statusCode)
        }
    }

    public init(request: @escaping @Sendable (URLRequest) async throws -> (Data, Int)) {
        self.request = request
    }

    private static func endpoint(_ path: String) throws -> URL {
        guard let url = URL(string: "https://wordcache.app" + path) else {
            throw URLError(.badURL)
        }
        return url
    }

    public static func url(_ id: String) throws -> URL {
        guard PackLink.valid(id) else {
            throw URLError(.badURL)
        }
        return try Self.endpoint("/p/" + id)
    }

    public func fetch(_ id: String) async throws -> WordPackDocument {
        let (data, status) = try await self.request(URLRequest(url: Self.url(id).appendingPathExtension("json")))
        guard status == 200 else {
            throw URLError(.resourceUnavailable)
        }
        return try WordPackDocument.decode(data)
    }

    public func upload(_ document: WordPackDocument) async throws -> Receipt {
        var request = try URLRequest(url: Self.endpoint("/api/packs"))
        request.httpMethod = "POST"
        request.httpBody = try document.data()
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, status) = try await self.request(request)
        guard status == 201 else {
            throw UploadFailure.rejected(status)
        }
        let receipt: Receipt
        do {
            receipt = try JSONDecoder().decode(Receipt.self, from: data)
        } catch {
            throw UploadFailure.invalidReceipt
        }
        guard PackLink.valid(receipt.id), try receipt.url == Self.url(receipt.id), !receipt.deleteToken.isEmpty else {
            throw UploadFailure.invalidReceipt
        }
        return receipt
    }

    public func delete(_ id: String, token: String) async throws {
        guard PackLink.valid(id) else {
            throw URLError(.badURL)
        }
        var request = try URLRequest(url: Self.endpoint("/api/packs/" + id))
        request.httpMethod = "DELETE"
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        let (_, status) = try await self.request(request)
        guard status == 204 || status == 404 else {
            throw URLError(.badServerResponse)
        }
    }
}
